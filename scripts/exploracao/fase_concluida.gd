extends Node2D
## Tela de conclusão. Usada em dois momentos (metadado "fase_concluida" da SceneTree):
##   "1.1"        fim da Fase 1.1 ("A invasão começa"): Z segue para a Fase 1.2.
##   "masmorra_1" fim da Fase 1.5 e da primeira masmorra: fim da demonstração; Z volta à
##                tela inicial e começa um jogo novo (limpa o progresso).
## Mostra o resumo e os monstros da equipe em pose de vitória.
##
## Teste automático: Godot --path . res://cenas/fase_concluida.tscn -- --autoteste

const TELA_INICIAL := "res://cenas/tela_inicial.tscn"

const TELAS := {
	"1.1": {
		"cenario": "res://arte/cenarios/masmorra_1/sala_resgate.png",
		"titulo": "FASE 1.1 CONCLUÍDA",
		"subtitulo": "Masmorra 1 — Abismo de Cristais  •  A invasão começa",
		"resumo": "Picareta encontrada no corredor\nInvasão descoberta na formação de cristais\nMercenários derrotados\nGordot resgatado e recrutado para o grupo",
		"proxima": "Próxima: Fase 1.2 — Riquezas e armamentos",
		"dica": "Pressione Z para continuar",
		"cena": "res://cenas/corredor_estreito.tscn",
	},
	"masmorra_1": {
		"cenario": "res://arte/cenarios/masmorra_1/sala_final.png",
		"titulo": "ABISMO DE CRISTAIS DEFENDIDO",
		"subtitulo": "Masmorra 1 concluída  •  Fim da demonstração",
		"resumo": "",
		"proxima": "Próxima masmorra: Cripta Infernal (em desenvolvimento)",
		"dica": "Pressione Z para voltar à tela inicial",
		"cena": TELA_INICIAL,
	},
}

var cortina: ColorRect
var pronto := false
var saindo := false
var tela := {}
var id_tela := "1.1"


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color(0.04, 0.05, 0.07))
	id_tela = str(get_tree().get_meta("fase_concluida", "1.1"))
	tela = TELAS.get(id_tela, TELAS["1.1"]).duplicate()
	if id_tela == "masmorra_1":
		tela.resumo = _resumo_masmorra()
	_montar_fundo()
	_montar_personagens()
	_montar_textos()
	_montar_cortina()
	Sons.tocar_musica("conclusao", 1.0)
	Sons.tocar_ambiente("", 1.0)
	var t := create_tween()
	t.tween_property(cortina, "color:a", 0.0, 0.8)
	await t.finished
	pronto = true
	if "--autoteste" in OS.get_cmdline_user_args():
		print("TELA DE CONCLUSÃO (%s): exibida" % id_tela)
		if get_tree().get_meta("teste_fluxo", false):
			return
		get_tree().quit()


func _resumo_masmorra() -> String:
	var linhas: Array[String] = [
		"Equipe: %s" % ", ".join(Progresso.equipe),
		"Magias aprendidas: %d   •   Moedas: %d" % [Progresso.grimorio.size(), Progresso.dinheiro],
		"Magos saqueadores derrotados na biblioteca",
		"Mercenário Líder derrotado na câmara principal",
	]
	return "\n".join(linhas)


func _montar_fundo() -> void:
	var fundo := Sprite2D.new()
	fundo.texture = load(tela.cenario)
	fundo.centered = false
	var escala := 720.0 / fundo.texture.get_height()
	fundo.scale = Vector2(escala, escala)
	fundo.position = Vector2((1280.0 - fundo.texture.get_width() * escala) / 2.0, 0)
	fundo.modulate = Color(0.3, 0.3, 0.36)            # sala escurecida
	add_child(fundo)


## Os monstros da equipe lado a lado, na pose de vitória das folhas de combate.
func _montar_personagens() -> void:
	var folhas := {
		"Spike": ["res://arte/personagens/monstros/spike_sprites", 150.0],
		"Gordot": ["res://arte/personagens/monstros/gordot_sprites", 160.0],
		"Thyr": ["res://arte/personagens/monstros/thyr_sprites", 155.0],
	}
	var nomes: Array[String] = []
	for nome in Progresso.equipe:
		if folhas.has(nome):
			nomes.append(nome)
	if nomes.size() < 2 and id_tela == "1.1":
		nomes.assign(["Spike", "Gordot"])     # aberta direto (teste): a dupla da Fase 1.1
	var espaco := 170.0
	var inicio := 640.0 - espaco * (nomes.size() - 1) / 2.0
	for i in nomes.size():
		var d: Array = folhas[nomes[i]]
		var no := Node2D.new()
		no.position = Vector2(inicio + i * espaco, 300)
		var anim := FolhaSprites.criar(d[0], d[1])
		no.add_child(anim)
		add_child(no)
		FolhaSprites.posar(anim, "vitoria")


