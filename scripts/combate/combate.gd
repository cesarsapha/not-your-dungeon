extends Node2D
## Combate por turnos da primeira fase.
## Reutilizado na sala de resgate e no confronto final.
##
## Controles: setas navegam, Z confirma, X volta.
## Teste automático (sem jogador):  Godot --path . -- --autoteste   (acrescente --lento para ver em velocidade normal)

enum Estado { AGUARDANDO, MENU_ACAO, MENU_ESPECIAL, ESCOLHER_ALVO }

signal acao_escolhida(acao: Dictionary)

# Posições dos aliados durante o combate.
const POS_MONSTROS := [
	Vector2(390, 390),
	Vector2(280, 490)
]

# Posições dos inimigos durante o combate.
const POS_INIMIGOS := [
	Vector2(850, 390),
	Vector2(980, 470),
	Vector2(790, 500)
]
# No confronto final, o líder ocupa a primeira linha, mais perto dos monstros.
# A ordem corresponde a lacaio, líder e arqueiro no banco de dados.
const POS_INIMIGOS_FINAL := [
	Vector2(970, 345),
	Vector2(755, 430),
	Vector2(1000, 485)
]
const CURA_POCAO := 40

var monstros: Array[Combatente] = []
var inimigos: Array[Combatente] = []
var combos: Array[Combo] = BancoDados.combos()

var estado := Estado.AGUARDANDO
var atual: Combatente
var opcoes: Array[String] = []
var indice := 0
var alvos: Array[Combatente] = []
var indice_alvo := 0
var acao_pendente := {}
## Ações de habilidade feitas na rodada atual, na ordem: usadas para detectar combos.
var acoes_rodada: Array[Dictionary] = []
var pocoes := 2
var rodada := 0
# O encontro é informado pela exploração através dos metadados da SceneTree.
# Sem informação, mantém o combate final como teste independente.
var encontro := "final"
var batalha_chefe := true
var vitoria_obtida := false
var fim := false
var autoteste := false

var lbl_status: Label
var lbl_menu: Label
var lbl_info: Label
var lbl_mensagem: Label
var lbl_turno: Label
var lbl_combo: Label


func _ready() -> void:
	autoteste = "--autoteste" in OS.get_cmdline_user_args()
	if autoteste and not "--lento" in OS.get_cmdline_user_args():
		Engine.time_scale = 20.0
	encontro = str(get_tree().get_meta("encontro", "final"))
	batalha_chefe = encontro != "resgate"
	_montar_fundo()
	_montar_ui()
	_criar_combatentes()
	Sons.tocar("inicio_combate", 0.0, 0.0)
	Sons.tocar_musica("combate", 0.6)
	if encontro == "resgate":
		await _mensagem("Os mercenários impedem o resgate de Gordot!", 1.5)
	else:
		await _mensagem("Os mercenários avançam, liderados pelo Mercenário Líder!", 1.5)
	_loop_combate()


# ---------------------------------------------------------------- Fluxo

func _loop_combate() -> void:
	while true:
		rodada += 1
		acoes_rodada.clear()
		for c in _ordem_turnos():
			if not c.vivo:
				continue
			c.defendendo = false
			if c.provocando > 0:
				c.provocando -= 1
			await _aplicar_veneno(c)
			if _checar_fim():
				return
			if not c.vivo:
				continue
			if c.dados.eh_monstro:
				await _turno_jogador(c)
			else:
				await _turno_inimigo(c)
			_atualizar_status()
			if _checar_fim():
				return


## Spike sempre age primeiro; os outros seguem a velocidade.
func _ordem_turnos() -> Array[Combatente]:
	var todos: Array[Combatente] = []
	todos.assign(_vivos(monstros) + _vivos(inimigos))
	todos.sort_custom(func(a: Combatente, b: Combatente) -> bool:
		if a.dados.sempre_primeiro != b.dados.sempre_primeiro:
			return a.dados.sempre_primeiro
		return a.dados.velocidade > b.dados.velocidade)
	return todos


func _turno_jogador(c: Combatente) -> void:
	atual = c
	lbl_turno.text = "Vez de: %s" % c.dados.nome.to_upper()
	_atualizar_dica_combo()
	_atualizar_status()
	var acao: Dictionary
	if autoteste:
		acao = _acao_automatica(c)
	else:
		_menu_principal()
		acao = await acao_escolhida
	lbl_combo.text = ""
	await _executar(c, acao)


