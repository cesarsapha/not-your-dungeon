extends Node2D
## Sala de resgate — quarta tela da primeira fase.
## Spike encontra Gordot aprisionado pelos mercenários.

const CENARIO := "res://arte/cenarios/masmorra_1/sala_resgate.png"
const TEXTURA_GORDOT := "res://arte/personagens/monstros/gordot_preso.png"

# Ativa a visualização temporária das colisões.
const MOSTRAR_COLISAO := false

# Distâncias de interação em pixels da tela.
const DISTANCIA_CHAVE := 55.0
const DISTANCIA_GORDOT := 90.0
# A última sala possui uma cena própria para apresentar o chefe.
# Fim da Fase 1.1 (GDD): depois de libertar o Gordot, os dois seguem para a próxima área.
# A tela de conclusão da Fase 1.1 leva ao corredor estreito (Fase 1.2).
const PROXIMA_CENA := "res://cenas/fase_concluida.tscn"
# Depois da luta, dá para voltar pela escadaria esquerda até a câmara dos cristais.
const SALA_ANTERIOR := "res://cenas/camara_cristais.tscn"
const TRANSICAO = preload("res://scripts/exploracao/transicao_combate.gd")
const VELOCIDADE_GORDOT := 185.0
const DISTANCIA_SEGUIR := 78.0

# Falas provisórias: a equipe pode editar o texto sem mudar a lógica.
const DIALOGO := [
	["Gordot", "Obrigado por me libertar... Eu e Kepis, meu amigo goblin estávamos sendo perseguidos por mercenários."],
	["Gordot", "Encontramos esta masmorra durante a fuga e tentamos nos esconder aqui, mas eles nos alcançaram."],
	["Gordot", "Precisamos sair daqui. Tinha mais mercenários nos perseguindo."],
	["Spike", "Esta é a nossa masmorra. Não podemos simplesmente deixá-los invadir."],
	["Spike", "Vamos enfrentá-los. Juntos teremos uma chance melhor."],
	["Gordot", "Certo. Conte comigo."]
]

var jogador: Jogador
var gordot_preso: Sprite2D
var gordot_livre: AnimatedSprite2D
var chave: ItemColetavel
var aviso: Label
var ponto_chave: Vector2
var mensagem_temporaria := false

# Nó que representa a posição dos pés de Gordot e caminho percorrido por Spike.
var apoio_gordot: Node2D
var rastro: Array[Vector2] = []
var ultima_animacao_gordot := "andar_frente"
var _tempo_passos_gordot := 0.0

# Interface de diálogo, seguindo o estilo da sala do trono.
var caixa_dialogo: Panel
var dialogo: CaixaDialogo
var indice_fala := -1

# Escala e deslocamento do cenário na tela.
var escala: float
var deslocamento: float

# Posições utilizadas nos eventos da sala.
var ponto_resgate: Vector2
var ponto_saida: Vector2
var area_volta: Rect2


