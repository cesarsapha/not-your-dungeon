class_name AvisoTexto
extends Label
## Texto curto com fundo de pedra e moldura de bronze, no visual dos menus: avisos de
## interação acima do Spike ("[Z] Abrir baú"), mensagens rápidas ("+25 moedas!") e as
## mensagens do combate. Funciona como um Label comum: basta trocar Label.new() por
## AvisoTexto.new(). O fundo acompanha o tamanho do texto sozinho.
##
## Um prefixo de tecla como "[Z] " vira um chip de tecla à esquerda do texto.

## Cor da moldura (o combate usa outras cores para destaques).
var cor_borda := Color(EstiloUI.BRONZE, 0.85)
## Espaço entre o texto e a moldura.
var margem := Vector2(16, 6)

var fundo: Panel
var chip: Panel
var lbl_tecla: Label
var _tecla := ""
var _texto_limpo := ""


func _init() -> void:
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_color_override("font_color", EstiloUI.TEXTO)
	add_theme_color_override("font_outline_color", Color.BLACK)
	add_theme_constant_override("outline_size", 4)


func _ready() -> void:
	fundo = Panel.new()
	fundo.show_behind_parent = true
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var e := EstiloUI.caixa(Color(EstiloUI.PEDRA, 0.9), cor_borda, 2, 5)
	e.shadow_color = Color(0, 0, 0, 0.45)
	e.shadow_size = 6
	fundo.add_theme_stylebox_override("panel", e)
	add_child(fundo)
	chip = Panel.new()
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ec := EstiloUI.caixa(Color(0.22, 0.2, 0.24), Color(EstiloUI.PERGAMINHO, 0.75), 1, 3)
	ec.border_width_bottom = 3
	chip.add_theme_stylebox_override("panel", ec)
	fundo.add_child(chip)
	lbl_tecla = EstiloUI.rotulo(chip, "", Vector2(0, -1), Vector2(26, 24), 14, EstiloUI.OURO, 2,
		HORIZONTAL_ALIGNMENT_CENTER)
	_ajustar()


func _process(_delta: float) -> void:
	if visible:
		_ajustar()


func _ajustar() -> void:
	if fundo == null:
		return
	# Prefixo de tecla ("[Z] Pegar picareta"): sai do texto e vira chip
	if text != _texto_limpo:
		_tecla = ""
		var fecha := text.find("] ")
		if text.begins_with("[") and fecha > 1 and fecha <= 6:
			_tecla = text.substr(1, fecha - 1)
			text = text.substr(fecha + 2)
		_texto_limpo = text
	fundo.visible = text != ""
	if text == "":
		return
	var fonte := get_theme_font("font")
	var tamanho_fonte := get_theme_font_size("font_size")
	var medida := fonte.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, tamanho_fonte)
	var largura_chip := 0.0
	chip.visible = _tecla != ""
	if chip.visible:
		lbl_tecla.text = _tecla
		largura_chip = maxf(26.0, _tecla.length() * 11.0 + 12.0)
		chip.size = Vector2(largura_chip, 24)
		lbl_tecla.size = chip.size
		largura_chip += 8.0
	# O texto continua centrado no Label; o chip fica à esquerda dele
	var centro := Vector2(size.x / 2.0, size.y / 2.0)
	fundo.position = Vector2(centro.x - medida.x / 2.0 - margem.x - largura_chip, centro.y - medida.y / 2.0 - margem.y)
	fundo.size = Vector2(medida.x + margem.x * 2.0 + largura_chip, medida.y + margem.y * 2.0)
	chip.position = Vector2(margem.x - 4.0, (fundo.size.y - 24.0) / 2.0)
