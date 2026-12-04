extends Node
## Autoload "Pausa": a tecla Esc (ação "pausa") abre o menu de pausa (scripts/menu/menu_pausa.gd)
## em qualquer cena de jogo — salas de exploração e combate.
## Também abre o menu da equipe (C ou Tab, ação "menu") nas salas da Fase 1.1, que não usam a
## SalaBase: assim o menu de personagens funciona desde a sala do trono.
##
## Não abre na tela inicial nem nas telas de conclusão. Os menus que já usam Esc para voltar
## (menu da equipe, loja, submenus do combate) recebem a tecla antes e a consomem; o combate
## ainda pode recusar a pausa com pode_pausar() (ex.: escolhendo alvo, Esc é "voltar").

const CENAS_SEM_PAUSA := ["tela_inicial", "fase_concluida"]

var menu: MenuPausa


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("menu") and not evento.is_echo():
		# As salas novas (SalaBase) tratam a tecla sozinhas; aqui ficam as da Fase 1.1
		if not get_tree().current_scene is SalaBase and pode_abrir_equipe():
			get_viewport().set_input_as_handled()
			abrir_equipe()
		return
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


## Dá para abrir o menu da equipe agora? (sala de exploração, sem diálogo nem cena andando)
func pode_abrir_equipe() -> bool:
	return not get_tree().paused and pode_abrir_equipe_na_pausa()


## O mesmo, ignorando a pausa (o menu de pausa pergunta isso com o jogo pausado).
func pode_abrir_equipe_na_pausa() -> bool:
	var cena := get_tree().current_scene
	if cena == null or not Salvamento.sala_atual() in Salvamento.SALAS:
		return false
	if cena is SalaBase:
		return not cena.ocupado() and not cena.saindo
	var jogador: Variant = cena.get("jogador")
	return jogador is Jogador and not (jogador as Jogador).bloqueado


func abrir_equipe() -> void:
	var cena := get_tree().current_scene
	if cena is SalaBase:
		cena.abrir_menu_equipe()
		return
	# Salas da Fase 1.1: o jogo fica pausado enquanto o menu está aberto
	Sons.tocar("menu_abrir", 0.0, 0.0)
	var menu_equipe := MenuEquipe.new()
	menu_equipe.process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	get_tree().root.add_child(menu_equipe)
	await menu_equipe.fechou
	get_tree().paused = false


func abrir() -> void:
	menu = MenuPausa.new()
	get_tree().root.add_child(menu)
