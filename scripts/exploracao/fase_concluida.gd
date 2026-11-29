extends Node2D
## Fim da Fase 1.1 ("A invasão começa"), conforme o GDD: depois de libertar o Gordot,
## Spike e Gordot seguem juntos para a próxima área (Fase 1.2, ainda em desenvolvimento).
## Mostra o resumo da fase; Z volta para a tela inicial.
##
## Teste automático: Godot --path . res://cenas/fase_concluida.tscn -- --autoteste

const CENARIO := "res://arte/cenarios/masmorra_1/sala_resgate.png"
const TELA_INICIAL := "res://cenas/tela_inicial.tscn"

var cortina: ColorRect
var pronto := false
var saindo := false


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color(0.04, 0.05, 0.07))
	_montar_fundo()
	_montar_personagens()
	_montar_textos()
	_montar_cortina()
	var t := create_tween()
	t.tween_property(cortina, "color:a", 0.0, 0.8)
	await t.finished
	pronto = true
	if "--autoteste" in OS.get_cmdline_user_args():
		print("FASE 1.1 CONCLUÍDA: tela exibida")
		get_tree().quit()


func _montar_fundo() -> void:
	var fundo := Sprite2D.new()
	fundo.texture = load(CENARIO)
	fundo.centered = false
	var escala := 720.0 / fundo.texture.get_height()
	fundo.scale = Vector2(escala, escala)
	fundo.position = Vector2((1280.0 - fundo.texture.get_width() * escala) / 2.0, 0)
	fundo.modulate = Color(0.3, 0.3, 0.36)            # sala escurecida
	add_child(fundo)


## Spike e Gordot lado a lado, na pose de vitória das folhas de combate.
func _montar_personagens() -> void:
	var dados := [
		["res://arte/personagens/monstros/spike_sprites", 150.0, Vector2(560, 300)],
		["res://arte/personagens/monstros/gordot_sprites", 160.0, Vector2(730, 300)],
	]
	for d in dados:
		var no := Node2D.new()
		no.position = d[2]
		var anim := FolhaSprites.criar(d[0], d[1])
		no.add_child(anim)
		add_child(no)
		FolhaSprites.posar(anim, "vitoria")


func _montar_textos() -> void:
	var camada := CanvasLayer.new()
	add_child(camada)
	_texto(camada, "FASE 1.1 CONCLUÍDA", 330, 54, Color(1.0, 0.84, 0.45), 12)
	_texto(camada, "Masmorra 1 — Abismo de Cristais  •  A invasão começa", 400, 24, Color(0.82, 0.78, 0.72), 6)
	var resumo := "Picareta encontrada no corredor\nInvasão descoberta na formação de cristais\nMercenários derrotados\nGordot resgatado e recrutado para o grupo"
	_texto(camada, resumo, 455, 21, Color(0.88, 0.88, 0.85), 6)
	_texto(camada, "Próxima: Fase 1.2 — Riquezas e armamentos (em desenvolvimento)", 590, 19, Color(0.6, 0.8, 0.95), 6)
	var dica := _texto(camada, "Pressione Z para voltar à tela inicial", 650, 19, Color(0.72, 0.7, 0.66), 6)
	var t := create_tween().set_loops()
	t.tween_property(dica, "modulate:a", 0.35, 0.8)
	t.tween_property(dica, "modulate:a", 1.0, 0.8)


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
	saindo = true
	var t := create_tween()
	t.tween_property(cortina, "color:a", 1.0, 0.6)
	await t.finished
	# Jogo novo na próxima vez: limpa o progresso desta sessão
	for chave in get_tree().get_meta_list():
		get_tree().remove_meta(chave)
	get_tree().change_scene_to_file(TELA_INICIAL)