func _turno_inimigo(c: Combatente) -> void:
	lbl_turno.text = "Vez de: %s" % c.dados.nome.to_upper()
	await get_tree().create_timer(0.4).timeout
	var possiveis := _vivos(monstros)
	var alvo: Combatente = possiveis.pick_random()
	var provocadores := possiveis.filter(func(m: Combatente) -> bool: return m.provocando > 0)
	if not provocadores.is_empty():
		alvo = provocadores[0]
	elif randf() < 0.5:
		# Metade das vezes mira no monstro mais ferido
		for m in possiveis:
			if m.hp < alvo.hp:
				alvo = m
	if not c.dados.habilidades.is_empty() and randf() < 0.35:
		var h: Habilidade = c.dados.habilidades[0]
		await _golpe(c, alvo, h.multiplicador, h.nome, "ataque", h.som, h.som_impacto)
	else:
		await _golpe(c, alvo, 1.0, "Ataque", "ataque", c.dados.som_ataque)


func _executar(c: Combatente, acao: Dictionary) -> void:
	match acao.tipo:
		"atacar":
			await _golpe(c, acao.alvo, 1.0, "Ataque", "ataque", c.dados.som_ataque)
		"defender":
			c.defendendo = true
			Sons.tocar("defender")
			c.tocar("defesa")
			await _mensagem("%s se defende (recebe metade do dano)." % c.dados.nome)
		"item":
			pocoes -= 1
			Sons.tocar("pocao", 0.0, 0.0)
			await c.tocar("item")
			var curado: int = acao.alvo.curar(CURA_POCAO)
			_numero_flutuante(acao.alvo, "+%d" % curado, Color.LIME_GREEN)
			await _mensagem("%s usa uma Poção em %s: +%d HP." % [c.dados.nome, acao.alvo.dados.nome, curado])
		"habilidade":
			var h: Habilidade = acao.habilidade
			c.sp -= h.custo_sp
			_atualizar_status()
			if h.provocar_turnos > 0 and h.multiplicador <= 0.0:
				# só provoca, sem dano
				c.provocando = h.provocar_turnos
				Sons.tocar(h.som)
				Sons.tocar("provocar")
				await c.tocar("habilidade")
				acoes_rodada.append({"unidade": c.dados.nome, "habilidade": h.nome})
				await _mensagem("%s usa %s e atrai os ataques inimigos!" % [c.dados.nome, h.nome])
				return
			var lista: Array = _vivos(inimigos) if h.alvo_todos else [acao.alvo]
			# o som da habilidade toca uma vez; os golpes seguintes só têm o impacto
			var som_uso := h.som
			for alvo: Combatente in lista:
				await _golpe(c, alvo, h.multiplicador, h.nome, h.animacao, som_uso, h.som_impacto)
				som_uso = ""
				if alvo.vivo and h.veneno_turnos > 0:
					alvo.veneno_turnos = h.veneno_turnos
					alvo.veneno_dano = h.veneno_dano
					alvo.queue_redraw()
					await _mensagem("%s foi envenenado!" % alvo.dados.nome, 0.7)
			if h.provocar_turnos > 0:
				# golpe que também provoca (ex.: Impacto Colossal do Gordot)
				c.provocando = h.provocar_turnos
				Sons.tocar("provocar")
				await _mensagem("%s atrai os ataques inimigos para si!" % c.dados.nome, 0.8)
			acoes_rodada.append({"unidade": c.dados.nome, "habilidade": h.nome})
			await _checar_combo(c, h)


func _golpe(atacante: Combatente, alvo: Combatente, multiplicador: float, nome_golpe: String, animacao := "ataque", som := "", som_impacto := "impacto") -> void:
	Sons.tocar(som)
	await atacante.animar_ataque(alvo.position, animacao)
	var dano := alvo.receber_dano(_calcular_dano(atacante.dados.ataque * multiplicador, alvo))
	_som_dano(alvo, som_impacto)
	_numero_flutuante(alvo, str(dano), Color.ORANGE)
	_atualizar_status()
	await _mensagem("%s usa %s em %s: %d de dano!" % [atacante.dados.nome, nome_golpe, alvo.dados.nome, dano])
	if not alvo.vivo:
		await _mensagem("%s foi derrotado!" % alvo.dados.nome, 0.8)


## Som de quem levou o golpe: bloqueio se estava defendendo; queda se foi derrotado.
func _som_dano(alvo: Combatente, som_impacto: String) -> void:
	Sons.tocar("bloqueio" if alvo.defendendo else som_impacto)
	if not alvo.vivo:
		Sons.tocar("derrotado")


