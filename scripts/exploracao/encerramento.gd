extends Node2D
## Encerramento da primeira fase: depois de vencer o líder dos mercenários,
## Spike e Gordot voltam à sala do trono, entregam o cristal dourado a Zork e
## a tela "Fase 1 concluída" aparece. Z volta para a tela inicial.
##
## Teste automático: Godot --path . res://cenas/encerramento.tscn -- --autoteste   (--lento: velocidade normal)

const CENARIO := "res://arte/cenarios/masmorra_1/sala_do_trono.png"
const TELA_INICIAL := "res://cenas/tela_inicial.tscn"

# Falas provisórias: ajustem à vontade.
const DIALOGO := [
	["Zork", "Demoraram. E o cristal do meu trono?"],
	["Spike", "Aqui está, meu imperador. Mas os humanos invadiram a caverna... estavam capturando monstros."],
	["Gordot", "Eles iam me levar acorrentado. O Spike me libertou."],
	["Zork", "Mercenários na MINHA masmorra?! Hmph... isso é só o começo da inquisição."],
	["Zork", "Se querem guerra, terão guerra. Reúnam todos os monstros que encontrarem."],
	["Spike", "Vamos, Gordot. Ainda há muitos que precisam de nós."],
]

var escala := 1.0
var deslocamento := 0.0
var autoteste := false

var zork: AnimatedSprite2D
var spike: Jogador
var gordot: Jogador
var cristal: ItemColetavel
var retratos := {}
var fala := -1
var fase := "entrando"       # entrando -> dialogo -> concluida

var caixa: Panel
var lbl_nome: Label
var lbl_fala: Label
var img_retrato: TextureRect
var painel_fim: Control
var cortina: ColorRect


func _ready() -> void:
	autoteste = "--autoteste" in OS.get_cmdline_user_args()
	if autoteste and not "--lento" in OS.get_cmdline_user_args():
		Engine.time_scale = 4.0
	RenderingServer.set_default_clear_color(Color(0.04, 0.05, 0.07))
	_montar_cenario()
	_montar_ui()
	_entrada()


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

	# Os dois entram pela escada de baixo e sobem até perto do trono
	for i in 2:
		var j := Jogador.new()
		if i == 1:
			j.folha = "res://arte/personagens/monstros/gordot_sprites"
			j.altura = 125.0
		j.position = p(420 + i * 190, 760)     # Spike à esquerda, Gordot à direita do cristal
		j.limites = Rect2(p(150, 400), p(880, 780) - p(150, 400))
		j.bloqueado = true
		mundo.add_child(j)
		if i == 0:
			spike = j
		else:
			gordot = j
	retratos["Spike"] = FolhaSprites.textura(spike.anim, "retrato")
	retratos["Gordot"] = FolhaSprites.textura(gordot.anim, "retrato")


func _montar_ui() -> void:
	var camada := CanvasLayer.new()
	add_child(camada)

	caixa = Panel.new()
	caixa.position = Vector2(120, 520)
	caixa.size = Vector2(1040, 180)
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.07, 0.06, 0.09, 0.95)
	estilo.border_color = Color(0.5, 0.45, 0.55)
	estilo.set_border_width_all(3)
	caixa.add_theme_stylebox_override("panel", estilo)
	camada.add_child(caixa)
	img_retrato = TextureRect.new()
	img_retrato.position = Vector2(14, 14)
	img_retrato.size = Vector2(150, 150)
	img_retrato.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img_retrato.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	img_retrato.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	caixa.add_child(img_retrato)
	lbl_nome = _label(caixa, Vector2(185, 14), Vector2(800, 30), 22)
	lbl_nome.add_theme_color_override("font_color", Color(0.93, 0.85, 0.65))
	lbl_fala = _label(caixa, Vector2(185, 50), Vector2(830, 110), 21)
	lbl_fala.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var continuar := _label(caixa, Vector2(860, 145), Vector2(170, 24), 15)
	continuar.text = "Z para continuar"
	continuar.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	caixa.visible = false

	painel_fim = _montar_painel_fim(camada)

	var topo := CanvasLayer.new()
	topo.layer = 10
	add_child(topo)
	cortina = ColorRect.new()
	cortina.color = Color(0, 0, 0, 1)
	cortina.size = Vector2(1280, 720)
	cortina.mouse_filter = Control.MOUSE_FILTER_IGNORE
	topo.add_child(cortina)