func _ready() -> void:
	# Antes da luta os mercenários vigiam a jaula: música tensa
	Sons.tocar_musica(Cenarios.musica("sala_resgate") if get_tree().get_meta("resgate_vencido", false) else "tensao", 1.2)
	Sons.tocar_ambiente(Cenarios.ambiente("sala_resgate"))
	var hud := HudExploracao.new()
	add_child(hud)
	hud.fonte_objetivo = _objetivo
	# -------------------------------------------------- Cenário
	# Ordena os personagens pela posição vertical dos pés.
	# Quem estiver mais abaixo na tela será desenhado na frente.
	y_sort_enabled = true

	# Carrega a imagem de fundo da sala.
	var fundo := Sprite2D.new()
	fundo.texture = load(CENARIO)
	fundo.centered = false
	fundo.z_index = -1

	# Ajusta o cenário à resolução do jogo,
	# preservando a proporção da imagem original.
	escala = 720.0 / fundo.texture.get_height()
	deslocamento = (
		1280.0 - fundo.texture.get_width() * escala
	) / 2.0

	fundo.scale = Vector2(escala, escala)
	fundo.position = Vector2(deslocamento, 0)
	add_child(fundo)

	# -------------------------------------------------- Jogador

	jogador = Jogador.new()

	# Spike aparece na escadaria esquerda.
	jogador.position = _coordenada(Vector2(245, 325))
	var veio_da_camara := Navegacao.origem(get_tree()) == SALA_ANTERIOR
	# Após vencer, Spike retorna ao centro da área de combate (ou ao pé da escada, se voltou da câmara).
	if get_tree().get_meta("resgate_vencido", false):
		jogador.position = _coordenada(Vector2(255, 345) if veio_da_camara else Vector2(420, 480))
	jogador.limites = Rect2(0, 0, 1280, 720)

	_atualizar_colisoes()
	add_child(jogador)

	# Posição de Gordot, próxima à parede do fundo.
	ponto_resgate = _coordenada(Vector2(710, 410))

	# Gordot permanece preso até ser libertado pelo jogador.
	if not get_tree().get_meta("gordot_recrutado", false):
		_criar_gordot_preso()
	else:
		_criar_gordot_livre()
		if veio_da_camara and is_instance_valid(apoio_gordot):
			apoio_gordot.position = jogador.position + Vector2(0, -4)
			rastro.clear()

	# Saída pela escadaria direita.
	ponto_saida = _coordenada(Vector2(1000, 305))
	# Volta: topo da escadaria esquerda (a entrada fica logo abaixo).
	area_volta = Rect2(_coordenada(Vector2(200, 258)), Vector2(82, 32) * escala)
	MarcadorSaida.criar(self, Rect2(ponto_saida - Vector2(25, 25), Vector2(50, 50)), jogador, Vector2.RIGHT)
	MarcadorSaida.criar(self, area_volta, jogador, Vector2.UP)

	# A chave surge no chão somente após a vitória.
	ponto_chave = _coordenada(Vector2(620, 560))
	_criar_aviso()
	_criar_dialogo()
	if get_tree().get_meta("resgate_vencido", false) and not get_tree().get_meta("chave_coletada", false) and not get_tree().get_meta("gordot_recrutado", false):
		_criar_chave()

	queue_redraw()

	# Na primeira entrada, inicia a batalha automaticamente.
	# A chamada adiada evita trocar a cena enquanto ela ainda está sendo montada.
	if not get_tree().get_meta("resgate_vencido", false):
		jogador.bloqueado = true
		_iniciar_combate.call_deferred()


# Recalcula os limites quando Gordot é libertado.
func _atualizar_colisoes() -> void:
	# Evita paredes, colunas, cristais e obstáculos.
	var pontos := PackedVector2Array([
		Vector2(205, 280),
		Vector2(275, 265),
		Vector2(320, 345),
		Vector2(420, 380),
		Vector2(565, 385),
		Vector2(790, 355),
		Vector2(955, 260),
		Vector2(1040, 285),
		Vector2(1060, 325),
		Vector2(975, 450),
		Vector2(980, 505),
		Vector2(990, 610),
		Vector2(975, 670),
		Vector2(910, 715),
		Vector2(850, 650),
		Vector2(780, 655),
		Vector2(650, 685),
		Vector2(610, 770),
		Vector2(440, 770),
		Vector2(425, 670),
		Vector2(280, 625),
		Vector2(185, 600),
		Vector2(165, 530),
		Vector2(190, 460),
		Vector2(245, 405),
		Vector2(200, 360)
	])

	# Acrescenta o recuo que impede a passagem pelos pés de Gordot preso.
	if not get_tree().get_meta("gordot_recrutado", false):
		pontos.insert(5, Vector2(610, 375))
		pontos.insert(6, Vector2(610, 460))
		pontos.insert(7, Vector2(810, 460))
		pontos.insert(8, Vector2(810, 345))

	# Converte os pontos da imagem para a tela do jogo.
	var poligono := PackedVector2Array()

	for ponto in pontos:
		poligono.append(_coordenada(ponto))

	jogador.area_caminhavel = poligono