func _calcular_dano(poder: float, alvo: Combatente) -> int:
	var base := poder - alvo.dados.defesa * 0.5
	return maxi(1, roundi(base * randf_range(0.9, 1.1)))


func _checar_combo(c: Combatente, h: Habilidade) -> void:
	for combo in combos:
		if combo.segundo_unidade != c.dados.nome or combo.segundo_habilidade != h.nome:
			continue
		var preparado := false
		for a in acoes_rodada.slice(0, acoes_rodada.size() - 1):
			if a.unidade == combo.primeiro_unidade and a.habilidade == combo.primeiro_habilidade:
				preparado = true
		var parceiro := _buscar_monstro(combo.primeiro_unidade)
		if not preparado or parceiro == null or _vivos(inimigos).is_empty():
			continue
		acoes_rodada.clear()
		lbl_combo.text = "COMBO! %s" % combo.nome.to_upper()
		Sons.tocar("combo", 0.0, 0.0)
		await _mensagem("%s e %s unem forças!" % [parceiro.dados.nome, c.dados.nome], 0.55)
		var poder := (c.dados.ataque + parceiro.dados.ataque) * combo.multiplicador
		var atingidos := _vivos(inimigos)
		for alvo in atingidos:
			var dano := alvo.receber_dano(_calcular_dano(poder, alvo))
			_numero_flutuante(alvo, str(dano), Color.VIOLET)
			if not alvo.vivo:
				Sons.tocar("derrotado")
		_atualizar_status()
		await _mensagem("O combo atinge todos os inimigos!", 1.2)
		for alvo in atingidos:
			if not alvo.vivo:
				await _mensagem("%s foi derrotado!" % alvo.dados.nome, 0.6)
		lbl_combo.text = ""


func _aplicar_veneno(c: Combatente) -> void:
	if c.veneno_turnos <= 0:
		return
	c.veneno_turnos -= 1
	var dano := c.receber_dano(c.veneno_dano, true)
	Sons.tocar("veneno")
	if not c.vivo:
		Sons.tocar("derrotado")
	_numero_flutuante(c, str(dano), Color.GREEN_YELLOW)
	_atualizar_status()
	await _mensagem("%s sofre %d de dano do veneno." % [c.dados.nome, dano], 0.7)
	if not c.vivo:
		await _mensagem("%s foi derrotado!" % c.dados.nome, 0.8)


func _checar_fim() -> bool:
	if fim:
		return true
	if _vivos(inimigos).is_empty():
		_finalizar(true)
	elif _vivos(monstros).is_empty():
		_finalizar(false)
	return fim


func _finalizar(vitoria: bool) -> void:
	fim = true
	vitoria_obtida = vitoria
	estado = Estado.AGUARDANDO
	lbl_menu.text = ""
	lbl_turno.text = ""
	lbl_mensagem.text = "VITÓRIA! O Mercenário Líder caiu." if vitoria else "DERROTA... os monstros caíram."
	lbl_info.text = "Pressione Z para continuar." if vitoria else "Pressione Z para tentar de novo."
	if encontro == "resgate" and vitoria:
		lbl_mensagem.text = "VITÓRIA! Os mercenários deixaram uma chave."
		lbl_info.text = "Pressione Z para retornar à sala de resgate."
	Sons.parar_musica(0.4)
	Sons.tocar("vitoria" if vitoria else "derrota", 0.0, 0.0)
	for c in (monstros if vitoria else inimigos):
		if c.vivo:
			c.tocar("vitoria")
	if autoteste:
		var vidas := []
		for m in monstros:
			vidas.append("%s %d/%d" % [m.dados.nome, m.hp, m.hp_max])
		print("RESULTADO: %s em %d rodadas (%s) [%s]" % ["vitoria" if vitoria else "derrota", rodada, encontro, ", ".join(vidas)])
		get_tree().quit()


# ---------------------------------------------------------------- Menus

func _menu_principal() -> void:
	var itens: Array[String] = ["Atacar", "Defender", "Especial", "Item (Poção x%d)" % pocoes, "Fugir"]
	_abrir_menu(itens, Estado.MENU_ACAO)


func _abrir_menu(novas: Array[String], novo_estado: Estado) -> void:
	opcoes = novas
	indice = 0
	estado = novo_estado
	_desenhar_menu()


