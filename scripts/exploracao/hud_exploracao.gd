class_name HudExploracao
extends CanvasLayer
## Interface da exploração em todas as salas (Fase 1.1 a 1.5), no visual dos menus
## (scripts/menu/estilo_ui.gd):
##   - canto superior esquerdo: quadro "OBJETIVO" com o objetivo atual (some se vazio);
##   - canto superior direito: moedas da equipe (desde a primeira sala);
##   - canto inferior direito: teclas de atalho em "chips" (somem durante diálogos e cenas);
##   - faixa com o título da fase ao entrar.
##
## Uso:  hud.objetivo("abrir os baús")                 # texto fixo
##       hud.fonte_objetivo = func() -> String: ...     # ou calculado (salas da Fase 1.1)

## Se válida, é consultada a cada quadro e substitui o texto do objetivo.
var fonte_objetivo := Callable()

var quadro_objetivo: Panel
var lbl_objetivo: Label
var lbl_dinheiro: Label
var chip_moedas: Panel
var atalhos: Control
var _texto_objetivo := ""


func _ready() -> void:
	layer = 3
	_montar_objetivo()
	_montar_moedas()
	_montar_atalhos()
	Progresso.dinheiro_mudou.connect(_ao_mudar_dinheiro)
	_ao_mudar_dinheiro(Progresso.dinheiro)


func _montar_objetivo() -> void:
	quadro_objetivo = Panel.new()
	quadro_objetivo.position = Vector2(16, 14)
	quadro_objetivo.size = Vector2(420, 62)
	quadro_objetivo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var e := EstiloUI.caixa(Color(EstiloUI.PEDRA, 0.82), Color(EstiloUI.BRONZE, 0.8), 2, 4)
	e.border_width_left = 4
	e.border_color = Color(EstiloUI.BRONZE, 0.8)
	quadro_objetivo.add_theme_stylebox_override("panel", e)
	add_child(quadro_objetivo)
	quadro_objetivo.add_child(EstiloUI.losango(Vector2(20, 17), 8, EstiloUI.CRISTAL))
	EstiloUI.rotulo(quadro_objetivo, "OBJETIVO", Vector2(32, 5), Vector2(200, 22), 13, EstiloUI.OURO, 3)
	lbl_objetivo = EstiloUI.rotulo(quadro_objetivo, "", Vector2(14, 28), Vector2(400, 28), 17, EstiloUI.TEXTO, 4)
	quadro_objetivo.visible = false


func _montar_moedas() -> void:
	chip_moedas = Panel.new()
	chip_moedas.position = Vector2(1128, 14)
	chip_moedas.size = Vector2(136, 44)
	chip_moedas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip_moedas.add_theme_stylebox_override("panel",
		EstiloUI.caixa(Color(EstiloUI.PEDRA, 0.82), Color(EstiloUI.OURO, 0.55), 2, 4))
	add_child(chip_moedas)
	if ResourceLoader.exists("res://arte/ui/icones/moeda.png"):
		EstiloUI.icone(chip_moedas, load("res://arte/ui/icones/moeda.png"), Vector2(8, 5), 34)
	lbl_dinheiro = EstiloUI.rotulo(chip_moedas, "", Vector2(46, 0), Vector2(80, 44), 22, EstiloUI.OURO, 5,
		HORIZONTAL_ALIGNMENT_RIGHT)
	lbl_dinheiro.pivot_offset = Vector2(60, 22)


func _montar_atalhos() -> void:
	atalhos = Control.new()
	atalhos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	atalhos.position = Vector2(0, 0)
	add_child(atalhos)
	var fundo := Panel.new()
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fundo.add_theme_stylebox_override("panel", EstiloUI.caixa(Color(EstiloUI.PEDRA, 0.62), Color(0, 0, 0, 0), 0, 4))
	atalhos.add_child(fundo)
	var x := 12.0
	x = EstiloUI.dica_tecla(atalhos, x, 6, "Z", "Interagir")
	x = EstiloUI.dica_tecla(atalhos, x, 6, "C", "Equipe")
	x = EstiloUI.dica_tecla(atalhos, x, 6, "Esc", "Pausa")
	fundo.size = Vector2(x - 4, 38)
	atalhos.position = Vector2(1280 - fundo.size.x - 14, 668)


func _process(_delta: float) -> void:
	if fonte_objetivo.is_valid():
		objetivo(str(fonte_objetivo.call()))
	# As teclas só aparecem quando o jogador está livre (sem diálogo, menu ou cena)
	var livre := Pausa.pode_abrir_equipe()
	atalhos.modulate.a = move_toward(atalhos.modulate.a, 1.0 if livre else 0.0, _delta * 5.0)


func objetivo(texto: String) -> void:
	if texto == _texto_objetivo:
		return
	var antes := _texto_objetivo
	_texto_objetivo = texto
	quadro_objetivo.visible = texto != ""
	if texto == "":
		return
	var cheio := texto[0].to_upper() + texto.substr(1)
	lbl_objetivo.text = cheio
	var largura := clampf(cheio.length() * 9.0 + 40.0, 260.0, 760.0)
	quadro_objetivo.size.x = largura
	lbl_objetivo.size.x = largura - 24
	# Objetivo novo: o quadro pisca em dourado
	if antes != "":
		Sons.tocar("objetivo", -2.0, 0.0)
		quadro_objetivo.modulate = Color(1.6, 1.4, 0.9)
		create_tween().tween_property(quadro_objetivo, "modulate", Color.WHITE, 0.6)


func _ao_mudar_dinheiro(valor: int) -> void:
	var antes := lbl_dinheiro.text
	lbl_dinheiro.text = str(valor)
	if antes != "" and antes != str(valor):
		var t := create_tween()
		lbl_dinheiro.scale = Vector2(1.25, 1.25)
		t.tween_property(lbl_dinheiro, "scale", Vector2.ONE, 0.25)


## Faixa com o nome da fase, que aparece e some sozinha.
func titulo_fase(titulo: String, subtitulo: String) -> void:
	Sons.tocar("titulo_fase", -3.0, 0.0)
	EstiloUI.faixa_passageira(self, titulo, subtitulo, 250.0, 2.0)