# Converte coordenadas da imagem original
# para as coordenadas utilizadas pelo jogo.
func _coordenada(ponto: Vector2) -> Vector2:
	return ponto * escala + Vector2(deslocamento, 0)


# Cria o sprite estático de Gordot acorrentado.
func _criar_gordot_preso() -> void:
	# Verifica se a textura existe antes de carregar.
	if not ResourceLoader.exists(TEXTURA_GORDOT):
		push_error("Textura de Gordot preso não encontrada.")
		return

	gordot_preso = Sprite2D.new()
	gordot_preso.texture = load(TEXTURA_GORDOT)

	# Define a altura visual de Gordot ajoelhado.
	var tamanho := 90.0 / gordot_preso.texture.get_height()
	gordot_preso.scale = Vector2(tamanho, tamanho)

	# Alinha a base do sprite ao ponto de resgate.
	gordot_preso.position = ponto_resgate
	gordot_preso.offset.y = -gordot_preso.texture.get_height() / 2.0

	gordot_preso.z_index = 0

	add_child(gordot_preso)


# -------------------------------------------------- Depuração

# Exibe os limites de movimentação e pontos de interação.
func _draw() -> void:
	if not (MOSTRAR_COLISAO or get_tree().has_meta("revisao_salas")) or jogador == null:
		return

	var pontos := jogador.area_caminhavel.duplicate()

	if not pontos.is_empty():
		pontos.append(pontos[0])
		draw_polyline(pontos, Color.GREEN, 2.0)

	# Amarelo: localização de Gordot.
	draw_circle(ponto_resgate, 6.0, Color.YELLOW)

	# Azul: saída para a próxima sala.
	draw_circle(ponto_saida, 6.0, Color.CYAN)

# Inicia o primeiro combate da fase.
func _iniciar_combate() -> void:
	jogador.bloqueado = true

	# Informa ao sistema de combate qual encontro deve carregar.
	get_tree().set_meta("encontro", "resgate")

	# Mostra os invasores durante a introdução, antes da troca de cena.
	TRANSICAO.criar_pose(self, "res://arte/inimigos/mercenario_sprites", 100.0, _coordenada(Vector2(580, 465)), true)
	TRANSICAO.criar_pose(self, "res://arte/inimigos/mercenario_arqueiro_sprites", 100.0, _coordenada(Vector2(850, 470)), true)
	await TRANSICAO.executar(self, "EMBOSCADA!")
	get_tree().change_scene_to_file("res://cenas/combate.tscn")

# -------------------------------------------------- Chave e resgate

# Chave das correntes no chão (sprite de arte/objetos/chave_sprites).
func _criar_chave() -> void:
	chave = ItemColetavel.criar("res://arte/objetos/chave_sprites", ponto_chave, 26.0)
	add_child(chave)


# Texto de interação, desenhado acima dos personagens.
func _criar_aviso() -> void:
	aviso = AvisoTexto.new()
	aviso.add_theme_font_size_override("font_size", 19)
	aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	aviso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	aviso.z_index = 10
	aviso.hide()
	add_child(aviso)


func _mostrar_aviso(texto: String) -> void:
	aviso.text = texto
	aviso.size = Vector2(440, 30)
	aviso.position = jogador.position + Vector2(-220, -145)
	aviso.show()