func _desenhar_menu() -> void:
	var texto := ""
	for i in opcoes.size():
		texto += ("> " if i == indice else "   ") + opcoes[i] + "\n"
	lbl_menu.text = texto
	_atualizar_info()


func _atualizar_info() -> void:
	if estado == Estado.MENU_ESPECIAL:
		var h: Habilidade = atual.dados.habilidades[indice]
		lbl_info.text = "%s  (%d SP)\n%s" % [h.nome, h.custo_sp, h.descricao]
		return
	var dicas := [
		"Ataque padrão baseado no ataque do personagem.",
		"Recebe metade do dano até o próximo turno.",
		"Habilidades especiais que custam SP.",
		"Poção: recupera %d HP de um aliado." % CURA_POCAO,
		"Tentar fugir do combate.",
	]
	lbl_info.text = dicas[indice]


func _confirmar_menu() -> void:
	if estado == Estado.MENU_ESPECIAL:
		var h: Habilidade = atual.dados.habilidades[indice]
		if atual.sp < h.custo_sp:
			_erro("SP insuficiente para %s!" % h.nome)
			return
		Sons.tocar("menu_confirmar", 0.0, 0.0)
		acao_pendente = {"tipo": "habilidade", "habilidade": h}
		if h.alvo_todos or (h.provocar_turnos > 0 and h.multiplicador <= 0.0):
			_emitir(acao_pendente)
		else:
			_escolher_alvo(_vivos(inimigos))
		return

	# Fugir ainda não é permitido em nenhum encontro: esse caso toca só o som de erro
	if not (indice == 3 and pocoes <= 0) and indice != 4:
		Sons.tocar("menu_confirmar", 0.0, 0.0)
	match indice:
		0:
			acao_pendente = {"tipo": "atacar"}
			_escolher_alvo(_vivos(inimigos))
		1:
			_emitir({"tipo": "defender"})
		2:
			var nomes: Array[String] = []
			for h in atual.dados.habilidades:
				nomes.append("%s (%d SP)" % [h.nome, h.custo_sp])
			_abrir_menu(nomes, Estado.MENU_ESPECIAL)
		3:
			if pocoes <= 0:
				_erro("Não há mais poções!")
				return
			acao_pendente = {"tipo": "item"}
			_escolher_alvo(_vivos(monstros))
		4:
			if batalha_chefe:
				_erro("Não é possível fugir de uma batalha contra chefe!")
			else:
				_erro("Não é possível fugir durante o resgate!")


func _erro(texto: String) -> void:
	lbl_info.text = texto
	Sons.tocar("menu_erro", 0.0, 0.0)


func _escolher_alvo(lista: Array[Combatente]) -> void:
	alvos = lista
	indice_alvo = 0
	estado = Estado.ESCOLHER_ALVO
	lbl_menu.text = "Escolha o alvo\n\n< setas >\nZ confirma / X volta"
	_marcar_alvo()


func _marcar_alvo() -> void:
	for c in monstros + inimigos:
		c.selecionado = false
	var alvo := alvos[indice_alvo]
	alvo.selecionado = true
	lbl_info.text = "%s\nHP %d/%d" % [alvo.dados.nome, alvo.hp, alvo.hp_max]


func _limpar_selecao() -> void:
	for c in monstros + inimigos:
		c.selecionado = false


## Setas (ações ui_*) ou WASD, como no GDD.
func _direcao(event: InputEvent, acao: String, tecla: Key) -> bool:
	if event.is_action_pressed(acao):
		return true
	return event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == tecla


func _emitir(acao: Dictionary) -> void:
	estado = Estado.AGUARDANDO
	lbl_menu.text = ""
	lbl_info.text = ""
	acao_escolhida.emit(acao)


