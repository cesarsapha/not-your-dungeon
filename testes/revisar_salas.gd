extends Node2D
## Execute revisar_salas.tscn com F6. Não altera a cena inicial do jogo.
## 1 a 7: troca de sala; 8: biblioteca antes do combate; R: reinicia a sala.
## As transições automáticas ficam desabilitadas somente nesta revisão.
const SALAS := ["corredor_estreito", "sala_tesouros", "sala_comerciantes", "corredor_biblioteca", "biblioteca", "corredor_prisoes", "cela_thyr"]
var sala: Node2D
var legenda: Label
var indice := 0
var antes_batalha := false

func _ready() -> void:
	get_tree().set_meta("revisao_salas", true)
	var camada := CanvasLayer.new()
	camada.layer = 60
	add_child(camada)
	legenda = Label.new()
	legenda.position = Vector2(20, 685)
	legenda.add_theme_font_size_override("font_size", 17)
	legenda.add_theme_color_override("font_outline_color", Color.BLACK)
	legenda.add_theme_constant_override("outline_size", 5)
	legenda.mouse_filter = Control.MOUSE_FILTER_IGNORE
	camada.add_child(legenda)
	abrir_sala(0)

func abrir_sala(n: int, antes := false) -> void:
	if is_instance_valid(sala):
		remove_child(sala)
		sala.queue_free()
	indice = n
	antes_batalha = antes
	Progresso.reiniciar()
	Progresso.recrutar("Gordot")
	Progresso.ganhar_dinheiro(65)
	for marca in ["corredor_estreito_visto", "tesouros_visto", "comerciantes_visto", "corredor_biblioteca_visto", "corredor_prisoes_visto", "cela_visto"]:
		Progresso.marcar(marca)
	if not antes:
		Progresso.marcar("biblioteca_vencida")
	var cena := load("res://cenas/%s.tscn" % SALAS[n]) as PackedScene
	if cena == null:
		push_error("Cena não encontrada: " + SALAS[n])
		return
	sala = cena.instantiate() as Node2D
	add_child(sala)
	legenda.text = "%s | 1–7: salas | 8: magos | R: reiniciar" % SALAS[n]

func _input(evento: InputEvent) -> void:
	var key := evento as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	var tecla: int = key.keycode
	if tecla >= KEY_1 and tecla <= KEY_7:
		get_viewport().set_input_as_handled()
		abrir_sala.call_deferred(tecla - KEY_1)
	elif tecla == KEY_8:
		get_viewport().set_input_as_handled()
		abrir_sala.call_deferred(4, true)
	elif tecla == KEY_R:
		get_viewport().set_input_as_handled()
		abrir_sala.call_deferred(indice, antes_batalha)

func _exit_tree() -> void:
	if get_tree().has_meta("revisao_salas"):
		get_tree().remove_meta("revisao_salas")
