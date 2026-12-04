class_name SalaBase
extends Node2D
## Base das salas de exploração das Fases 1.2 a 1.5.
## Reúne o que as salas da Fase 1.1 faziam cada uma por conta própria: cenário ajustado à
## tela, Spike com área caminhável, aliados seguindo, avisos de interação, diálogos,
## saídas e transições. As salas novas só descrevem o próprio conteúdo.
##
## Como fazer uma sala:
##   extends SalaBase
##   func _ready() -> void:
##       montar("biblioteca", AREA, Vector2(200, 330))        # id do cenário, chão, entrada
##       adicionar_moeda("bib_moeda_1", p(500, 600))
##       adicionar_interacao(p(600, 400), "Ler livro", _ler_livro)
##       adicionar_saida(Rect2(...), "res://cenas/proxima.tscn")
##
## Coordenadas: p(x, y) converte um ponto da IMAGEM do cenário para a tela.
## Controles: setas/WASD andam, Z interage, C (ou Tab) abre o menu da equipe.

const TRANSICAO = preload("res://scripts/exploracao/transicao_combate.gd")

## Folha e altura de cada monstro na exploração.
const FOLHAS_EQUIPE := {
	"Spike": ["res://arte/personagens/monstros/spike_sprites", 110.0],
	"Gordot": ["res://arte/personagens/monstros/gordot_sprites", 125.0],
	"Thyr": ["res://arte/personagens/monstros/thyr_sprites", 118.0],
}
## Distância para pegar moedas só passando por cima.
const ALCANCE_MOEDA := 34.0

var id_cenario := ""
var fundo_cenario: Sprite2D
var escala := 1.0
var deslocamento := 0.0
## Nó com ordenação por Y: personagens, baús e itens (quem está mais abaixo fica na frente).
var mundo: Node2D
var jogador: Jogador
## nome -> Seguidor (Gordot, Thyr...)
var seguidores := {}
var hud: HudExploracao
## Setas das saídas (acendem com o jogador por perto).
var marcadores_saida: Array[MarcadorSaida] = []
## Cena de onde o grupo veio (Navegacao): ao voltar de uma sala, ele aparece na porta dela.
var _origem := ""
var dialogo: CaixaDialogo
var aviso: Label
var cortina: ColorRect
## Cada interação: {pos, raio, texto (String ou Callable), acao (Callable), ligada (bool)}
var interacoes: Array[Dictionary] = []
## Cada saída: {area (Rect2 na tela), cena, pode (Callable), aviso, chegada (Vector2)}
var saidas: Array[Dictionary] = []
## Moedas no chão: {item, valor, marca}
var moedas: Array[Dictionary] = []
## Contador de bloqueios (diálogo, mensagem, menu, transição).
var _bloqueios := 0
var saindo := false
## Último texto mostrado no aviso (antes de o AvisoTexto tirar o prefixo de tecla).
var _ultimo_aviso := ""
## Mostra o polígono caminhável e as saídas (para ajustar cenários novos).
var mostrar_colisao := false
var autoteste := false


# ---------------------------------------------------------------- Montagem

## Monta cenário, Spike, seguidores, HUD e diálogo.
## area: polígono caminhável em coordenadas da imagem (ou da tela, se em_tela = true).
func montar(id: String, area: PackedVector2Array, entrada: Vector2, em_tela := false) -> void:
	autoteste = "--autoteste" in OS.get_cmdline_user_args()
	RenderingServer.set_default_clear_color(Color(0.04, 0.05, 0.07))
	id_cenario = id
	_origem = Navegacao.origem(get_tree())
	Sons.tocar_musica(Cenarios.musica(id), 1.2)
	Sons.tocar_ambiente(Cenarios.ambiente(id))
	mostrar_colisao = mostrar_colisao or get_tree().has_meta("revisao_salas")
	var fundo := Cenarios.montar(self, id)
	fundo_cenario = fundo
	escala = fundo.get_meta("escala")
	deslocamento = fundo.get_meta("deslocamento")

	mundo = Node2D.new()
	mundo.y_sort_enabled = true
	add_child(mundo)

	jogador = Jogador.new()
	jogador.position = entrada if em_tela else p(entrada.x, entrada.y)
	jogador.limites = Rect2(0, 0, 1280, 720)
	var poligono := PackedVector2Array()
	for ponto in area:
		poligono.append(ponto if em_tela else p(ponto.x, ponto.y))
	jogador.area_caminhavel = poligono
	mundo.add_child(jogador)
	_criar_seguidores()

	aviso = AvisoTexto.new()
	aviso.add_theme_font_size_override("font_size", 19)
	aviso.size = Vector2(520, 30)
	aviso.z_index = 30
	aviso.hide()
	add_child(aviso)

	hud = HudExploracao.new()
	add_child(hud)
	dialogo = CaixaDialogo.new()
	add_child(dialogo)

	var camada := CanvasLayer.new()
	camada.layer = 50
	add_child(camada)
	cortina = ColorRect.new()
	cortina.color = Color(0, 0, 0, 1)
	cortina.size = Vector2(1280, 720)
	cortina.mouse_filter = Control.MOUSE_FILTER_IGNORE
	camada.add_child(cortina)
	create_tween().tween_property(cortina, "color:a", 0.0, 0.5)
	queue_redraw()
	# Depois que a sala registrar as saídas: se o grupo voltou de outra sala, vai para a porta dela
	_posicionar_pela_origem.call_deferred()


