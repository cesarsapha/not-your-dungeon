
extends Node2D
## Câmara dos cristais — terceira tela da primeira fase.
## Introduz a mineração e a emboscada dos mercenários.

const CENARIO := "res://arte/cenarios/masmorra_1/camara_cristais.png"
const TEXTURA_FLECHA := "res://arte/objetos/flecha.png"

# Próxima sala da primeira fase.
const PROXIMA_CENA := "res://cenas/sala_resgate.tscn"
# Volta pela abertura da caverna à esquerda, para o corredor.
const SALA_ANTERIOR := "res://cenas/corredor.tscn"

# Configurações de interação.
const DISTANCIA_INTERACAO := 55.0
const PICARETADAS_EMBOSCADA := 3
# Easter egg (GDD): quem continuar minerando ganha o Cristal Dourado na 8ª picaretada.
const PICARETADAS_EASTER_EGG := 8

# Visualização dos limites de movimentação.
const MOSTRAR_COLISAO := false

var jogador: Jogador

# Escala e deslocamento utilizados para centralizar o cenário.
var escala: float
var deslocamento: float

# Posições das interações da sala.
var ponto_mineracao: Vector2
var ponto_saida: Vector2
var area_volta: Rect2

# Controle do progresso da mineração.
var picaretadas := 0
var minerando := false
var emboscada_ativada := false

# Elementos visuais.
var aviso: Label
var flecha: Sprite2D


func _ready() -> void:
	Sons.tocar_musica(Cenarios.musica("camara_cristais"), 1.2)
	Sons.tocar_ambiente(Cenarios.ambiente("camara_cristais"))
	var hud := HudExploracao.new()
	add_child(hud)
	hud.fonte_objetivo = _objetivo
	# A emboscada já aconteceu (voltando por um save): a passagem continua liberada
	if get_tree().get_meta("emboscada_camara", false):
		emboscada_ativada = true
		picaretadas = PICARETADAS_EMBOSCADA
	# -------------------------------------------------- Cenário

	var fundo := Sprite2D.new()
	fundo.texture = load(CENARIO)
	fundo.centered = false
	fundo.z_index = -1

	# Ajusta o cenário à altura da tela, preservando sua proporção.
	escala = 720.0 / fundo.texture.get_height()
	deslocamento = (
		1280.0 - fundo.texture.get_width() * escala
	) / 2.0

	fundo.scale = Vector2(escala, escala)
	fundo.position = Vector2(deslocamento, 0)
	add_child(fundo)

	# -------------------------------------------------- Jogador

	jogador = Jogador.new()

	# Entrada pela abertura da caverna à esquerda.
	jogador.position = _coordenada(Vector2(320, 310))
	jogador.limites = Rect2(0, 0, 1280, 720)

	# Área caminhável definida na imagem original.
	var pontos := PackedVector2Array([
		Vector2(265, 270),
		Vector2(365, 270),
		Vector2(420, 325),
		Vector2(475, 325),
		Vector2(475, 410),
		Vector2(485, 515),
		Vector2(590, 550),
		Vector2(700, 525),
		Vector2(785, 475),
		Vector2(920, 435),
		Vector2(950, 365),
		Vector2(1015, 290),
		Vector2(1080, 330),
		Vector2(1050, 420),
		Vector2(1080, 490),
		Vector2(1090, 570),
		Vector2(1050, 675),
		Vector2(1010, 745),
		Vector2(925, 760),
		Vector2(895, 695),
		Vector2(785, 710),
		Vector2(705, 690),
		Vector2(570, 700),
		Vector2(435, 710),
		Vector2(310, 665),
		Vector2(220, 610),
		Vector2(180, 490),
		Vector2(250, 460),
		Vector2(275, 380)
	])

	# Converte o polígono para as coordenadas do jogo.
	var poligono := PackedVector2Array()

	for ponto in pontos:
		poligono.append(_coordenada(ponto))

	jogador.area_caminhavel = poligono
	add_child(jogador)
	# Voltando da sala de resgate: aparece junto da escada da direita
	if Navegacao.origem(get_tree()) == PROXIMA_CENA:
		jogador.position = _coordenada(Vector2(990, 430))
	# Gordot acompanha se o grupo voltou até aqui depois do resgate
	if Progresso.na_equipe("Gordot"):
		var gordot := Seguidor.criar("res://arte/personagens/monstros/gordot_sprites", 125.0, jogador)
		gordot.position = jogador.position + Vector2(0, -4)   # logo atrás: o Spike fica na frente
		y_sort_enabled = true     # quem está mais abaixo fica na frente
		add_child(gordot)

	# -------------------------------------------------- Interações

	# Posição em frente ao cristal principal.
	ponto_mineracao = _coordenada(Vector2(435, 500))

	# Saída para a sala de resgate.
	ponto_saida = _coordenada(Vector2(1045, 335))
	# Volta: topo da abertura da caverna (a entrada fica logo abaixo).
	area_volta = Rect2(_coordenada(Vector2(262, 262)), Vector2(105, 22) * escala)
	MarcadorSaida.criar(self, Rect2(ponto_saida - Vector2(25, 25), Vector2(50, 50)), jogador, Vector2.UP)
	MarcadorSaida.criar(self, area_volta, jogador, Vector2.UP)

	_criar_aviso()
	_criar_flecha()

	queue_redraw()