func _montar_textos() -> void:
	var camada := CanvasLayer.new()
	add_child(camada)
	# Título numa faixa com filetes de ouro, como as entradas de fase
	var faixa := EstiloUI.faixa_titulo(camada, tela.titulo, tela.subtitulo, 316.0, 46)
	faixa.modulate.a = 0.0
	faixa.create_tween().tween_property(faixa, "modulate:a", 1.0, 0.8).set_delay(0.3)
	# Resumo da fase num quadro, com a próxima etapa em destaque
	var linhas: PackedStringArray = str(tela.resumo).split("\n")
	var altura := linhas.size() * 27.0 + 62.0
	var quadro := EstiloUI.quadro(camada, Vector2(330, 454), Vector2(620, altura))
	var y := 12.0
	for linha in linhas:
		quadro.add_child(EstiloUI.losango(Vector2(26, y + 13), 6, Color(EstiloUI.OURO, 0.7)))
		EstiloUI.rotulo(quadro, linha, Vector2(42, y), Vector2(560, 26), 18, EstiloUI.TEXTO, 4)
		y += 27.0
	EstiloUI.divisoria(quadro, Vector2(20, y + 4), 580)
	EstiloUI.rotulo(quadro, tela.proxima, Vector2(0, y + 10), Vector2(620, 30), 17, EstiloUI.CRISTAL, 4,
		HORIZONTAL_ALIGNMENT_CENTER)
	quadro.modulate.a = 0.0
	quadro.create_tween().tween_property(quadro, "modulate:a", 1.0, 0.6).set_delay(0.7)
	# Tecla para seguir, piscando devagar
	var dica := Control.new()
	dica.mouse_filter = Control.MOUSE_FILTER_IGNORE
	camada.add_child(dica)
	var texto_dica := str(tela.dica).replace("Pressione Z para ", "")
	var fim := EstiloUI.dica_tecla(dica, 0, 0, "Z", texto_dica)
	dica.position = Vector2(640 - (fim - 14) / 2.0, 470 + altura + 4)
	var t := create_tween().set_loops()
	t.tween_property(dica, "modulate:a", 0.4, 0.9)
	t.tween_property(dica, "modulate:a", 1.0, 0.9)


func _texto(pai: Node, texto: String, y: float, tamanho: int, cor: Color, contorno: int) -> Label:
	var l := Label.new()
	l.text = texto
	l.position = Vector2(0, y)
	l.size = Vector2(1280, 40)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", contorno)
	pai.add_child(l)
	return l


func _montar_cortina() -> void:
	var camada := CanvasLayer.new()
	camada.layer = 10
	add_child(camada)
	cortina = ColorRect.new()
	cortina.color = Color(0, 0, 0, 1)
	cortina.size = Vector2(1280, 720)
	cortina.mouse_filter = Control.MOUSE_FILTER_IGNORE
	camada.add_child(cortina)


func _unhandled_input(evento: InputEvent) -> void:
	if not pronto or saindo or not evento.is_action_pressed("confirmar"):
		return
	continuar()


## Segue para a próxima fase ou, no fim da masmorra, volta à tela inicial com jogo novo.
func continuar() -> void:
	saindo = true
	var t := create_tween()
	t.tween_property(cortina, "color:a", 1.0, 0.6)
	await t.finished
	get_tree().remove_meta("fase_concluida")
	if tela.cena == TELA_INICIAL:
		# Jogo novo na próxima vez: limpa o progresso desta sessão
		var teste: bool = get_tree().get_meta("teste_fluxo", false)
		for chave in get_tree().get_meta_list():
			get_tree().remove_meta(chave)
		if teste:
			get_tree().set_meta("teste_fluxo", true)
		Progresso.reiniciar()
		# Demonstração concluída: o próximo jogo começa do zero
		Salvamento.apagar(Salvamento.AUTOMATICO)
		Sons.parar_musica(0.5)
	get_tree().change_scene_to_file(tela.cena)