func _unhandled_input(event: InputEvent) -> void:
	if fim:
		if event.is_action_pressed("confirmar"):
			Sons.tocar("menu_confirmar", 0.0, 0.0)
			# Registra a vitória antes de retornar à exploração.
			# A SceneTree permanece viva durante as trocas de cena.
			if encontro == "resgate" and vitoria_obtida:
				get_tree().set_meta("resgate_vencido", true)
				get_tree().remove_meta("encontro")
				get_tree().change_scene_to_file("res://cenas/sala_resgate.tscn")
			elif encontro == "final" and vitoria_obtida:
				# Combate do chefe (reservado para a Fase 1.5): por enquanto volta ao menu
				get_tree().remove_meta("encontro")
				get_tree().change_scene_to_file("res://cenas/tela_inicial.tscn")
			else:
				get_tree().reload_current_scene()
		return

	match estado:
		Estado.MENU_ACAO, Estado.MENU_ESPECIAL:
			if _direcao(event, "ui_up", KEY_W):
				indice = posmod(indice - 1, opcoes.size())
				Sons.tocar("menu_mover", 0.0, 0.0)
				_desenhar_menu()
			elif _direcao(event, "ui_down", KEY_S):
				indice = posmod(indice + 1, opcoes.size())
				Sons.tocar("menu_mover", 0.0, 0.0)
				_desenhar_menu()
			elif event.is_action_pressed("confirmar"):
				_confirmar_menu()
			elif event.is_action_pressed("voltar") and estado == Estado.MENU_ESPECIAL:
				Sons.tocar("menu_voltar", 0.0, 0.0)
				_menu_principal()
		Estado.ESCOLHER_ALVO:
			if _direcao(event, "ui_left", KEY_A) or _direcao(event, "ui_up", KEY_W):
				indice_alvo = posmod(indice_alvo - 1, alvos.size())
				Sons.tocar("menu_mover", 0.0, 0.0)
				_marcar_alvo()
			elif _direcao(event, "ui_right", KEY_D) or _direcao(event, "ui_down", KEY_S):
				indice_alvo = posmod(indice_alvo + 1, alvos.size())
				Sons.tocar("menu_mover", 0.0, 0.0)
				_marcar_alvo()
			elif event.is_action_pressed("confirmar"):
				acao_pendente["alvo"] = alvos[indice_alvo]
				Sons.tocar("menu_confirmar", 0.0, 0.0)
				_limpar_selecao()
				_emitir(acao_pendente)
			elif event.is_action_pressed("voltar"):
				Sons.tocar("menu_voltar", 0.0, 0.0)
				_limpar_selecao()
				_menu_principal()


# ---------------------------------------------------------------- Montagem

func _criar_combatentes() -> void:
	# Spike luta sozinho no resgate; Gordot entra na equipe no confronto final.
	var dados_monstros: Array[DadosUnidade] = [BancoDados.spike()]
	var dados_inimigos: Array[DadosUnidade] = []

	if encontro == "resgate":
		# GDD, Fase 1.1 Tela 4: primeiro combate contra dois mercenários básicos
		dados_inimigos.assign([
			BancoDados.mercenario_lacaio(1),
			BancoDados.mercenario_lacaio(2)
		])
	else:
		dados_monstros.append(BancoDados.gordot())
		dados_inimigos.assign([
			BancoDados.mercenario_lacaio(1),
			BancoDados.mercenario_lider(),
			BancoDados.mercenario_arqueiro()
		])

	for i in dados_monstros.size():
		monstros.append(_novo_combatente(dados_monstros[i], POS_MONSTROS[i]))
	for i in dados_inimigos.size():
		var pos: Vector2 = POS_INIMIGOS[i] if encontro == "resgate" else POS_INIMIGOS_FINAL[i]
		inimigos.append(_novo_combatente(dados_inimigos[i], pos))
	_atualizar_status()


# Cria uma unidade e posiciona no campo de batalha.
func _novo_combatente(d: DadosUnidade, pos: Vector2) -> Combatente:
	var c := Combatente.new()
	c.position = pos

	# Mantém a escala aprovada para os combatentes comuns.
	# O líder é maior para destacar sua presença no confronto final.
	var escala_visual := 1.1 if d.nome == "Líder" else 0.8
	c.scale = Vector2(escala_visual, escala_visual)

	add_child(c)
	c.configurar(d)

	return c


# Seleciona a imagem de acordo com o encontro.
func _caminho_fundo() -> String:
	if encontro == "resgate":
		return "res://arte/cenarios/masmorra_1/sala_resgate.png"
	return "res://arte/cenarios/masmorra_1/sala_final.png"


func _montar_fundo() -> void:
	var caminho := _caminho_fundo()

	if ResourceLoader.exists(caminho):
		var fundo := Sprite2D.new()
		fundo.texture = load(caminho)
		fundo.centered = false

		# Amplia o cenário para preencher toda a largura
		# da tela durante o combate.
		var escala := 1280.0 / fundo.texture.get_width()

		fundo.scale = Vector2(escala, escala)

		# Desloca o cenário para destacar o chão da sala.
		fundo.position = Vector2(0, -180)

		add_child(fundo)	