# Converte coordenadas da imagem original
# para as coordenadas da tela do jogo.
func _coordenada(ponto: Vector2) -> Vector2:
	return ponto * escala + Vector2(deslocamento, 0)


# -------------------------------------------------- Interface

# Cria o texto utilizado nas interações com o cenário.
func _criar_aviso() -> void:
	aviso = AvisoTexto.new()
	aviso.add_theme_font_size_override("font_size", 20)
	aviso.add_theme_color_override("font_color", EstiloUI.TEXTO)
	aviso.add_theme_color_override("font_outline_color", Color.BLACK)
	aviso.add_theme_constant_override("outline_size", 5)
	aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	aviso.z_index = 10
	aviso.hide()
	add_child(aviso)


# Exibe uma mensagem acima do jogador.
func _mostrar_aviso(texto: String) -> void:
	aviso.text = texto
	aviso.size = Vector2(320, 30)
	aviso.position = jogador.position + Vector2(-160, -145)
	aviso.show()


# -------------------------------------------------- Flecha

# Cria o projétil, inicialmente invisível.
func _criar_flecha() -> void:
	flecha = Sprite2D.new()
	flecha.texture = load(TEXTURA_FLECHA)
	flecha.z_index = 2

	# Redimensiona a flecha para aproximadamente 35 pixels.
	var tamanho := 35.0 / flecha.texture.get_width()
	flecha.scale = Vector2(tamanho, tamanho)

	flecha.hide()
	add_child(flecha)


# -------------------------------------------------- Interação

func _process(_delta: float) -> void:
	if jogador == null or minerando:
		return

	# Verifica a proximidade do cristal principal.
	var perto_cristal := jogador.position.distance_to(
		ponto_mineracao
	) <= DISTANCIA_INTERACAO

	# Verifica a proximidade da saída.
	var perto_saida := jogador.position.distance_to(
		ponto_saida
	) <= DISTANCIA_INTERACAO

	if perto_cristal and _pode_minerar():
		if _tem_picareta():
			_mostrar_aviso("[Z] Minerar")
		else:
			_mostrar_aviso("Preciso de uma picareta para minerar.")

	elif perto_saida:
		if emboscada_ativada:
			# Libera a passagem somente após a emboscada.
			jogador.bloqueado = true
			Sons.tocar("transicao_sala", 0.0, 0.04)
			Navegacao.saindo_de(self)
			get_tree().change_scene_to_file(PROXIMA_CENA)
		else:
			_mostrar_aviso("Preciso coletar os cristais.")

	elif area_volta.has_point(jogador.position):
		jogador.bloqueado = true
		Sons.tocar("transicao_sala", 0.0, 0.04)
		Navegacao.saindo_de(self)
		get_tree().change_scene_to_file(SALA_ANTERIOR)

	else:
		aviso.hide()


# Detecta um pressionamento individual da tecla Z.
# Ignora repetições causadas por manter a tecla pressionada.
func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey:
		return

	if not event.pressed or event.echo:
		return

	if event.physical_keycode != KEY_Z:
		return

	if jogador == null or minerando or not _pode_minerar():
		return

	if jogador.position.distance_to(ponto_mineracao) <= DISTANCIA_INTERACAO:
		if _tem_picareta():
			_minerar()


func _tem_picareta() -> bool:
	return get_tree().get_meta("picareta_coletada", false) or Progresso.quantidade_de("picareta") > 0


## Depois da flecha ainda dá para minerar, até achar o Cristal Dourado (easter egg).
func _pode_minerar() -> bool:
	return not get_tree().get_meta("cristal_dourado_obtido", false)


# -------------------------------------------------- Mineração

