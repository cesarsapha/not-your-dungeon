class_name MenuEquipe
extends CanvasLayer
## Menu da equipe na exploração (tecla C ou Tab): atributos, equipamentos, magias e bolsa.
## Tudo fica gravado no Progresso, então vale para os próximos combates.
##
## Controles: setas/WASD navegam (esquerda/direita trocam a aba), Z confirma, X volta ou fecha.

signal fechou

const ABAS := ["Equipe", "Equipamentos", "Magias", "Bolsa"]

enum Nivel { PERSONAGEM, ESPACO, ESCOLHA }

var aba := 0
var nivel := Nivel.PERSONAGEM
var i_personagem := 0
var i_espaco := 0
var i_escolha := 0
## Opções da lista de escolha (ids de itens, "" = remover; ou nomes de magias).
var escolhas: Array[String] = []

var lbl_abas: Label
var lbl_lista: Label
var lbl_detalhe: Label
var lbl_rodape: Label
var icone: TextureRect


func _ready() -> void:
	layer = 20
	var fundo := ColorRect.new()
	fundo.color = Color(0, 0, 0, 0.55)
	fundo.size = Vector2(1280, 720)
	add_child(fundo)
	var painel := Panel.new()
	painel.position = Vector2(90, 60)
	painel.size = Vector2(1100, 600)
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.07, 0.06, 0.09, 0.97)
	estilo.border_color = Color(0.5, 0.45, 0.55)
	estilo.set_border_width_all(3)
	painel.add_theme_stylebox_override("panel", estilo)
	add_child(painel)
	lbl_abas = _label(painel, Vector2(24, 16), Vector2(1050, 34), 22)
	lbl_lista = _label(painel, Vector2(24, 70), Vector2(470, 440), 20)
	lbl_detalhe = _label(painel, Vector2(520, 70), Vector2(555, 440), 19)
	lbl_detalhe.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	icone = TextureRect.new()
	icone.position = Vector2(1000, 66)
	icone.size = Vector2(72, 72)
	icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	painel.add_child(icone)
	lbl_rodape = _label(painel, Vector2(24, 530), Vector2(1050, 60), 16)
	lbl_rodape.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_rodape.modulate = Color(0.8, 0.8, 0.8)
	_desenhar()


func _label(pai: Node, pos: Vector2, tamanho: Vector2, fonte: int) -> Label:
	var l := Label.new()
	l.position = pos
	l.size = tamanho
	l.add_theme_font_size_override("font_size", fonte)
	pai.add_child(l)
	return l


func _personagem() -> String:
	return Progresso.equipe[i_personagem]


# ---------------------------------------------------------------- Desenho

func _desenhar() -> void:
	var abas := ""
	for i in ABAS.size():
		abas += ("[%s]" % ABAS[i].to_upper() if i == aba else " %s " % ABAS[i]) + "    "
	lbl_abas.text = abas + "         Moedas: %d" % Progresso.dinheiro
	icone.texture = null
	match aba:
		0:
			_lista_personagens()
			_detalhe_atributos(_personagem())
			lbl_rodape.text = "Esquerda/direita: trocar aba   Cima/baixo: escolher monstro   X: fechar"
		1:
			_desenhar_equipamentos()
		2:
			_desenhar_magias()
		3:
			_desenhar_bolsa()


func _lista_personagens(marcar := true) -> void:
	var t := ""
	for i in Progresso.equipe.size():
		t += ("> " if marcar and i == i_personagem else "   ") + Progresso.equipe[i] + "\n"
	lbl_lista.text = t


func _detalhe_atributos(nome: String) -> void:
	var d := Progresso.dados_personagem(nome)
	var hp := roundi(d.hp_max * (1.0 + d.bonus_vida))
	var t := "%s\n\n" % nome.to_upper()
	t += "HP %d   SP %d   MP %d/%d\n" % [hp, d.sp_max, Progresso.mp_de(nome), d.mp_max]
	t += "Ataque %d   Defesa %d   Velocidade %d\n" % [d.ataque, d.defesa, d.velocidade]
	t += "Poder mágico %d   Resistência mágica %d\n\n" % [d.poder_magico, d.resistencia_magica]
	for h in d.habilidades:
		t += "Especial: %s (%d SP)\n" % [h.nome, h.custo_sp]
	var magias: Array[String] = []
	for m in d.magias:
		magias.append(m.nome)
	t += "Magias: %s\n\n" % (", ".join(magias) if not magias.is_empty() else "nenhuma")
	for espaco in CatalogoItens.ESPACOS:
		var id := Progresso.equipado(nome, espaco)
		t += "%s: %s\n" % [CatalogoItens.NOMES_ESPACOS[espaco], CatalogoItens.nome(id) if id != "" else "-"]
	lbl_detalhe.text = t