# Atualiza os avisos conforme o progresso e a posição de Spike.
func _process(delta: float) -> void:
	if jogador == null or jogador.bloqueado or mensagem_temporaria:
		if is_instance_valid(gordot_livre):
			_tempo_passos_gordot = 0.0
			Seguidor.animar_caminhada(gordot_livre, Vector2.ZERO, ultima_animacao_gordot, 0.0)
		return
	if not get_tree().get_meta("resgate_vencido", false):
		return

	_seguir_spike(delta)

	if area_volta.has_point(jogador.position):
		jogador.bloqueado = true
		Sons.tocar("transicao_sala", 0.0, 0.04)
		Navegacao.saindo_de(self)
		get_tree().change_scene_to_file(SALA_ANTERIOR)
		return

	if is_instance_valid(chave) and jogador.position.distance_to(ponto_chave) <= DISTANCIA_CHAVE:
		_mostrar_aviso("[Z] Coletar chave")
	elif not get_tree().get_meta("gordot_recrutado", false) and jogador.position.distance_to(ponto_resgate) <= DISTANCIA_GORDOT:
		if get_tree().get_meta("chave_coletada", false):
			_mostrar_aviso("[Z] Libertar Gordot")
		else:
			_mostrar_aviso("Preciso da chave das correntes.")
	elif jogador.position.distance_to(ponto_saida) <= 55.0:
		if get_tree().get_meta("gordot_recrutado", false):
			if ResourceLoader.exists(PROXIMA_CENA):
				_mostrar_aviso("[Z] Avançar")
			else:
				_mostrar_aviso("Cena final não encontrada.")
		else:
			_mostrar_aviso("Preciso libertar Gordot primeiro.")
	else:
		aviso.hide()


# Uma interação por pressionamento de Z, sem repetição automática.
func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey:
		return
	if not event.pressed or event.echo or event.physical_keycode != KEY_Z:
		return
	# Durante o diálogo, Z avança as falas mesmo com Spike bloqueado.
	if is_instance_valid(caixa_dialogo) and caixa_dialogo.visible:
		_proxima_fala()
		return
	if jogador == null or jogador.bloqueado or mensagem_temporaria:
		return
	if not get_tree().get_meta("resgate_vencido", false):
		return

	if is_instance_valid(chave) and jogador.position.distance_to(ponto_chave) <= DISTANCIA_CHAVE:
		# Registra a chave como item de missão e a guarda na bolsa (menu [C] > Bolsa).
		get_tree().set_meta("chave_coletada", true)
		Progresso.adicionar_item("chave_correntes")
		Sons.tocar("chave", 0.0, 0.0)
		chave.coletar()      # anima a coleta e some sozinha
		chave = null
		await _mensagem("Chave das correntes obtida!")
	elif not get_tree().get_meta("gordot_recrutado", false) and get_tree().get_meta("chave_coletada", false) and jogador.position.distance_to(ponto_resgate) <= DISTANCIA_GORDOT:
		_libertar_gordot()
	elif get_tree().get_meta("gordot_recrutado", false) and jogador.position.distance_to(ponto_saida) <= 55.0:
		# Fim da Fase 1.1: segue para a tela de conclusão.
		if ResourceLoader.exists(PROXIMA_CENA):
			jogador.bloqueado = true
			Sons.tocar("transicao_sala", 0.0, 0.04)
			var erro := get_tree().change_scene_to_file(PROXIMA_CENA)
			if erro != OK:
				jogador.bloqueado = false


# Substitui Gordot preso pela pose normal da folha de exploração.
func _criar_gordot_livre() -> void:
	gordot_livre = FolhaSprites.criar("res://arte/personagens/monstros/gordot_sprites", 125.0)
	if gordot_livre == null:
		push_warning("Folha de Gordot não encontrada.")
		return
	# A folha usa um deslocamento próprio para alinhar os pés.
	# Um nó pai mantém esse deslocamento e permite ordenar pela profundidade.
	apoio_gordot = Node2D.new()
	apoio_gordot.position = ponto_resgate
	add_child(apoio_gordot)
	apoio_gordot.add_child(gordot_livre)
	# Registra o ponto inicial do trajeto para o seguidor.
	rastro.clear()
	rastro.append(jogador.position)
	FolhaSprites.posar(gordot_livre, "andar_frente", 0)


