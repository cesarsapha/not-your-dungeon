extends Node
## Teste automático dos saves com espaços (scripts/comum/salvamento.gd e scripts/menu/tela_saves.gd),
## com arquivos próprios (user://save_teste_*.json), sem mexer nos saves do jogador:
##   1. monta um progresso (moedas, itens, HP ferido, magia de um só monstro, marca da Fase 1.1);
##   2. entra na sala de tesouros e confere o salvamento automático;
##   3. pela tela de espaços (modo salvar): salva no Espaço 2, muda o progresso e sobrescreve
##      o Espaço 2 com confirmação; salva também no Espaço 3;
##   4. zera tudo, carrega o Espaço 2 e confere se tudo voltou e se a sala certa abriu;
##   5. exclui o Espaço 3 pela tela (com confirmação) e confere o "mais recente";
##   6. confere que a tela inicial oferece "Continuar" e "Carregar jogo".
##
## Uso:  Godot_console --headless --path . res://testes/teste_save.tscn
## Saída: "SAVE OK" ou "SAVE FALHOU: <motivo>".


func _ready() -> void:
	var condutor := Condutor.new()
	get_tree().root.add_child.call_deferred(condutor)


class Condutor extends Node:
	func _ready() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS
		Salvamento.prefixo = "user://save_teste"
		Salvamento.ativo = true
		_limpar()
		Progresso.reiniciar()
		Progresso.recrutar("Gordot")
		Progresso.ganhar_dinheiro(73)
		Progresso.adicionar_item("pergaminho_cristal")
		Progresso.adicionar_item("espada_enferrujada")
		Progresso.equipar("Spike", "espada_enferrujada")
		Progresso.ler_pergaminho("Gordot", "pergaminho_cristal")
		Progresso.hp_atual["Spike"] = 40
		Progresso.marcar("tesouros_visto")
		get_tree().set_meta("picareta_coletada", true)
		get_tree().change_scene_to_file("res://cenas/sala_tesouros.tscn")
		await get_tree().create_timer(1.0).timeout
		if not Salvamento.existe(Salvamento.AUTOMATICO):
			return _falhar("não salvou sozinho ao entrar na sala")

		# Tela de espaços, modo salvar: Espaço 2 vazio salva direto
		var tela := TelaSaves.criar("salvar")
		get_tree().root.add_child(tela)
		await get_tree().process_frame
		tela.indice = tela.slots.find("2")
		tela._confirmar()
		if not Salvamento.existe("2"):
			return _falhar("a tela não salvou no Espaço 2")
		# Muda o progresso e sobrescreve o Espaço 2 (pede confirmação)
		Progresso.ganhar_dinheiro(10)
		tela._confirmar()                 # abre as ações do espaço ocupado
		if tela.estado != "acoes":
			return _falhar("espaço ocupado não abriu as ações")
		tela._executar("salvar")          # pergunta se substitui
		if tela.confirmando != "sobrescrever":
			return _falhar("não pediu confirmação para sobrescrever")
		tela._executar("sim")
		if int(Salvamento.ler("2").progresso.dinheiro) != 83:
			return _falhar("não sobrescreveu o Espaço 2")
		await get_tree().create_timer(1.1).timeout     # tempo diferente para o "mais recente"
		tela.indice = tela.slots.find("3")
		tela._confirmar()
		if not Salvamento.existe("3"):
			return _falhar("não salvou no Espaço 3")
		if Salvamento.mais_recente() != "3":
			return _falhar("mais recente deveria ser o Espaço 3, veio %s" % Salvamento.mais_recente())
		# Exclui o Espaço 3 pela tela, com confirmação
		tela._confirmar()
		tela._executar("excluir")
		if tela.confirmando != "excluir" or not Salvamento.existe("3"):
			return _falhar("excluir não pediu confirmação")
		tela._executar("sim")
		if Salvamento.existe("3"):
			return _falhar("o Espaço 3 não foi excluído")
		tela.fechar()

		# Bagunça tudo e carrega o Espaço 2
		Progresso.reiniciar()
		for chave in get_tree().get_meta_list():
			get_tree().remove_meta(chave)
		if not Salvamento.carregar("2"):
			return _falhar("carregar(\"2\") devolveu false")
		await get_tree().create_timer(1.0).timeout
		var cena := get_tree().current_scene
		if cena == null or not cena.scene_file_path.ends_with("sala_tesouros.tscn"):
			return _falhar("não voltou para a sala de tesouros")
		if Progresso.dinheiro != 83:
			return _falhar("moedas: %d" % Progresso.dinheiro)
		if Array(Progresso.equipe) != ["Spike", "Gordot"]:
			return _falhar("equipe: %s" % Progresso.equipe)
		if Progresso.equipado("Spike", "arma") != "espada_enferrujada":
			return _falhar("equipamento perdido")
		if Progresso.hp_de("Spike") != 40:
			return _falhar("HP do Spike: %d" % Progresso.hp_de("Spike"))
		if not "Estilhaço de Cristal" in Progresso.magias_conhecidas("Gordot") or "Estilhaço de Cristal" in Progresso.magias_conhecidas("Spike"):
			return _falhar("magia não ficou só com o Gordot")
		if not get_tree().get_meta("picareta_coletada", false) or not Progresso.tem("tesouros_visto"):
			return _falhar("marcas perdidas")

		get_tree().change_scene_to_file("res://cenas/tela_inicial.tscn")
		await get_tree().create_timer(0.6).timeout
		var inicial := get_tree().current_scene
		var ids: Array = inicial.get("ids_opcoes")
		if not "continuar" in ids or not "carregar" in ids:
			return _falhar("a tela inicial não oferece Continuar e Carregar jogo: %s" % ids)
		_limpar()
		print("SAVE OK")
		get_tree().quit()

	func _limpar() -> void:
		for slot in Salvamento.TODOS:
			Salvamento.apagar(slot)

	func _falhar(motivo: String) -> void:
		print("SAVE FALHOU: ", motivo)
		_limpar()
		get_tree().quit(1)