func _desenhar_equipamentos() -> void:
	var nome := _personagem()
	match nivel:
		Nivel.PERSONAGEM:
			_lista_personagens()
			_detalhe_atributos(nome)
			lbl_rodape.text = "Z: trocar os equipamentos de %s   X: fechar" % nome
		Nivel.ESPACO:
			var t := "%s\n\n" % nome.to_upper()
			for i in CatalogoItens.ESPACOS.size():
				var espaco: String = CatalogoItens.ESPACOS[i]
				var id := Progresso.equipado(nome, espaco)
				t += ("> " if i == i_espaco else "   ") + "%s: %s\n" % [CatalogoItens.NOMES_ESPACOS[espaco], CatalogoItens.nome(id) if id != "" else "-"]
			lbl_lista.text = t
			_detalhe_atributos(nome)
			lbl_rodape.text = "Z: escolher equipamento para este espaço   X: voltar"
		Nivel.ESCOLHA:
			var t := "Bolsa:\n\n"
			for i in escolhas.size():
				var id := escolhas[i]
				var texto := "(Remover)" if id == "" else "%s x%d" % [CatalogoItens.nome(id), Progresso.quantidade_de(id)]
				t += ("> " if i == i_escolha else "   ") + texto + "\n"
			lbl_lista.text = t
			var id_atual := escolhas[i_escolha]
			if id_atual == "":
				lbl_detalhe.text = "Guardar o equipamento atual na bolsa."
			else:
				lbl_detalhe.text = "%s\n%s\n\n%s" % [CatalogoItens.nome(id_atual), CatalogoItens.texto_bonus(id_atual), CatalogoItens.dados(id_atual).descricao]
				icone.texture = CatalogoItens.icone(id_atual)
			lbl_rodape.text = "Z: equipar   X: voltar"


func _desenhar_magias() -> void:
	var nome := _personagem()
	if nivel == Nivel.PERSONAGEM:
		_lista_personagens()
		var t := "Magias equipadas (%d/%d):\n\n" % [Progresso.magias_equipadas.get(nome, []).size(), Progresso.MAX_MAGIAS]
		for m: String in Progresso.magias_conhecidas(nome):
			t += ("[x] " if Progresso.magia_equipada(nome, m) else "[  ] ") + m + "\n"
		if Progresso.magias_conhecidas(nome).is_empty():
			t += "Nenhuma magia conhecida.\nPergaminhos ensinam magias novas."
		lbl_detalhe.text = t
		lbl_rodape.text = "Z: escolher as magias de %s (no máximo %d)   X: fechar" % [nome, Progresso.MAX_MAGIAS]
		return
	var t := "%s\n\n" % nome.to_upper()
	for i in escolhas.size():
		var m := escolhas[i]
		t += ("> " if i == i_escolha else "   ") + ("[x] " if Progresso.magia_equipada(nome, m) else "[  ] ") + m + "\n"
	lbl_lista.text = t
	var magia := BancoDados.magia(escolhas[i_escolha])
	if magia:
		lbl_detalhe.text = "%s  (%d MP)\n\n%s" % [magia.nome, magia.custo_mp, magia.descricao]
	lbl_rodape.text = "Z: equipar/desequipar   X: voltar"


func _desenhar_bolsa() -> void:
	var ids := _ids_bolsa()
	var t := ""
	for i in ids.size():
		t += ("> " if i == i_escolha else "   ") + "%s x%d\n" % [CatalogoItens.nome(ids[i]), Progresso.quantidade_de(ids[i])]
	lbl_lista.text = t if t != "" else "A bolsa está vazia."
	if not ids.is_empty():
		var id := ids[clampi(i_escolha, 0, ids.size() - 1)]
		var d := CatalogoItens.dados(id)
		lbl_detalhe.text = "%s\n%s\n\n%s" % [d.nome, CatalogoItens.texto_bonus(id), d.descricao]
		icone.texture = CatalogoItens.icone(id)
	else:
		lbl_detalhe.text = ""
	lbl_rodape.text = "Poções e éteres são usados durante o combate (ação Item). Equipamentos: aba Equipamentos."


