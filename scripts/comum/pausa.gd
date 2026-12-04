extends Node
## Autoload "Pausa": a tecla Esc (ação "pausa") abre o menu de pausa (scripts/menu/menu_pausa.gd)
## em qualquer cena de jogo — salas de exploração e combate.
##
## Não abre na tela inicial nem nas telas de conclusão. Os menus que já usam Esc para voltar
## (menu da equipe, loja, submenus do combate) recebem a tecla antes e a consomem; o combate
## ainda pode recusar a pausa com pode_pausar() (ex.: escolhendo alvo, Esc é "voltar").

const CENAS_SEM_PAUSA := ["tela_inicial", "fase_concluida"]

var menu: MenuPausa


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _unhandled_input(evento: InputEvent) -> void:
	if not evento.is_action_pressed("pausa") or evento.is_echo():
		return
	if is_instance_valid(menu) or get_tree().paused or not pode_pausar():
		return
	get_viewport().set_input_as_handled()
	abrir()


func pode_pausar() -> bool:
	var cena := get_tree().current_scene
	if cena == null or cena.scene_file_path == "":
		return false
	var nome := cena.scene_file_path.get_file().get_basename()
	if nome in CENAS_SEM_PAUSA or cena.scene_file_path.begins_with("res://testes/"):
		return false
	if cena.has_method("pode_pausar") and not cena.pode_pausar():
		return false
	return true


func abrir() -> void:
	menu = MenuPausa.new()
	get_tree().root.add_child(menu)