# Liberta e recruta Gordot, removendo o obstáculo das correntes.
func _libertar_gordot() -> void:
	get_tree().set_meta("gordot_recrutado", true)
	# A chave fica nas correntes abertas: sai da bolsa
	Progresso.remover_item("chave_correntes")
	Sons.tocar("cela_abrir", 0.0, 0.0)
	# Gordot passa a fazer parte da equipe guardada no Progresso (combates das próximas fases)
	Progresso.recrutar("Gordot")
	if is_instance_valid(gordot_preso):
		gordot_preso.queue_free()
		gordot_preso = null
	_criar_gordot_livre()
	_atualizar_colisoes()
	queue_redraw()
	_iniciar_dialogo()


# Mantém a mensagem visível por um breve período.
func _mensagem(texto: String) -> void:
	mensagem_temporaria = true
	jogador.bloqueado = true
	_mostrar_aviso(texto)
	await get_tree().create_timer(1.5).timeout
	aviso.hide()
	jogador.bloqueado = false
	mensagem_temporaria = false


# -------------------------------------------------- Diálogo

# Caixa de diálogo comum (scripts/comum/caixa_dialogo.gd); a sala controla as falas.
func _criar_dialogo() -> void:
	dialogo = CaixaDialogo.new()
	add_child(dialogo)
	caixa_dialogo = dialogo.caixa


# Bloqueia a exploração enquanto os personagens conversam.
func _iniciar_dialogo() -> void:
	jogador.bloqueado = true
	aviso.hide()
	indice_fala = -1
	caixa_dialogo.show()
	_proxima_fala()


# Avança uma fala por pressionamento de Z e libera o jogador no final.
func _proxima_fala() -> void:
	if dialogo.digitando():
		dialogo.completar()
		return
	indice_fala += 1
	if indice_fala >= DIALOGO.size():
		caixa_dialogo.hide()
		await _mensagem("Gordot entrou para a equipe!")
		return
	var quem: String = DIALOGO[indice_fala][0]
	var sprite: AnimatedSprite2D = jogador.anim if quem == "Spike" else gordot_livre
	var textura: Texture2D = null
	if is_instance_valid(sprite) and sprite.sprite_frames.has_animation("retrato"):
		textura = FolhaSprites.textura(sprite, "retrato")
	Sons.tocar("dialogo_avancar", 0.0, 0.03)
	dialogo.exibir(quem, DIALOGO[indice_fala][1], textura)


# -------------------------------------------------- Seguidor

# Gordot percorre os pontos por onde Spike passou, em vez de cortar caminho
# diretamente até ele. Assim acompanha as curvas e contorna os obstáculos.
func _seguir_spike(delta: float) -> void:
	if not is_instance_valid(apoio_gordot) or not is_instance_valid(gordot_livre):
		return
	var anterior := apoio_gordot.position
	apoio_gordot.position = Seguidor.avancar_rastro(anterior, rastro, jogador.position, DISTANCIA_SEGUIR, VELOCIDADE_GORDOT * delta)
	var movimento := apoio_gordot.position - anterior
	if movimento.length_squared() < 0.000001:
		_tempo_passos_gordot = 0.0
	else:
		_tempo_passos_gordot += delta
	ultima_animacao_gordot = Seguidor.animar_caminhada(gordot_livre, movimento, ultima_animacao_gordot, _tempo_passos_gordot)


func _objetivo() -> String:
	var arvore := get_tree()
	if arvore.get_meta("gordot_recrutado", false):
		return "seguir com Gordot pela saída da sala"
	if not arvore.get_meta("resgate_vencido", false):
		return "investigar quem está preso nesta sala"
	if not arvore.get_meta("chave_coletada", false):
		return "pegar a chave da cela que o mercenário deixou cair"
	return "libertar o prisioneiro com a chave"