func _ids_bolsa() -> Array[String]:
	var ids: Array[String] = []
	for tipo in ["consumivel", "arma", "armadura", "acessorio"]:
		ids.append_array(Progresso.itens_do_tipo(tipo))
	return ids


# ---------------------------------------------------------------- Controle

func _unhandled_input(evento: InputEvent) -> void:
	if not evento is InputEventKey or not evento.pressed or evento.echo:
		return
	get_viewport().set_input_as_handled()
	if evento.is_action_pressed("voltar") or (evento.is_action_pressed("menu") and nivel == Nivel.PERSONAGEM):
		_voltar()
	elif evento.is_action_pressed("confirmar"):
		_confirmar()
	elif _tecla(evento, "ui_up", KEY_W):
		_mover(-1)
	elif _tecla(evento, "ui_down", KEY_S):
		_mover(1)
	elif nivel == Nivel.PERSONAGEM and _tecla(evento, "ui_left", KEY_A):
		_trocar_aba(-1)
	elif nivel == Nivel.PERSONAGEM and _tecla(evento, "ui_right", KEY_D):
		_trocar_aba(1)


func _tecla(evento: InputEvent, acao: String, tecla: Key) -> bool:
	return evento.is_action_pressed(acao) or (evento is InputEventKey and evento.physical_keycode == tecla)


func _trocar_aba(passo: int) -> void:
	aba = posmod(aba + passo, ABAS.size())
	i_escolha = 0
	Sons.tocar("menu_mover", 0.0, 0.0)
	_desenhar()


func _mover(passo: int) -> void:
	Sons.tocar("menu_mover", 0.0, 0.0)
	if aba == 3:
		var n := _ids_bolsa().size()
		if n > 0:
			i_escolha = posmod(i_escolha + passo, n)
	else:
		match nivel:
			Nivel.PERSONAGEM:
				i_personagem = posmod(i_personagem + passo, Progresso.equipe.size())
			Nivel.ESPACO:
				i_espaco = posmod(i_espaco + passo, CatalogoItens.ESPACOS.size())
			Nivel.ESCOLHA:
				i_escolha = posmod(i_escolha + passo, escolhas.size())
	_desenhar()


func _confirmar() -> void:
	var nome := _personagem()
	if aba == 1:
		match nivel:
			Nivel.PERSONAGEM:
				nivel = Nivel.ESPACO
				i_espaco = 0
			Nivel.ESPACO:
				var espaco: String = CatalogoItens.ESPACOS[i_espaco]
				escolhas.assign([""])
				escolhas.append_array(Progresso.itens_do_tipo(espaco))
				nivel = Nivel.ESCOLHA
				i_escolha = 0
			Nivel.ESCOLHA:
				var id := escolhas[i_escolha]
				if id == "":
					Progresso.desequipar(nome, CatalogoItens.ESPACOS[i_espaco])
				else:
					Progresso.equipar(nome, id)
				nivel = Nivel.ESPACO
		Sons.tocar("menu_confirmar", 0.0, 0.0)
	elif aba == 2:
		if nivel == Nivel.PERSONAGEM:
			escolhas = Progresso.magias_conhecidas(nome)
			if escolhas.is_empty():
				Sons.tocar("menu_erro", 0.0, 0.0)
				return
			nivel = Nivel.ESCOLHA
			i_escolha = 0
			Sons.tocar("menu_confirmar", 0.0, 0.0)
		elif Progresso.alternar_magia(nome, escolhas[i_escolha]):
			Sons.tocar("menu_confirmar", 0.0, 0.0)
		else:
			Sons.tocar("menu_erro", 0.0, 0.0)
			lbl_rodape.text = "Já há %d magias equipadas. Desequipe uma antes." % Progresso.MAX_MAGIAS
			return
	_desenhar()


func _voltar() -> void:
	Sons.tocar("menu_voltar", 0.0, 0.0)
	match nivel:
		Nivel.ESCOLHA:
			nivel = Nivel.ESPACO if aba == 1 else Nivel.PERSONAGEM
		Nivel.ESPACO:
			nivel = Nivel.PERSONAGEM
		_:
			fechou.emit()
			queue_free()
			return
	_desenhar()