## Gordot, Thyr... seguem em fila atrás do Spike (cada um segue o anterior).
func _criar_seguidores() -> void:
	var anterior: Node2D = jogador
	var i := 1
	for nome in Progresso.equipe:
		if nome == "Spike" or not FOLHAS_EQUIPE.has(nome):
			continue
		var pos := jogador.position + Vector2(-26 * i, -14 * i)
		if not Geometry2D.is_point_in_polygon(pos, jogador.area_caminhavel):
			pos = jogador.position + Vector2(0, 25 * i)
		if not Geometry2D.is_point_in_polygon(pos, jogador.area_caminhavel):
			pos = jogador.position
		adicionar_seguidor(nome, anterior, pos)
		anterior = seguidores[nome]
		i += 1


func adicionar_seguidor(nome: String, lider: Node2D, pos: Vector2) -> Seguidor:
	var s := Seguidor.criar(FOLHAS_EQUIPE[nome][0], FOLHAS_EQUIPE[nome][1], lider)
	s.position = pos
	mundo.add_child(s)
	seguidores[nome] = s
	return s


## Converte um ponto da imagem do cenário para a tela.
func p(x: float, y: float) -> Vector2:
	return Vector2(x, y) * escala + Vector2(deslocamento, 0)


## Pose parada de um personagem no mundo (NPCs, inimigos antes do combate).
func pose(folha: String, altura: float, pos: Vector2, animacao := "parado", esquerda := false, quadro := 0) -> AnimatedSprite2D:
	var apoio := Node2D.new()
	apoio.position = pos
	mundo.add_child(apoio)
	var anim := FolhaSprites.criar(folha, altura, esquerda)
	if anim == null:
		return null
	apoio.add_child(anim)
	if anim.sprite_frames.has_animation(animacao):
		if anim.sprite_frames.get_animation_loop(animacao):
			anim.play(animacao)
		else:
			FolhaSprites.posar(anim, animacao, quadro)
	return anim


## Imagem avulsa apoiada no chão (vendedor, animal de carga...). Sem a arte, não cria nada.
func imagem(caminho: String, altura: float, pos: Vector2, espelhar := false) -> Sprite2D:
	if not ResourceLoader.exists(caminho):
		push_warning("Arte não encontrada: %s" % caminho)
		return null
	var apoio := Node2D.new()
	apoio.position = pos
	mundo.add_child(apoio)
	var s := Sprite2D.new()
	s.texture = load(caminho)
	var esc := altura / s.texture.get_height()
	s.scale = Vector2(esc, esc)
	s.flip_h = espelhar
	s.position = Vector2(0, -altura / 2.0)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if esc < 1.0 else CanvasItem.TEXTURE_FILTER_NEAREST
	apoio.add_child(s)
	return s


# ---------------------------------------------------------------- Conteúdo da sala

## Profundidade: recorta um pedaço do cenário (pilar, arco...) e o desenha por cima de quem
## estiver ATRÁS dele. `regiao` em coordenadas da tela; `base_y` é a linha do chão do objeto:
## personagens com os pés acima dela (mais ao fundo) ficam escondidos pelo recorte.
func adicionar_oclusor(regiao: Rect2, base_y: float) -> Sprite2D:
	if fundo_cenario == null or fundo_cenario.texture == null:
		return null
	var apoio := Node2D.new()
	apoio.position = Vector2(0, base_y)
	mundo.add_child(apoio)
	var recorte := Sprite2D.new()
	recorte.texture = fundo_cenario.texture
	recorte.centered = false
	recorte.region_enabled = true
	recorte.region_rect = Rect2((regiao.position - Vector2(deslocamento, 0)) / escala, regiao.size / escala)
	recorte.scale = Vector2(escala, escala)
	recorte.position = regiao.position - apoio.position
	recorte.modulate = fundo_cenario.modulate
	recorte.texture_filter = fundo_cenario.texture_filter
	apoio.add_child(recorte)
	return recorte


