extends Node
## Teste automático do menu de pausa (Esc): abre numa sala, cancela a confirmação, depois
## confirma "Voltar à tela inicial" e confere se o jogo despausou e o progresso foi zerado.
##
## Uso:  Godot_console --headless --path . res://testes/teste_pausa.tscn
## Saída: "PAUSA OK" ou "PAUSA FALHOU: <motivo>".


func _ready() -> void:
	var condutor := Condutor.new()
	get_tree().root.add_child.call_deferred(condutor)


class Condutor extends Node:
	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		Progresso.reiniciar()
		Progresso.recrutar("Gordot")
		Progresso.ganhar_dinheiro(50)
		Progresso.marcar("tesouros_visto")
		# Não grava o salvamento automático do jogador ao abrir a sala
		Salvamento.ativo = false
		get_tree().change_scene_to_file("res://cenas/sala_tesouros.tscn")
		await get_tree().create_timer(1.0).timeout

		if not Pausa.pode_pausar():
			return _falhar("a sala de tesouros deveria aceitar pausa")
		Pausa.abrir()
		await get_tree().process_frame
		var menu: MenuPausa = Pausa.menu
		if not get_tree().paused:
			return _falhar("o jogo não pausou")
		# Pede para voltar à tela inicial e desiste ("Não")
		menu._escolher(menu.opcoes.size() - 2)
		if menu.confirmando != "tela_inicial" or menu.indice != 0:
			return _falhar("a confirmação deveria começar no 'Não'")
		menu._escolher(0)
		if menu.confirmando != "":
			return _falhar("o 'Não' deveria voltar à lista principal")
		# Agora confirma
		menu._escolher(menu.opcoes.size() - 2)
		menu._escolher(1)
		await get_tree().create_timer(1.2).timeout
		var cena := get_tree().current_scene
		if cena == null or not cena.scene_file_path.ends_with("tela_inicial.tscn"):
			return _falhar("não voltou para a tela inicial")
		if get_tree().paused:
			return _falhar("o jogo continuou pausado")
		if Progresso.dinheiro != 0 or Progresso.equipe.size() != 1:
			return _falhar("o progresso não foi zerado")
		if Pausa.pode_pausar():
			return _falhar("a tela inicial não deveria aceitar pausa")
		print("PAUSA OK")
		get_tree().quit()

	func _falhar(motivo: String) -> void:
		print("PAUSA FALHOU: ", motivo)
		get_tree().quit(1)
