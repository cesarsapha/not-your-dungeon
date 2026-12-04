extends Node
## Teste do mouse nos menus: passa o mouse por cima dos botões e clica, como um jogador.
## Antes da correção, passar o mouse sobre um botão fechava o jogo (o menu apagava o botão
## no meio do próprio sinal mouse_entered).
##   menu de pausa, tela de espaços de save, menu da equipe, loja e tela inicial.
##
## Uso:  Godot_console --path . res://testes/teste_mouse.tscn -- --sem-save   (com janela)
## Saída: "MOUSE OK" ou o jogo fecha (o bug).


func _ready() -> void:
	var condutor := Condutor.new()
	get_tree().root.add_child.call_deferred(condutor)


class Condutor extends Node:
	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		Progresso.reiniciar()
		Progresso.recrutar("Gordot")
		Progresso.marcar("tesouros_visto")
		get_tree().change_scene_to_file("res://cenas/sala_tesouros.tscn")
		await get_tree().create_timer(0.8).timeout
		print("pausa")
		Pausa.abrir()
		await _varrer()
		print("saves")
		var tela := TelaSaves.criar("carregar")
		get_tree().root.add_child(tela)
		await _varrer()
		# Clique num espaço: abre a janela de ações (ou avisa que está vazio) sem fechar o jogo
		await _clicar(tela.pos_painel + Vector2(400, 96 + 50))
		await _varrer()
		tela._voltar()
		tela.fechar()
		Pausa.menu.fechar()
		await get_tree().create_timer(0.3).timeout
		print("equipe")
		var menu := MenuEquipe.new()
		get_tree().current_scene.add_child(menu)
		await _varrer()
		menu.queue_free()
		print("loja")
		var loja := Loja.new()
		get_tree().current_scene.add_child(loja)
		await _varrer()
		loja.queue_free()
		print("tela inicial")
		get_tree().change_scene_to_file("res://cenas/tela_inicial.tscn")
		await get_tree().create_timer(1.0).timeout
		await _varrer(false)
		print("MOUSE OK")
		get_tree().quit()

	func _clicar(pos: Vector2) -> void:
		for apertado in [true, false]:
			var b := InputEventMouseButton.new()
			b.button_index = MOUSE_BUTTON_LEFT
			b.pressed = apertado
			b.position = pos
			b.global_position = pos
			Input.parse_input_event(b)
			await get_tree().process_frame

	## Move o mouse por uma grade da tela inteira.
	func _varrer(_clicar_nada := false) -> void:
		for y in range(60, 720, 24):
			for x in range(60, 1280, 90):
				var m := InputEventMouseMotion.new()
				m.position = Vector2(x, y)
				m.global_position = m.position
				Input.parse_input_event(m)
				await get_tree().process_frame