## Interação com Z. texto pode ser String ou Callable que devolve String ("" = sem interação).
func adicionar_interacao(pos: Vector2, texto: Variant, acao: Callable, raio := 75.0) -> Dictionary:
	var i := {"pos": pos, "raio": raio, "texto": texto, "acao": acao, "ligada": true}
	interacoes.append(i)
	return i


## Saída da sala. pode: Callable que devolve bool (vazio = sempre liberada).
## chegada: onde o grupo aparece quando VOLTA da cena de destino por esta mesma porta
## (precisa ficar dentro da área caminhável e fora da área da saída).
func adicionar_saida(area: Rect2, cena: String, pode := Callable(), texto_bloqueio := "", marcador := true, chegada := Vector2.INF) -> void:
	saidas.append({"area": area, "cena": cena, "pode": pode, "aviso": texto_bloqueio, "chegada": chegada})
	if marcador:
		marcadores_saida.append(MarcadorSaida.criar(self, area, jogador))
	queue_redraw()


## Saída de volta para a sala anterior (sempre liberada).
func adicionar_volta(area: Rect2, cena: String, chegada: Vector2) -> void:
	adicionar_saida(area, cena, Callable(), "", true, chegada)
	saidas.back()["volta"] = true


## Se o grupo veio de uma sala que tem porta aqui, coloca Spike e aliados junto dela.
func _posicionar_pela_origem() -> void:
	if _origem == "":
		return
	for s in saidas:
		if s.cena != _origem or s.chegada == Vector2.INF:
			continue
		jogador.position = s.chegada
		# Aliados logo atrás (o Spike fica na frente até o grupo andar)
		var pos: Vector2 = s.chegada
		for seg: Seguidor in seguidores.values():
			pos += Vector2(0, -3)
			seg.reposicionar(pos)
		return


## Moeda no chão: é pega só de passar por cima. A marca evita pegar de novo ao voltar.
func adicionar_moeda(marca: String, pos: Vector2, valor := 5) -> void:
	if Progresso.tem(marca):
		return
	var item := ItemColetavel.criar("res://arte/objetos/moeda_sprites", pos, 20.0)
	mundo.add_child(item)
	moedas.append({"item": item, "valor": valor, "marca": marca})


## Item no chão pego com Z (equipamentos, consumíveis, pergaminhos).
func adicionar_item_chao(marca: String, id_item: String, pos: Vector2, altura := 30.0, depois := Callable()) -> void:
	if Progresso.tem(marca):
		return
	var folha := "res://arte/objetos/%s_sprites" % str(CatalogoItens.dados(id_item).get("icone", id_item))
	var item := ItemColetavel.criar(folha, pos, altura)
	mundo.add_child(item)
	# A ação é criada depois da interação para poder desligá-la (lambdas copiam variáveis locais)
	var interacao := adicionar_interacao(pos, "Pegar " + CatalogoItens.nome(id_item), Callable(), 60.0)
	interacao.acao = func() -> void:
		interacao.ligada = false
		Progresso.marcar(marca)
		item.coletar()
		await receber_item(id_item)
		if depois.is_valid():
			await depois.call()


## Baú: ao abrir dá moedas e itens. conteudo = {"moedas": 20, "itens": ["pocao"]}
func adicionar_bau(marca: String, pos: Vector2, conteudo: Dictionary) -> Bau:
	var bau := Bau.criar(pos, Progresso.tem(marca))
	mundo.add_child(bau)
	var texto := func() -> String: return "" if bau.aberto else "Abrir baú"
	var interacao := adicionar_interacao(pos + Vector2(0, 10), texto, Callable(), 80.0)
	interacao.acao = func() -> void:
		interacao.ligada = false
		Progresso.marcar(marca)
		Sons.tocar("bau_abrir", 0.0, 0.0)
		bau.abrir()
		await get_tree().create_timer(0.4).timeout
		var valor := int(conteudo.get("moedas", 0))
		if valor > 0:
			Progresso.ganhar_dinheiro(valor)
			Sons.tocar("moeda", 0.0, 0.0)
			await mensagem("+%d moedas!" % valor, 1.2)
		for id: String in conteudo.get("itens", []):
			await receber_item(id)
		if valor == 0 and conteudo.get("itens", []).is_empty():
			await mensagem("Vazio... os invasores chegaram antes.", 1.4)
	interacao.ligada = not bau.aberto
	return bau