func _draw() -> void:
	# Fundo provisório caso a imagem não exista.
	draw_rect(Rect2(0, 0, 1280, 720), Color(0.07, 0.05, 0.09))


func _montar_ui() -> void:
	var camada := CanvasLayer.new()
	add_child(camada)

	var painel := Panel.new()
	painel.position = Vector2(0, 545)
	painel.size = Vector2(1280, 175)
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.1, 0.09, 0.12)
	estilo.border_color = Color(0.45, 0.4, 0.5)
	estilo.set_border_width_all(3)
	painel.add_theme_stylebox_override("panel", estilo)
	camada.add_child(painel)

	lbl_status = _label(painel, Vector2(20, 15), Vector2(430, 150), 20)
	lbl_menu = _label(painel, Vector2(480, 8), Vector2(300, 160), 19)
	lbl_info = _label(painel, Vector2(800, 15), Vector2(460, 150), 18)
	lbl_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	lbl_turno = _label(camada, Vector2(20, 20), Vector2(400, 30), 22)
	lbl_mensagem = _label(camada, Vector2(0, 70), Vector2(1280, 40), 22)
	lbl_mensagem.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_combo = _label(camada, Vector2(0, 120), Vector2(1280, 50), 32)
	lbl_combo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_combo.add_theme_color_override("font_color", Color(0.8, 0.5, 1.0))


func _label(pai: Node, pos: Vector2, tamanho: Vector2, fonte: int) -> Label:
	var l := Label.new()
	l.position = pos
	l.size = tamanho
	l.add_theme_font_size_override("font_size", fonte)
	pai.add_child(l)
	return l


# ---------------------------------------------------------------- Auxiliares

func _atualizar_status() -> void:
	var texto := ""
	for m in monstros:
		texto += "%s   HP %d/%d   SP %d/%d\n" % [m.dados.nome.to_upper(), m.hp, m.hp_max, m.sp, m.dados.sp_max]
	texto += "\nRodada %d" % rodada
	lbl_status.text = texto
	for c in monstros + inimigos:
		c.queue_redraw()


func _atualizar_dica_combo() -> void:
	lbl_combo.text = ""
	for combo in combos:
		if combo.segundo_unidade != atual.dados.nome:
			continue
		for a in acoes_rodada:
			if a.unidade == combo.primeiro_unidade and a.habilidade == combo.primeiro_habilidade:
				lbl_combo.text = "COMBO PRONTO: use %s!" % combo.segundo_habilidade
				Sons.tocar("combo_pronto", 0.0, 0.0)


func _mensagem(texto: String, duracao := 0.9) -> void:
	lbl_mensagem.text = texto
	if autoteste:
		print(texto)
	await get_tree().create_timer(duracao).timeout


func _numero_flutuante(alvo: Combatente, texto: String, cor: Color) -> void:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", 28)
	l.add_theme_color_override("font_color", cor)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	l.position = alvo.position + Vector2(-20, -alvo.dados.tamanho.y - 60)
	add_child(l)
	var t := create_tween()
	t.tween_property(l, "position:y", l.position.y - 40, 0.8)
	t.parallel().tween_property(l, "modulate:a", 0.0, 0.8)
	t.tween_callback(l.queue_free)


func _vivos(lista: Array[Combatente]) -> Array[Combatente]:
	var resultado: Array[Combatente] = []
	resultado.assign(lista.filter(func(c: Combatente) -> bool: return c.vivo))
	return resultado


func _buscar_monstro(nome: String) -> Combatente:
	for m in monstros:
		if m.dados.nome == nome and m.vivo:
			return m
	return null


## Usado só no --autoteste: Spike prepara o combo e Gordot o completa.
func _acao_automatica(c: Combatente) -> Dictionary:
	var alvo: Combatente = _vivos(inimigos)[0]
	# --so-ataque: simula um jogador que só usa o ataque básico (pior caso do balanceamento)
	if "--so-ataque" in OS.get_cmdline_user_args():
		return {"tipo": "atacar", "alvo": alvo}
	var preferida := "Impacto Colossal"
	if c.dados.nome == "Spike":
		preferida = "Investida Esmeralda"
	for h in c.dados.habilidades:
		if h.nome == preferida and c.sp >= h.custo_sp:
			return {"tipo": "habilidade", "habilidade": h, "alvo": alvo}
	return {"tipo": "atacar", "alvo": alvo}
