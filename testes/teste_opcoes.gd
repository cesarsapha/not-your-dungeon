extends Node
## Teste automático das opções (scripts/comum/configuracoes.gd e scripts/menu/tela_opcoes.gd),
## sem gravar o arquivo do jogador nem mexer na janela (modo de teste do autoload):
##   1. pela tela de opções: abaixa a música, zera os efeitos (mudo) e liga a tela cheia;
##   2. confere o volume dos buses "Musica" e "SFX" e o mudo;
##   3. confere que a pausa e a tela inicial oferecem "Opções";
##   4. confere os arquivos novos de música e de som (trilha, vozes, ambientes).
##
## Uso:  Godot_console --headless --path . res://testes/teste_opcoes.tscn -- --autoteste
## Saída: "OPCOES OK" ou "OPCOES FALHOU: <motivo>".


func _ready() -> void:
	get_tree().root.add_child.call_deferred(Condutor.new())


class Condutor extends Node:
	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		Salvamento.ativo = false
		var antes := [Configuracoes.tela_cheia, Configuracoes.volume_musica, Configuracoes.volume_efeitos]
		Configuracoes.definir_volume_musica(8)
		Configuracoes.definir_volume_efeitos(8)
		Configuracoes.definir_tela_cheia(false)

		var tela := TelaOpcoes.new()
		get_tree().root.add_child(tela)
		await get_tree().process_frame
		tela.indice = 1                      # Música
		tela._mudar(-1)
		tela._mudar(-1)
		tela._mover(1)                       # Efeitos
		for i in 12:
			tela._mudar(-1)
		tela.indice = 0                      # Tela cheia
		tela._confirmar()
		await get_tree().process_frame
		if Configuracoes.volume_musica != 6:
			return _falhar("volume da música: %d" % Configuracoes.volume_musica)
		if Configuracoes.volume_efeitos != 0:
			return _falhar("efeitos não chegaram a 0: %d" % Configuracoes.volume_efeitos)
		if not Configuracoes.tela_cheia:
			return _falhar("Z não ligou a tela cheia")
		var bus_m := AudioServer.get_bus_index(&"Musica")
		var bus_s := AudioServer.get_bus_index(&"SFX")
		if not AudioServer.is_bus_mute(bus_s):
			return _falhar("efeitos em 0 deveriam ficar mudos")
		var db := AudioServer.get_bus_volume_db(bus_m)
		if AudioServer.is_bus_mute(bus_m) or db > -1.0 or db < -12.0:
			return _falhar("volume da música fora do esperado: %.1f dB" % db)
		tela.fechar()
		await get_tree().process_frame

		# A pausa oferece "Opções"
		get_tree().change_scene_to_file("res://cenas/sala_tesouros.tscn")
		await get_tree().create_timer(0.8).timeout
		Pausa.abrir()
		await get_tree().process_frame
		var ids: Array = Pausa.menu.opcoes.map(func(o: Array) -> String: return o[0])
		if not "opcoes" in ids:
			return _falhar("a pausa não tem Opções: %s" % ids)
		Pausa.menu.fechar()
		get_tree().change_scene_to_file("res://cenas/tela_inicial.tscn")
		await get_tree().create_timer(0.6).timeout
		if not "opcoes" in get_tree().current_scene.get("ids_opcoes"):
			return _falhar("a tela inicial não tem Opções")

		for m in ["kobolds", "conclusao", "tensao", "descanso", "masmorra", "chefe"]:
			if not ResourceLoader.exists("res://audio/musica/%s.wav" % m):
				return _falhar("música ausente: " + m)
		for s in ["voz", "objetivo", "titulo_fase", "transicao_sala", "equipar", "furia", "selo_quebra",
				"chave", "cela_abrir", "excluir", "menu_abrir", "menu_fechar", "saida_bloqueada",
				"kobold_1", "ambiente_caverna", "ambiente_tochas"]:
			if not ResourceLoader.exists("res://audio/sfx/%s.wav" % s):
				return _falhar("som ausente: " + s)
		_restaurar(antes)
		print("OPCOES OK")
		get_tree().quit()

	func _restaurar(antes: Array) -> void:
		Configuracoes.tela_cheia = antes[0]
		Configuracoes.volume_musica = antes[1]
		Configuracoes.volume_efeitos = antes[2]
		Configuracoes.aplicar()

	func _falhar(motivo: String) -> void:
		print("OPCOES FALHOU: ", motivo)
		get_tree().quit(1)