## Guarda o item no Progresso e avisa o jogador.
func receber_item(id: String) -> void:
	Progresso.adicionar_item(id)
	if CatalogoItens.tipo(id) == "pergaminho":
		await _ler_pergaminho_agora(id)
	elif CatalogoItens.eh_equipamento(id):
		Sons.tocar("menu_confirmar", 0.0, 0.0)
		await mensagem("Obteve %s! (%s)" % [CatalogoItens.nome(id), CatalogoItens.texto_bonus(id)], 1.8)
		if not Progresso.tem("dica_equipamento"):
			Progresso.marcar("dica_equipamento")
			await mensagem("Vista equipamentos no menu [C] > Equipamentos.", 1.8)
	else:
		Sons.tocar("menu_confirmar", 0.0, 0.0)
		await mensagem("Obteve %s!" % CatalogoItens.nome(id), 1.4)


## Pergaminho recém-pego: cada um ensina UM monstro. Pergunta quem aprende (ou guarda na bolsa
## para ler depois no menu [C] > Bolsa, por exemplo quando o Thyr entrar na equipe).
func _ler_pergaminho_agora(id: String) -> void:
	Sons.tocar("pergaminho", 0.0, 0.0)
	var magia := str(CatalogoItens.dados(id).magia)
	var detalhes := {}
	for nome in Progresso.equipe:
		detalhes[nome] = "já conhece" if magia in Progresso.magias_conhecidas(nome) else "%d magias" % Progresso.magias_conhecidas(nome).size()
	bloquear()
	var janela := EscolhaMonstro.criar("Quem vai aprender %s?" % magia, detalhes)
	add_child(janela)
	var escolhido: String = await janela.escolheu
	liberar()
	if escolhido == "":
		await mensagem("Pergaminho guardado na bolsa (menu [C] > Bolsa).", 1.8)
	elif Progresso.ler_pergaminho(escolhido, id):
		await mensagem("%s aprendeu %s!" % [escolhido, magia], 1.8)
		if not Progresso.tem("dica_magias"):
			Progresso.marcar("dica_magias")
			await mensagem("Equipe as magias no menu [C] > Magias.", 1.4)
	else:
		await mensagem("%s já conhece essa magia. Pergaminho guardado na bolsa." % escolhido, 1.8)


# ---------------------------------------------------------------- Fluxo

func ocupado() -> bool:
	return _bloqueios > 0 or saindo or dialogo.aberta


func bloquear() -> void:
	_bloqueios += 1
	jogador.bloqueado = true
	aviso.hide()


func liberar() -> void:
	_bloqueios = maxi(0, _bloqueios - 1)
	if _bloqueios == 0 and not saindo:
		jogador.bloqueado = false


## Diálogo com retratos; bloqueia o grupo enquanto dura.
func falar(falas: Array) -> void:
	bloquear()
	for s: Seguidor in seguidores.values():
		s.parado = true
	await dialogo.falar(falas)
	for s: Seguidor in seguidores.values():
		s.parado = false
	liberar()


## Texto curto acima do Spike.
func mensagem(texto: String, duracao := 1.5) -> void:
	bloquear()
	_mostrar_aviso(texto)
	await get_tree().create_timer(duracao).timeout
	aviso.hide()
	liberar()


func _mostrar_aviso(texto: String) -> void:
	# O AvisoTexto tira o prefixo "[Z] " do texto, então a comparação usa o texto original
	# guardado aqui. Antes o som tocava a cada quadro perto de itens (o "chiado").
	# Avisos de interação ("[Z] ...") não tocam som; só mensagens e saídas bloqueadas.
	if not aviso.visible or _ultimo_aviso != texto:
		if not texto.begins_with("[Z]"):
			Sons.tocar("saida_bloqueada", -2.0, 0.05)
	_ultimo_aviso = texto
	aviso.text = texto
	aviso.position = jogador.position + Vector2(-260, -150)
	aviso.show()


## Escurece a tela e troca de cena.
func ir_para(cena: String) -> void:
	if saindo or get_tree().has_meta("revisao_salas"):
		return
	saindo = true
	jogador.bloqueado = true
	aviso.hide()
	Sons.tocar("transicao_sala", 0.0, 0.04)
	var t := create_tween()
	t.tween_property(cortina, "color:a", 1.0, 0.45)
	await t.finished
	Navegacao.saindo_de(self)
	get_tree().change_scene_to_file(cena)