# Executa uma picaretada e verifica o progresso da mineração.
func _minerar() -> void:
	minerando = true

	# Impede que o personagem se movimente durante a interação.
	jogador.bloqueado = true
	jogador.interagindo = true

	aviso.hide()

	# Reposiciona Spike próximo ao cristal.
	jogador.position = ponto_mineracao

	# Executa a animação de mineração da folha de exploração.
	FolhaSprites.virar(jogador.anim, false)
	# Reinicia a animação de mineração desde o primeiro quadro.
	jogador.anim.stop()
	jogador.anim.play("interacao")
	jogador.anim.frame = 0

	# Aguarda os três quadros da mineração (5 FPS).
	# Evita que o jogador fique bloqueado caso o sinal
	# de conclusão da animação não seja emitido.
	# O golpe da picareta acerta o cristal no segundo quadro.
	await get_tree().create_timer(0.25).timeout
	Sons.tocar("minerar", 0.0, 0.08)
	_lascas()
	await get_tree().create_timer(0.35).timeout

	picaretadas += 1

	# Na terceira picaretada, inicia a emboscada.
	if picaretadas == PICARETADAS_EMBOSCADA:
		await _ativar_emboscada()
	elif picaretadas == PICARETADAS_EASTER_EGG:
		await _achar_cristal_dourado()

	# Devolve o controle ao jogador.
	jogador.interagindo = false
	jogador.bloqueado = false
	minerando = false


# -------------------------------------------------- Emboscada

func _ativar_emboscada() -> void:
	emboscada_ativada = true
	get_tree().set_meta("emboscada_camara", true)
	Sons.tocar_musica("tensao", 0.4)

	# Pequena pausa antes do disparo.
	await get_tree().create_timer(0.2).timeout

	# A flecha parte da entrada superior direita.
	var origem := ponto_saida

	# A flecha erra Spike e atinge o cristal principal.
	var destino := _coordenada(Vector2(615, 400))

	flecha.position = origem

	# A textura original aponta para a esquerda.
	# Soma PI para alinhar a ponta com a direção do disparo.
	flecha.rotation = (destino - origem).angle() + PI

	flecha.show()
	Sons.tocar("flecha_zunido", 0.0, 0.0)

	# Anima o deslocamento da flecha.
	var disparo := create_tween()

	disparo.tween_property(
		flecha,
		"position",
		destino,
		0.35
	)

	await disparo.finished
	Sons.tocar("flecha_impacto", 0.0, 0.0)
	_lascas()

	# Spike reage à presença dos invasores.
	FolhaSprites.posar(jogador.anim, "alerta")
	Sons.tocar("spike_alerta", 0.0, 0.0)

	_mostrar_aviso("?!")

	await get_tree().create_timer(1.0).timeout

	aviso.hide()


# -------------------------------------------------- Easter egg

func _achar_cristal_dourado() -> void:
	get_tree().set_meta("cristal_dourado_obtido", true)
	Sons.tocar("cristal_quebra", 0.0, 0.0)
	EfeitosCombate.explosao(self, ponto_mineracao + Vector2(-20, -40), Color(1.0, 0.85, 0.3), 36, 170.0)
	Progresso.adicionar_item("cristal_dourado")
	await get_tree().create_timer(0.4).timeout
	Sons.tocar("vitoria", -4.0, 0.0)
	_mostrar_aviso("Cristal Dourado obtido! (acessório)")
	await get_tree().create_timer(2.2).timeout
	aviso.hide()


## Lascas de cristal a cada picaretada.
func _lascas() -> void:
	EfeitosCombate.explosao(self, ponto_mineracao + Vector2(-25, -45), Color(0.55, 0.95, 1.0), 10, 90.0)


# -------------------------------------------------- Depuração

# Visualiza a área caminhável e os pontos de interação.
func _draw() -> void:
	if not (MOSTRAR_COLISAO or get_tree().has_meta("revisao_salas")) or jogador == null:
		return

	var pontos := jogador.area_caminhavel.duplicate()

	if not pontos.is_empty():
		pontos.append(pontos[0])
		draw_polyline(pontos, Color.GREEN, 2.0)

	draw_circle(ponto_mineracao, 6.0, Color.YELLOW)
	draw_circle(ponto_saida, 6.0, Color.CYAN)


func _objetivo() -> String:
	if emboscada_ativada:
		return "descobrir quem atirou: siga pela passagem do alto, à direita"
	if not _tem_picareta():
		return "achar uma picareta para minerar os cristais"
	return "minerar o cristal grande com a picareta"
