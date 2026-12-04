class_name HudExploracao
extends CanvasLayer
## Interface da exploração nas Fases 1.2 a 1.5:
## objetivo (canto superior esquerdo), moedas (canto superior direito),
## atalho do menu da equipe e o título de cada fase ao entrar.

var lbl_objetivo: Label
var lbl_dinheiro: Label
var lbl_atalho: Label


func _ready() -> void:
	layer = 3
	lbl_objetivo = _label(Vector2(20, 16), Vector2(760, 30), 20)
	var icone := TextureRect.new()
	icone.position = Vector2(1132, 12)
	icone.size = Vector2(34, 34)
	icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if ResourceLoader.exists("res://arte/ui/icones/moeda.png"):
		icone.texture = load("res://arte/ui/icones/moeda.png")
	add_child(icone)
	lbl_dinheiro = _label(Vector2(1166, 16), Vector2(100, 30), 22)
	lbl_dinheiro.add_theme_color_override("font_color", Color(1.0, 0.86, 0.45))
	lbl_atalho = _label(Vector2(860, 686), Vector2(406, 24), 16)
	lbl_atalho.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl_atalho.text = "[C] Equipe e itens   [Esc] Pausa"
	lbl_atalho.modulate = Color(1, 1, 1, 0.75)
	Progresso.dinheiro_mudou.connect(_ao_mudar_dinheiro)
	_ao_mudar_dinheiro(Progresso.dinheiro)


func _label(pos: Vector2, tamanho: Vector2, fonte: int) -> Label:
	var l := Label.new()
	l.position = pos
	l.size = tamanho
	l.add_theme_font_size_override("font_size", fonte)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	add_child(l)
	return l


func objetivo(texto: String) -> void:
	lbl_objetivo.text = "Objetivo: " + texto if texto != "" else ""


func _ao_mudar_dinheiro(valor: int) -> void:
	var antes := lbl_dinheiro.text
	lbl_dinheiro.text = str(valor)
	if antes != "" and antes != str(valor):
		var t := create_tween()
		lbl_dinheiro.scale = Vector2(1.25, 1.25)
		t.tween_property(lbl_dinheiro, "scale", Vector2.ONE, 0.25)


## Faixa com o nome da fase, que aparece e some sozinha.
func titulo_fase(titulo: String, subtitulo: String) -> void:
	var faixa := ColorRect.new()
	faixa.color = Color(0.05, 0.04, 0.07, 0.8)
	faixa.position = Vector2(0, 250)
	faixa.size = Vector2(1280, 130)
	faixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(faixa)
	var t1 := _label(Vector2(0, 268), Vector2(1280, 50), 42)
	t1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t1.add_theme_color_override("font_color", Color(1.0, 0.84, 0.45))
	t1.text = titulo
	var t2 := _label(Vector2(0, 326), Vector2(1280, 34), 22)
	t2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t2.add_theme_color_override("font_color", Color(0.82, 0.78, 0.72))
	t2.text = subtitulo
	for n: CanvasItem in [faixa, t1, t2]:
		n.modulate.a = 0.0
		var t := create_tween()
		t.tween_property(n, "modulate:a", 1.0, 0.5)
		t.tween_interval(2.0)
		t.tween_property(n, "modulate:a", 0.0, 0.7)
		t.tween_callback(n.queue_free)