## Transição de batalha (a mesma faixa da Fase 1.1) e abre o combate.
func iniciar_combate(encontro: String, titulo: String) -> void:
	saindo = true
	jogador.bloqueado = true
	aviso.hide()
	get_tree().set_meta("encontro", encontro)
	await TRANSICAO.executar(self, titulo)
	get_tree().change_scene_to_file("res://cenas/combate.tscn")


func _process(_delta: float) -> void:
	if jogador == null or ocupado():
		return
	_pegar_moedas()
	var i := interacao_proxima()
	if not i.is_empty():
		_mostrar_aviso("[Z] " + _texto(i))
		return
	for s in saidas:
		if (s.area as Rect2).has_point(jogador.position):
			if s.pode.is_valid() and not s.pode.call():
				_mostrar_aviso(s.aviso)
			else:
				ir_para(s.cena)
			return
	aviso.hide()


func _pegar_moedas() -> void:
	for m in moedas.duplicate():
		var item: ItemColetavel = m.item
		if is_instance_valid(item) and not item.coletado and item.position.distance_to(jogador.position) <= ALCANCE_MOEDA:
			Progresso.marcar(m.marca)
			Progresso.ganhar_dinheiro(m.valor)
			Sons.tocar("moeda", -2.0, 0.1)
			item.coletar()
			moedas.erase(m)


## A interação ligada mais próxima ao alcance do Spike ({} se nenhuma).
func interacao_proxima() -> Dictionary:
	var melhor := {}
	var menor := INF
	for i in interacoes:
		if not i.ligada or _texto(i) == "":
			continue
		var d := jogador.position.distance_to(i.pos)
		if d <= i.raio and d < menor:
			menor = d
			melhor = i
	return melhor


func _texto(i: Dictionary) -> String:
	return str(i.texto.call()) if i.texto is Callable else str(i.texto)


## Executa uma interação com o grupo parado.
func interagir(i: Dictionary) -> void:
	bloquear()
	aviso.hide()
	await i.acao.call()
	liberar()


func _unhandled_input(evento: InputEvent) -> void:
	if jogador == null or ocupado():
		return
	if evento.is_action_pressed("confirmar"):
		var i := interacao_proxima()
		if not i.is_empty():
			get_viewport().set_input_as_handled()
			interagir(i)
	elif evento.is_action_pressed("menu"):
		get_viewport().set_input_as_handled()
		abrir_menu_equipe()


func abrir_menu_equipe() -> void:
	bloquear()
	Sons.tocar("menu_abrir", 0.0, 0.0)
	var menu := MenuEquipe.new()
	add_child(menu)
	await menu.fechou
	liberar()


# ---------------------------------------------------------------- Visual auxiliar

func _draw() -> void:
	if not mostrar_colisao or jogador == null:
		return
	var pontos := jogador.area_caminhavel.duplicate()
	if not pontos.is_empty():
		pontos.append(pontos[0])
		draw_polyline(pontos, Color.GREEN, 2.0)
	for obstaculo in jogador.obstaculos:
		draw_rect(obstaculo, Color(1, 0.35, 0.35, 0.6), false, 2.0)
	for s in saidas:
		draw_rect(s.area, Color(0, 1, 1, 0.3))
	for i in interacoes:
		draw_circle(i.pos, 5.0, Color.YELLOW)


## Teste automático: passa por todas as interações ligadas e atravessa a primeira saída.
## Quem chama (testes/teste_fluxo.gd) avança os diálogos.
func percorrer_automatico() -> void:
	for m in moedas.duplicate():
		if is_instance_valid(m.item):
			jogador.position = m.item.position
			await get_tree().process_frame
			await get_tree().process_frame
	var feitas := 0
	while feitas < 30:
		while ocupado() and not saindo:
			await get_tree().process_frame
		if saindo:
			return
		var proxima := {}
		for i in interacoes:
			# Cada interação (com o mesmo texto) no máximo 5 vezes: a estante secreta precisa de 5
			if i.ligada and _texto(i) != "" and int(i.get("vezes_" + _texto(i), 0)) < 5:
				proxima = i
				break
		if proxima.is_empty():
			break
		jogador.position = proxima.pos
		var chave := "vezes_" + _texto(proxima)
		proxima[chave] = int(proxima.get(chave, 0)) + 1
		print("  interação: ", _texto(proxima))
		await interagir(proxima)
		feitas += 1
		await get_tree().process_frame
	for s in saidas:
		if s.get("volta", false):
			continue     # o teste segue sempre em frente
		if not s.pode.is_valid() or s.pode.call():
			print("  saída -> ", s.cena)
			jogador.position = s.area.get_center()
			return
	print("  NENHUMA SAÍDA LIBERADA")