## Tela "Fase 1 concluída", com um resumo do que aconteceu.
func _montar_painel_fim(camada: CanvasLayer) -> Control:
	var raiz := Control.new()
	raiz.size = Vector2(1280, 720)
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fundo := ColorRect.new()
	fundo.color = Color(0, 0, 0, 0.78)
	fundo.size = Vector2(1280, 720)
	raiz.add_child(fundo)
	var titulo := _label(raiz, Vector2(0, 170), Vector2(1280, 70), 54)
	titulo.text = "FASE 1 CONCLUÍDA"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_color_override("font_color", Color(1.0, 0.84, 0.45))
	titulo.add_theme_color_override("font_outline_color", Color.BLACK)
	titulo.add_theme_constant_override("outline_size", 12)
	var sub := _label(raiz, Vector2(0, 245), Vector2(1280, 36), 26)
	sub.text = "Masmorra 1 — Caverna Destruída"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_color_override("font_color", Color(0.8, 0.76, 0.7))
	var resumo := _label(raiz, Vector2(0, 320), Vector2(1280, 140), 22)
	resumo.text = "Cristal dourado entregue ao Imperador Zork\nGordot resgatado e recrutado para o grupo\nOs mercenários e seu líder foram derrotados"
	resumo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	resumo.add_theme_color_override("font_color", Color(0.85, 0.85, 0.82))
	var dica := _label(raiz, Vector2(0, 560), Vector2(1280, 30), 20)
	dica.text = "Pressione Z para voltar à tela inicial"
	dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dica.add_theme_color_override("font_color", Color(0.7, 0.68, 0.64))
	var t := create_tween().set_loops()
	t.tween_property(dica, "modulate:a", 0.35, 0.8)
	t.tween_property(dica, "modulate:a", 1.0, 0.8)
	raiz.visible = false
	camada.add_child(raiz)
	return raiz


func _label(pai: Node, pos: Vector2, tamanho: Vector2, fonte: int) -> Label:
	var l := Label.new()
	l.position = pos
	l.size = tamanho
	l.add_theme_font_size_override("font_size", fonte)
	pai.add_child(l)
	return l


# ---------------------------------------------------------------- Sequência

func _entrada() -> void:
	var t := create_tween()
	t.tween_property(cortina, "color:a", 0.0, 0.8)
	await t.finished
	# Sobem andando (de costas) até perto da escada do trono
	spike.entrada_simulada = Vector2(0, -1)
	gordot.entrada_simulada = Vector2(0, -1)
	spike.bloqueado = false
	gordot.bloqueado = false
	while spike.position.y > p(0, 470).y or gordot.position.y > p(0, 480).y:
		if spike.position.y <= p(0, 470).y:
			spike.entrada_simulada = Vector2.ZERO
		if gordot.position.y <= p(0, 480).y:
			gordot.entrada_simulada = Vector2.ZERO
		await get_tree().process_frame
	spike.entrada_simulada = Vector2.ZERO
	gordot.entrada_simulada = Vector2.ZERO
	spike.bloqueado = true
	gordot.bloqueado = true
	# O cristal aparece aos pés do trono, entregue pelo Spike
	cristal = ItemColetavel.criar("res://arte/objetos/cristal_dourado_sprites", p(512, 395), 60.0)
	add_child(cristal)
	await get_tree().create_timer(0.6).timeout
	FolhaSprites.posar(zork, "interacao", 1)      # acena
	fase = "dialogo"
	caixa.visible = true
	_proxima_fala()
	if autoteste:
		while fase == "dialogo":
			await get_tree().create_timer(0.4).timeout
			_proxima_fala()
		await get_tree().create_timer(0.8).timeout
		print("ENCERRAMENTO: fase concluída")
		get_tree().quit()


func _proxima_fala() -> void:
	if fase != "dialogo":
		return
	fala += 1
	if fala >= DIALOGO.size():
		caixa.visible = false
		_concluir()
		return
	var quem: String = DIALOGO[fala][0]
	lbl_nome.text = quem.to_upper()
	lbl_fala.text = DIALOGO[fala][1]
	img_retrato.texture = retratos[quem]
	# Zork aponta quando dá a ordem final
	if quem == "Zork" and fala >= 3:
		FolhaSprites.posar(zork, "interacao", 2)
	if autoteste:
		print("%s: %s" % [quem, DIALOGO[fala][1]])


func _concluir() -> void:
	fase = "concluida"
	painel_fim.modulate.a = 0.0
	painel_fim.visible = true
	var t := create_tween()
	t.tween_property(painel_fim, "modulate:a", 1.0, 0.8)


func _unhandled_input(evento: InputEvent) -> void:
	if not evento.is_action_pressed("confirmar"):
		return
	if fase == "dialogo":
		_proxima_fala()
	elif fase == "concluida":
		fase = "saindo"
		var t := create_tween()
		t.tween_property(cortina, "color:a", 1.0, 0.6)
		await t.finished
		for chave in get_tree().get_meta_list():
			get_tree().remove_meta(chave)
		get_tree().change_scene_to_file(TELA_INICIAL)
