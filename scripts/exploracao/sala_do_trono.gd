extends Node2D
## Fase 1, Tela 1 (GDD): sala do chefe.
## Spike anda pela sala (setas/WASD), fala com o Imperador Zork (Z) e recebe a ordem de
## coletar cristais para o trono. Depois sai pela escada de baixo.
## Protótipo: a saída leva direto ao combate da Tela 5 (as Telas 2 a 4 ainda não existem).
##
## Teste automático: Godot --path . -- --autoteste   (faz o caminho todo sozinho)

const CENARIO := "res://arte/cenarios/masmorra_1/sala_do_trono.png"
const PROXIMA_CENA := "res://cenas/corredor.tscn"
const DISTANCIA_CONVERSA := 150.0

# Falas provisórias: ajustem o texto à vontade.
const DIALOGO := [
	["Zork", "Spike! Olhe para este trono... sem brilho nenhum. Uma vergonha para um imperador."],
	["Zork", "Vá até a caverna e traga cristais para enfeitá-lo. E não demore!"],
	["Spike", "Sim, meu imperador. Trarei os cristais."],
	["Zork", "Ótimo. Agora suma da minha frente."],
]

var escala := 1.0          # escala do cenário (imagem 1024x765 ajustada à altura da tela)
var deslocamento := 0.0    # margem horizontal para centralizar o cenário

var jogador: Jogador
var zork: AnimatedSprite2D
var retratos := {}
var falou := false
var fala := -1
var autoteste := false
## Entrou voltando do corredor (aparece na escada de baixo).
var voltou := false

var lbl_dica: Label
var hud: HudExploracao
var caixa: Panel
var dialogo: CaixaDialogo


func _ready() -> void:
	autoteste = "--autoteste" in OS.get_cmdline_user_args()
	RenderingServer.set_default_clear_color(Color(0.04, 0.05, 0.07))   # laterais fora do cenário
	# Voltando do corredor: a conversa com o Zork já aconteceu e o progresso continua
	voltou = Navegacao.origem(get_tree()) == PROXIMA_CENA
	if voltou:
		falou = true
	# Começo da fase: o Spike ainda não tem a picareta do corredor
	elif get_tree().has_meta("picareta_coletada"):
		get_tree().remove_meta("picareta_coletada")
	_montar_cenario()
	_montar_ui()
	_atualizar_objetivo()
	Sons.tocar_musica("sala_do_trono", 1.5)
	Sons.tocar_ambiente(Cenarios.ambiente("sala_do_trono"))
	if autoteste:
		_teste_automatico()


## Converte um ponto da imagem do cenário (1024x765) para a tela.
func p(x: float, y: float) -> Vector2:
	return Vector2(deslocamento + x * escala, y * escala)


func _montar_cenario() -> void:
	var fundo := Sprite2D.new()
	fundo.texture = load(CENARIO)
	fundo.centered = false
	escala = 720.0 / fundo.texture.get_height()
	deslocamento = (1280.0 - fundo.texture.get_width() * escala) / 2.0
	fundo.scale = Vector2(escala, escala)
	fundo.position = Vector2(deslocamento, 0)
	add_child(fundo)

	# Personagens num nó com ordenação por Y: quem está mais abaixo fica na frente
	var mundo := Node2D.new()
	mundo.y_sort_enabled = true
	add_child(mundo)

	zork = FolhaSprites.criar("res://arte/personagens/monstros/zork_sprites", 150.0)
	var no_zork := Node2D.new()
	no_zork.position = p(512, 300)
	no_zork.add_child(zork)
	mundo.add_child(no_zork)
	FolhaSprites.posar(zork, "interacao", 0)      # sentado no trono
	retratos["Zork"] = FolhaSprites.textura(zork, "retrato")

	jogador = Jogador.new()
	jogador.position = p(512, 690) if voltou else p(512, 640)
	jogador.limites = Rect2(p(170, 420), p(860, 735) - p(170, 420))
	mundo.add_child(jogador)
	# Gordot acompanha se o grupo voltou até aqui depois do resgate
	if Progresso.na_equipe("Gordot"):
		var gordot := Seguidor.criar("res://arte/personagens/monstros/gordot_sprites", 125.0, jogador)
		gordot.position = jogador.position + Vector2(0, -4)   # logo atrás: o Spike fica na frente
		mundo.add_child(gordot)
	# Seta da saída (escada de baixo)
	MarcadorSaida.criar(self, Rect2(p(512, 0).x - 40, p(0, 712).y, 80, 20), jogador, Vector2.DOWN)
	retratos["Spike"] = FolhaSprites.textura(jogador.anim, "retrato")


