extends Node
## Tira capturas de tela de cada sala/tela nova, para conferir a arte provisória e as posições.
## Precisa de janela (não use --headless).
##
## Uso:  Godot --path . res://testes/capturas.tscn -- --saida=C:/pasta/das/capturas
## Cada captura vira <saida>/<nome>.png

var saida := "user://capturas"

## [nome do arquivo, cena, preparação]
var roteiro := [
	["01_corredor_estreito", "res://cenas/corredor_estreito.tscn", ["corredor_estreito_visto"]],
	["02_sala_tesouros", "res://cenas/sala_tesouros.tscn", ["tesouros_visto"]],
	["03_sala_comerciantes", "res://cenas/sala_comerciantes.tscn", ["comerciantes_visto"]],
	["04_corredor_biblioteca", "res://cenas/corredor_biblioteca.tscn", ["corredor_biblioteca_visto"]],
	["05_biblioteca_antes", "res://cenas/biblioteca.tscn", []],
	["06_biblioteca_depois", "res://cenas/biblioteca.tscn", ["biblioteca_vencida"]],
	["07_corredor_prisoes", "res://cenas/corredor_prisoes.tscn", ["corredor_prisoes_visto"]],
	["08_cela_thyr", "res://cenas/cela_thyr.tscn", ["cela_visto"]],
	["09_sala_final", "res://cenas/sala_final.tscn", ["thyr"]],
	["10_combate_biblioteca", "res://cenas/combate.tscn", ["encontro:biblioteca"]],
	["11_combate_final", "res://cenas/combate.tscn", ["encontro:final", "thyr"]],
	["12_menu_equipe", "res://cenas/sala_tesouros.tscn", ["tesouros_visto", "thyr", "menu"]],
	["13_loja", "res://cenas/sala_comerciantes.tscn", ["comerciantes_visto", "loja"]],
	["14_conclusao", "res://cenas/fase_concluida.tscn", ["thyr", "conclusao"]],
	["15_encerramento", "res://cenas/sala_final.tscn", ["thyr", "camara_vencida"]],
	["16_menu_equipamentos", "res://cenas/sala_tesouros.tscn", ["tesouros_visto", "thyr", "menu", "aba:1", "escolher"]],
	["17_menu_magias", "res://cenas/sala_tesouros.tscn", ["tesouros_visto", "thyr", "menu", "aba:2", "escolher"]],
	["18_menu_bolsa", "res://cenas/sala_tesouros.tscn", ["tesouros_visto", "thyr", "menu", "aba:3"]],
	["19_pausa", "res://cenas/sala_tesouros.tscn", ["tesouros_visto", "thyr", "pausa"]],
	["20_pausa_confirmar", "res://cenas/sala_tesouros.tscn", ["tesouros_visto", "thyr", "pausa", "confirmar_saida"]],
	["21_pausa_combate", "res://cenas/combate.tscn", ["encontro:final", "thyr", "pausa"]],
]


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--saida="):
			saida = arg.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(saida)
	if has_meta("condutor"):
		_rodar.call_deferred()
		return
	# Uma cópia deste nó fica na raiz da árvore para sobreviver às trocas de cena
	var condutor := Node.new()
	condutor.set_script(get_script())
	condutor.set_meta("condutor", true)
	get_tree().root.add_child.call_deferred(condutor)


func _rodar() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for passo in roteiro:
		Progresso.reiniciar()
		for chave in get_tree().get_meta_list():
			get_tree().remove_meta(chave)
		Progresso.recrutar("Gordot")
		var extras: Array = passo[2]
		for e: String in extras:
			if e == "thyr":
				Progresso.recrutar("Thyr")
				Progresso.aprender_magia("Estilhaço de Cristal")
				Progresso.aprender_magia("Luz Restauradora")
				Progresso.adicionar_item("espada_enferrujada")
				Progresso.equipar("Spike", "espada_enferrujada")
				Progresso.ganhar_dinheiro(85)
				for item in ["machado_guerra", "couraca_couro", "anel_veloz", "pocao", "eter", "eter"]:
					Progresso.adicionar_item(item)
			elif e.begins_with("encontro:"):
				get_tree().set_meta("encontro", e.get_slice(":", 1))
			elif e == "conclusao":
				get_tree().set_meta("fase_concluida", "masmorra_1")
			elif not e in ["menu", "loja", "escolher", "pausa", "confirmar_saida"] and not e.begins_with("aba:"):
				Progresso.marcar(e)
		get_tree().change_scene_to_file(passo[1])
		await get_tree().create_timer(1.6 if passo[0] != "15_encerramento" else 5.0).timeout
		var cena := get_tree().current_scene
		if "menu" in extras and cena is SalaBase:
			var menu := MenuEquipe.new()
			cena.add_child(menu)
			for e: String in extras:
				if e.begins_with("aba:"):
					menu._trocar_aba(int(e.get_slice(":", 1)))
			if "escolher" in extras:
				menu._confirmar()
				if menu.aba == 1:
					menu._confirmar()
					menu._mover(1)
			await get_tree().create_timer(0.3).timeout
		var pausa: MenuPausa = null
		if "pausa" in extras:
			Pausa.abrir()
			pausa = Pausa.menu
			if "confirmar_saida" in extras:
				pausa._escolher(pausa.opcoes.size() - 2)
			await get_tree().create_timer(0.4).timeout
		if "loja" in extras and cena is SalaBase:
			Progresso.ganhar_dinheiro(120)
			cena.add_child(Loja.new())
			await get_tree().create_timer(0.3).timeout
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.save_png(saida.path_join(passo[0] + ".png"))
		print("captura: ", passo[0])
		if pausa:
			pausa.fechar()
	get_tree().quit()
