extends Node
## Teste da câmara dos cristais (Fase 1.1): picareta como item da bolsa, emboscada na 3ª
## picaretada, mineração liberada depois dela e Easter Egg (Cristal Dourado) na 8ª.
## Também confere que, voltando à sala (ex.: por um save), a emboscada não se repete.
##
## Uso:  Godot_console --headless --path . res://testes/teste_mineracao.tscn -- --sem-save
## Saída: "MINERACAO OK" ou "MINERACAO FALHOU: <motivo>".

var condutor: Node


func _ready() -> void:
	condutor = Condutor.new()
	get_tree().root.add_child.call_deferred(condutor)


class Condutor extends Node:
	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		Progresso.reiniciar()
		for chave in get_tree().get_meta_list():
			get_tree().remove_meta(chave)
		# Só o item na bolsa (sem a marca antiga da Fase 1.1): a câmara deve aceitar
		Progresso.adicionar_item("picareta")
		get_tree().change_scene_to_file("res://cenas/camara_cristais.tscn")
		await get_tree().create_timer(0.6).timeout
		var sala: Node = get_tree().current_scene
		if not sala._tem_picareta():
			return _falhar("a picareta da bolsa não foi reconhecida")
		print("objetivo: ", sala._objetivo())
		for i in 8:
			sala.jogador.position = sala.ponto_mineracao
			await sala._minerar()
			if i == 2 and not sala.emboscada_ativada:
				return _falhar("a emboscada não aconteceu na 3ª picaretada")
		if Progresso.quantidade_de("cristal_dourado") != 1:
			return _falhar("o Cristal Dourado não foi para a bolsa")
		if sala._pode_minerar():
			return _falhar("ainda dá para minerar depois do Easter Egg")
		print("objetivo depois: ", sala._objetivo())
		# Volta à sala: a passagem continua liberada e a emboscada não se repete
		get_tree().change_scene_to_file("res://cenas/camara_cristais.tscn")
		await get_tree().create_timer(0.6).timeout
		sala = get_tree().current_scene
		if not sala.emboscada_ativada:
			return _falhar("a emboscada voltaria a acontecer ao reentrar na sala")
		print("MINERACAO OK")
		get_tree().quit()

	func _falhar(motivo: String) -> void:
		print("MINERACAO FALHOU: ", motivo)
		get_tree().quit(1)
