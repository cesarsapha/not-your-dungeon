extends Node
## Teste automático do fluxo da demonstração, da conclusão da Fase 1.1 até a volta ao menu:
##   Fase 1.1 concluída -> corredor estreito -> sala de tesouros -> kobolds -> corredor da
##   biblioteca -> biblioteca (combate com os magos) -> corredor das prisões -> cela de Thyr
##   -> câmara principal (combate final) -> encerramento -> tela de conclusão -> tela inicial.
## Interações, diálogos e combates acontecem sozinhos (bot do combate com habilidades e magias).
##
## Uso:  Godot_console --headless --path . res://testes/teste_fluxo.tscn -- --autoteste
## Saída: uma linha por cena e, no fim, "FLUXO COMPLETO" ou "FLUXO FALHOU: <motivo>".

const LIMITE_SEGUNDOS := 900.0

var condutor: Node


func _ready() -> void:
	condutor = Condutor.new()
	condutor.name = "CondutorTeste"
	get_tree().root.add_child.call_deferred(condutor)


class Condutor extends Node:
	var cenas_visitadas: Array[String] = []
	var ultima_cena: Node
	var rodando := true
	var tempo := 0.0

	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		Progresso.reiniciar()
		for chave in get_tree().get_meta_list():
			get_tree().remove_meta(chave)
		get_tree().set_meta("teste_fluxo", true)
		# Estado do fim da Fase 1.1: Gordot resgatado e recrutado
		get_tree().set_meta("gordot_recrutado", true)
		Progresso.recrutar("Gordot")
		get_tree().set_meta("fase_concluida", "1.1")
		get_tree().change_scene_to_file("res://cenas/fase_concluida.tscn")
		_avancar_dialogos()

	func _process(delta: float) -> void:
		tempo += delta / maxf(Engine.time_scale, 1.0)
		if tempo > LIMITE_SEGUNDOS:
			_falhar("tempo esgotado em %s" % _nome_cena())
		var cena := get_tree().current_scene
		if cena != null and cena != ultima_cena:
			ultima_cena = cena
			_nova_cena(cena)

	func _nome_cena() -> String:
		var c := get_tree().current_scene
		return c.scene_file_path.get_file().get_basename() if c else "?"

	func _nova_cena(cena: Node) -> void:
		var nome := _nome_cena()
		cenas_visitadas.append(nome)
		print("CENA: %s  (moedas %d, equipe %s, magias %s)" % [nome, Progresso.dinheiro, Progresso.equipe, Progresso.magias_aprendidas])
		await get_tree().create_timer(0.3).timeout
		if not is_instance_valid(cena) or cena != get_tree().current_scene:
			return
		if cena is SalaBase:
			await _esperar_livre(cena)
			if nome == "sala_tesouros":
				await cena.percorrer_automatico()
				_testar_menus(cena)
				return
			await cena.percorrer_automatico()
		elif nome == "fase_concluida":
			while not cena.pronto:
				await get_tree().process_frame
			if cena.id_tela == "masmorra_1":
				await cena.continuar()
				# Espera a tela inicial aparecer de fato (até 3 s de jogo real)
				var limite := Time.get_ticks_msec() + 3000
				while not "tela_inicial" in cenas_visitadas and Time.get_ticks_msec() < limite:
					await get_tree().process_frame
				_verificar_fim()
			else:
				cena.continuar()

	func _esperar_livre(sala: SalaBase) -> void:
		while is_instance_valid(sala) and sala.ocupado() and not sala.saindo:
			await get_tree().process_frame

	## Abre o menu da equipe e a loja, passa por todas as abas e equipa os itens achados.
	func _testar_menus(sala: SalaBase) -> void:
		var menu := MenuEquipe.new()
		sala.add_child(menu)
		for i in MenuEquipe.ABAS.size():
			menu._trocar_aba(1)
			menu._confirmar()
			menu._mover(1)
			menu._confirmar()
			menu._voltar()
			menu._voltar()
		menu.queue_free()
		var loja := Loja.new()
		sala.add_child(loja)
		loja.vendendo = true
		loja._desenhar()
		loja.queue_free()
		for par in [["Spike", "espada_enferrujada"], ["Gordot", "couraca_couro"], ["Gordot", "amuleto_cristal"]]:
			print("  equipar %s em %s: %s" % [par[1], par[0], Progresso.equipar(par[0], par[1])])
		print("  Spike ATQ com espada: %d" % Progresso.dados_personagem("Spike").ataque)

	func _avancar_dialogos() -> void:
		while rodando:
			await get_tree().create_timer(0.08).timeout
			var cena := get_tree().current_scene
			if cena == null:
				continue
			for d in cena.find_children("*", "CaixaDialogo", true, false):
				(d as CaixaDialogo).avancar()

	func _verificar_fim() -> void:
		var esperadas := ["corredor_estreito", "sala_tesouros", "sala_comerciantes", "corredor_biblioteca",
			"biblioteca", "combate", "corredor_prisoes", "cela_thyr", "sala_final", "tela_inicial"]
		for e in esperadas:
			if not e in cenas_visitadas:
				_falhar("não passou por %s" % e)
				return
		if Progresso.equipe.size() != 1 or Progresso.dinheiro != 0:
			_falhar("o progresso não foi reiniciado ao voltar para a tela inicial")
			return
		print("FLUXO COMPLETO: ", " -> ".join(cenas_visitadas))
		rodando = false
		get_tree().quit()

	func _falhar(motivo: String) -> void:
		print("FLUXO FALHOU: ", motivo)
		rodando = false
		get_tree().quit(1)