func _montar_ui() -> void:
	var camada := CanvasLayer.new()
	add_child(camada)
	hud = HudExploracao.new()
	add_child(hud)
	lbl_dica = AvisoTexto.new()
	lbl_dica.position = Vector2(0, 470)
	lbl_dica.size = Vector2(1280, 30)
	lbl_dica.add_theme_font_size_override("font_size", 19)
	camada.add_child(lbl_dica)

	dialogo = CaixaDialogo.new()
	add_child(dialogo)
	caixa = dialogo.caixa


func _label(pai: Node, pos: Vector2, tamanho: Vector2, fonte: int) -> Label:
	var l := Label.new()
	l.position = pos
	l.size = tamanho
	l.add_theme_font_size_override("font_size", fonte)
	pai.add_child(l)
	return l


func _process(_delta: float) -> void:
	if caixa.visible:
		lbl_dica.text = ""
		return
	if _perto_do_zork():
		lbl_dica.text = "[Z] Falar com o Imperador"
	elif falou and _na_saida():
		_sair()
	elif not falou and _na_saida():
		lbl_dica.text = "Melhor falar com o Imperador antes de sair..."
	else:
		lbl_dica.text = ""


func _perto_do_zork() -> bool:
	return jogador.position.distance_to(p(512, 300)) < DISTANCIA_CONVERSA + 60 and jogador.position.y < p(0, 470).y


func _na_saida() -> bool:
	return jogador.position.y > p(0, 725).y and absf(jogador.position.x - p(512, 0).x) < 70 * escala


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("confirmar"):
		if caixa.visible:
			_proxima_fala()
		elif _perto_do_zork():
			_iniciar_dialogo()


func _iniciar_dialogo() -> void:
	jogador.bloqueado = true
	FolhaSprites.posar(zork, "interacao", 2)      # apontando: dá a ordem
	fala = -1
	caixa.visible = true
	_proxima_fala()


func _proxima_fala() -> void:
	if dialogo.digitando():
		dialogo.completar()
		return
	fala += 1
	Sons.tocar("dialogo_avancar", 0.0, 0.03)
	if fala >= DIALOGO.size():
		caixa.visible = false
		jogador.bloqueado = false
		FolhaSprites.posar(zork, "interacao", 1)  # acena com desdém
		falou = true
		_atualizar_objetivo()
		return
	var quem: String = DIALOGO[fala][0]
	dialogo.exibir(quem, DIALOGO[fala][1], retratos[quem])
	if autoteste:
		print("%s: %s" % [quem, DIALOGO[fala][1]])


func _atualizar_objetivo() -> void:
	if falou:
		hud.objetivo("buscar cristais: saia pela escada de baixo")
	else:
		hud.objetivo("falar com o Imperador Zork")


func _sair() -> void:
	set_process(false)
	jogador.bloqueado = true
	if autoteste:
		print("SALA DO TRONO: saiu pela escada")
	Sons.tocar("escada", 0.0, 0.0)
	var t := create_tween()
	t.tween_property(self, "modulate", Color.BLACK, 0.5)
	await t.finished
	Navegacao.saindo_de(self)
	get_tree().change_scene_to_file(PROXIMA_CENA)


## Faz o caminho da cena sozinho: vai até o Zork, conversa e sai.
func _teste_automatico() -> void:
	Engine.time_scale = 4.0
	await get_tree().create_timer(0.5).timeout
	jogador.entrada_simulada = Vector2(0, -1)
	while not _perto_do_zork():
		await get_tree().process_frame
	jogador.entrada_simulada = Vector2.ZERO
	print("SALA DO TRONO: chegou perto do Zork")
	_iniciar_dialogo()
	while caixa.visible:
		await get_tree().create_timer(0.3).timeout
		_proxima_fala()
	jogador.entrada_simulada = Vector2(0, 1)
	while is_processing():
		await get_tree().process_frame
