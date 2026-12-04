extends Node2D
## Combate por turnos da primeira masmorra.
## Reutilizado na sala de resgate (1.1), na biblioteca (1.3) e no confronto final (1.5).
## Os encontros (inimigos, cenário, textos, recompensa e retorno) ficam em encontros.gd.
##
## Ações: Atacar, Defender, Especial (SP), Magia (MP), Item e Fugir.
## A equipe vem do Progresso (monstros recrutados, com equipamentos e magias equipadas).
##
## Controles: setas navegam, Z confirma, X volta.
## Teste automático (sem jogador):  Godot --path . res://cenas/combate.tscn -- --autoteste
##   --encontro=resgate|biblioteca|final   escolhe o encontro (padrão: final)
##   --lento                                velocidade normal
##   --so-ataque                            o bot só usa o ataque básico (pior caso)

enum Estado { AGUARDANDO, MENU_ACAO, MENU_ESPECIAL, MENU_MAGIA, MENU_ITEM, ESCOLHER_ALVO }

signal acao_escolhida(acao: Dictionary)

# Posições dos aliados durante o combate (Spike, Gordot e Thyr, nessa ordem).
const POS_MONSTROS := [
	Vector2(390, 390),
	Vector2(280, 490),
	Vector2(185, 375)
]
# As posições dos inimigos ficam em encontros.gd (POS_PADRAO e POS_FINAL).

var monstros: Array[Combatente] = []
var inimigos: Array[Combatente] = []
var combos: Array[Combo] = BancoDados.combos()

var estado := Estado.AGUARDANDO
var atual: Combatente
var opcoes: Array[String] = []
## Identificador de cada opção do menu ("atacar", "magia"...), na mesma ordem de opcoes.
var opcoes_ids: Array[String] = []
var indice := 0
var alvos: Array[Combatente] = []
var indice_alvo := 0
var acao_pendente := {}
## Ações de habilidade feitas na rodada atual, na ordem: usadas para detectar combos.
var acoes_rodada: Array[Dictionary] = []
## Consumíveis disponíveis nesta batalha (cópia do Progresso; só é gravada na vitória,
## então perder e tentar de novo devolve os itens usados).
var itens := {}
var rodada := 0
# O encontro é informado pela exploração através dos metadados da SceneTree.
# Sem informação, mantém o combate final como teste independente.
var encontro := "final"
## Permite abrir encontros específicos com F6 sem percorrer a masmorra.
@export var encontro_teste := "final"
var dados_encontro := {}
## Verdadeiro quando o combate foi aberto pela exploração (usa a equipe do Progresso).
var veio_da_exploracao := false
var batalha_chefe := true
var vitoria_obtida := false
var fim := false
var autoteste := false
## Habilidade de uso único, disponível após a Investida Dupla no encontro final.
var colapso_desbloqueado := false
var colapso_carregando := false
var colapso_usado := false

var lbl_status: Label
var lbl_menu: Label
var lbl_info: Label
var lbl_mensagem: Label
var lbl_turno: Label
var lbl_combo: Label
## Interface no padrão dos menus (scripts/menu/estilo_ui.gd): cartões da equipe, botões das
## ações e o quadro de informação. Os rótulos acima continuam sendo a fonte do texto.
var ui_equipe: Control
var ui_opcoes: Control
var ui_turno: Panel
var lbl_rodada: Label


func _ready() -> void:
	autoteste = "--autoteste" in OS.get_cmdline_user_args()
	if autoteste and not "--lento" in OS.get_cmdline_user_args():
		Engine.time_scale = 20.0
	veio_da_exploracao = get_tree().has_meta("encontro")
	encontro = str(get_tree().get_meta("encontro", encontro_teste))
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--encontro="):
			encontro = arg.get_slice("=", 1)
	dados_encontro = Encontros.dados(encontro)
	batalha_chefe = dados_encontro.chefe
	for id in Progresso.itens_do_tipo("consumivel"):
		itens[id] = Progresso.quantidade_de(id)
	if not veio_da_exploracao:
		itens = Progresso.ITENS_INICIAIS.duplicate()
	_montar_fundo()
	_montar_ui()
	_criar_combatentes()
	Sons.tocar("inicio_combate", 0.0, 0.0)
	# O confronto com o Líder tem trilha própria
	Sons.tocar_musica("chefe" if batalha_chefe else "combate", 0.6)
	Sons.tocar_ambiente("", 0.6)
	await _mensagem(dados_encontro.inicio, 1.5)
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
	if c.dados.nome == "Thyr" and colapso_carregando:
		await _liberar_colapso(c)
		return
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
	await _furia_do_lider(c)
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
	# Magos: lançam uma magia em 60% dos turnos, se houver MP
	var magias_possiveis := c.dados.magias.filter(func(m: Magia) -> bool: return m != null and c.mp >= m.custo_mp)
	if not magias_possiveis.is_empty() and randf() < 0.6:
		var m: Magia = magias_possiveis.pick_random()
		await _lancar_magia(c, m, alvo)
		return
	# No resgate, preserva a dificuldade inicial: especiais só após a primeira rodada.
	var chance_especial := 0.20 if encontro == "resgate" else 0.35
	if c.has_meta("furia"):
		chance_especial = 0.6
	if not c.dados.habilidades.is_empty() and (encontro != "resgate" or rodada > 1) and randf() < chance_especial:
		var h: Habilidade = c.dados.habilidades[0]
		await _golpe(c, alvo, h.multiplicador, h.nome, h.animacao, h.som, h.som_impacto)
	else:
		await _golpe(c, alvo, 1.0, "Ataque", "ataque", c.dados.som_ataque)


## Chefe: abaixo da metade da vida, o Líder entra em fúria uma vez (ataque +25% e usa o
## Golpe de Maça com mais frequência). Deixa o fim do confronto final mais tenso.
func _furia_do_lider(c: Combatente) -> void:
	if not batalha_chefe or c.dados.nome != "Líder" or c.has_meta("furia") or c.hp > c.hp_max / 2:
		return
	c.set_meta("furia", true)
	c.dados.ataque = roundi(c.dados.ataque * 1.25)
	c.modulate = Color(1.25, 0.8, 0.8)
	lbl_combo.text = "O LÍDER ENFURECEU!"
	Sons.tocar("furia", 0.0, 0.0)
	EfeitosCombate.clarao(self, Color(1.0, 0.3, 0.25), 0.2)
	await _mensagem("O Líder ruge de raiva: seus golpes ficam mais fortes!", 1.1)
	lbl_combo.text = ""


func _executar(c: Combatente, acao: Dictionary) -> void:
	match acao.tipo:
		"colapso":
			if _pode_colapso(c):
				colapso_usado = true
				colapso_carregando = true
				Sons.tocar("colapso_carregar", 0.0, 0.0)
				lbl_combo.text = "COLAPSO MAGMÁTICO"
				await c.carregar_colapso()
				await _mensagem("Thyr concentra energia. O Colapso será liberado no próximo turno!", 1.0)
				lbl_combo.text = ""
		"atacar":
			await _golpe(c, acao.alvo, 1.0, "Ataque", "ataque", c.dados.som_ataque)
		"defender":
			c.defendendo = true
			Sons.tocar("defender")
			c.tocar("defesa")
			await _mensagem("%s se defende (recebe metade do dano)." % c.dados.nome)
		"item":
			var id: String = acao.item
			itens[id] = int(itens.get(id, 0)) - 1
			var dados_item := CatalogoItens.dados(id)
			Sons.tocar("pocao", 0.0, 0.0)
			await c.tocar("item")
			var alvo: Combatente = acao.alvo
			if dados_item.has("cura_mp"):
				var antes := alvo.mp
				alvo.mp = mini(alvo.mp_max, alvo.mp + int(dados_item.cura_mp))
				alvo.queue_redraw()
				_numero_flutuante(alvo, "+%d MP" % (alvo.mp - antes), Color(0.45, 0.65, 1.0))
				await _mensagem("%s usa %s em %s: +%d MP." % [c.dados.nome, dados_item.nome, alvo.dados.nome, alvo.mp - antes])
			else:
				var curado: int = alvo.curar(int(dados_item.get("cura_hp", 0)))
				_numero_flutuante(alvo, "+%d" % curado, Color.LIME_GREEN)
				await _mensagem("%s usa %s em %s: +%d HP." % [c.dados.nome, dados_item.nome, alvo.dados.nome, curado])
		"magia":
			await _lancar_magia(c, acao.magia, acao.get("alvo"))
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
			if h.magica:
				# Habilidade mágica em área (Onda Infernal): um só movimento e a onda pelo chão
				await _habilidade_magica(c, h, lista)
			else:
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
	var origem_corpo := atacante.position
	var camada_original := atacante.z_index
	var corpo_a_corpo := false
	if not atacante.dados.eh_monstro and atacante.dados.nome == "Arqueiro":
		# Dispara sem sair da posição; o dano só acontece depois do voo da flecha.
		var origem_global: Vector2 = await atacante.preparar_disparo(animacao)
		var origem := to_local(origem_global)
		Sons.tocar(som)
		atacante.terminar_disparo(animacao)
		await EfeitosCombate.flecha(self, origem, alvo.position + Vector2(0, -alvo.dados.tamanho.y * alvo.scale.y * 0.55), animacao == "habilidade")
	elif not atacante.dados.eh_monstro and atacante.dados.nome.begins_with("Mago "):
		# Ataque básico do mago também é à distância, mas continua causando
		# dano físico calculado exatamente como antes (não gasta MP).
		Sons.tocar("magia_arcana")
		await atacante.tocar("magia")
		await EfeitosCombate.projetil_mago(self, atacante.position + Vector2(-42, -80), alvo.position + Vector2(0, -60), Color(0.7, 0.5, 1.0), 0.5)
	else:
		corpo_a_corpo = true
		await atacante.aproximar_ataque(alvo)
		Sons.tocar(som)
		await atacante.animar_ataque(animacao)
	var dano := alvo.receber_dano(_calcular_dano(atacante.dados.ataque * multiplicador, alvo))
	_som_dano(alvo, som_impacto)
	_numero_flutuante(alvo, str(dano), Color.ORANGE)
	_atualizar_status()
	if corpo_a_corpo:
		await atacante.retornar_ataque(origem_corpo, camada_original, animacao)
	await _mensagem("%s usa %s em %s: %d de dano!" % [atacante.dados.nome, nome_golpe, alvo.dados.nome, dano])
	if not alvo.vivo:
		await _mensagem("%s foi derrotado!" % alvo.dados.nome, 0.8)


## Onda Infernal e outras habilidades mágicas em área: poder mágico contra resistência mágica.
func _habilidade_magica(c: Combatente, h: Habilidade, lista: Array) -> void:
	Sons.tocar(h.som)
	c.tocar(h.animacao)
	var cor := h.cor_efeito if h.cor_efeito.a > 0.0 else Color(1.0, 0.5, 0.3)
	var alvo_x := 1100.0 if c.dados.eh_monstro else 150.0
	EfeitosCombate.clarao(self, cor, 0.2)
	await EfeitosCombate.onda(self, c.position.x + (60.0 if c.dados.eh_monstro else -60.0), alvo_x, c.position.y, cor)
	var derrotados: Array[Combatente] = []
	for alvo: Combatente in lista:
		if not alvo.vivo:
			continue
		var dano := alvo.receber_dano(_calcular_dano_magico(c.dados.poder_magico * h.multiplicador, alvo))
		_som_dano(alvo, h.som_impacto)
		_numero_flutuante(alvo, str(dano), cor.lightened(0.3))
		if alvo.vivo and randf() < h.chance_queimadura:
			_queimar(alvo, h.queimadura_turnos, h.queimadura_dano)
		elif not alvo.vivo:
			derrotados.append(alvo)
	_atualizar_status()
	await _mensagem("%s usa %s em todos os inimigos!" % [c.dados.nome, h.nome], 1.1)
	for alvo in derrotados:
		await _mensagem("%s foi derrotado!" % alvo.dados.nome, 0.6)


## Lança uma magia (monstros e magos mercenários). alvo = null nas magias em área.
func _lancar_magia(c: Combatente, m: Magia, alvo: Combatente) -> void:
	c.mp -= m.custo_mp
	c.queue_redraw()
	_atualizar_status()
	Sons.tocar(m.som)
	await c.tocar(m.animacao)
	var aliados := monstros if c.dados.eh_monstro else inimigos
	var adversarios := inimigos if c.dados.eh_monstro else monstros
	if m.cura:
		var quem: Combatente = alvo if alvo else _mais_ferido(aliados)
		EfeitosCombate.cura(self, quem.position + Vector2(0, -60))
		var curado := quem.curar(roundi(m.base + c.dados.poder_magico * m.multiplicador))
		_numero_flutuante(quem, "+%d" % curado, Color.LIME_GREEN)
		await _mensagem("%s usa %s em %s: +%d HP." % [c.dados.nome, m.nome, quem.dados.nome, curado])
		return
	var lista: Array[Combatente] = []
	if m.alvo == Magia.Alvo.TODOS_INIMIGOS:
		lista = _vivos(adversarios)
		EfeitosCombate.clarao(self, m.cor, 0.25)
	else:
		lista.append(alvo if alvo and alvo.vivo else _vivos(adversarios).pick_random())
	var origem := c.position + Vector2(0, -70)
	var derrotados: Array[Combatente] = []
	for a in lista:
		if not c.dados.eh_monstro and m.nome == "Raio Arcano":
			await EfeitosCombate.projetil_mago(self, c.position + Vector2(-42, -80), a.position + Vector2(0, -60), m.cor, 0.5)
		else:
			# Chuva de Faíscas mantém as partículas douradas; o sprite novo é violeta.
			await EfeitosCombate.projetil(self, origem, a.position + Vector2(0, -60), m.cor, 0.25 if lista.size() > 1 else 0.35)
		var poder := m.base + c.dados.poder_magico * m.multiplicador
		var dano := a.receber_dano(_calcular_dano_magico(poder, a))
		_som_dano(a, m.som_impacto)
		_numero_flutuante(a, str(dano), m.cor.lightened(0.3))
		if a.vivo and randf() < m.chance_queimadura:
			_queimar(a, m.queimadura_turnos, m.queimadura_dano)
		elif not a.vivo:
			derrotados.append(a)
	_atualizar_status()
	if lista.size() == 1:
		await _mensagem("%s lança %s em %s!" % [c.dados.nome, m.nome, lista[0].dados.nome])
	else:
		await _mensagem("%s lança %s em todos!" % [c.dados.nome, m.nome], 1.0)
	for a in derrotados:
		await _mensagem("%s foi derrotado!" % a.dados.nome, 0.6)


func _queimar(alvo: Combatente, turnos: int, dano: int) -> void:
	alvo.queimadura_turnos = turnos
	alvo.queimadura_dano = dano
	alvo.queue_redraw()
	_numero_flutuante(alvo, "QUEIMANDO", Color(1.0, 0.55, 0.3))


## Som de quem levou o golpe: bloqueio se estava defendendo; queda se foi derrotado.
func _som_dano(alvo: Combatente, som_impacto: String) -> void:
	Sons.tocar("bloqueio" if alvo.defendendo else som_impacto)
	if not alvo.vivo:
		Sons.tocar("derrotado")


func _calcular_dano(poder: float, alvo: Combatente) -> int:
	var base := poder - alvo.dados.defesa * 0.5
	return maxi(1, roundi(base * randf_range(0.9, 1.1)))


## Dano mágico: ignora a defesa física e usa a resistência mágica do alvo.
func _calcular_dano_magico(poder: float, alvo: Combatente) -> int:
	var base := poder - alvo.dados.resistencia_magica * 0.5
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
		var efeito_duplo := false
		if combo.nome == "Investida Dupla":
			# Um único efeito abrange o grupo inteiro, em vez de uma explosão por alvo.
			var esquerda := atingidos[0].position.x
			var direita := esquerda
			var base_y := atingidos[0].position.y
			for alvo in atingidos:
				esquerda = minf(esquerda, alvo.position.x)
				direita = maxf(direita, alvo.position.x)
				base_y = maxf(base_y, alvo.position.y)
			var centro := Vector2((esquerda + direita) * 0.5, base_y + 10.0)
			var efeito := EfeitosCombate.iniciar_sprite(self, EfeitosCombate.FOLHA_INVESTIDA, "efeito", centro, 255.0, 4.0 / 0.8)
			if efeito != null:
				efeito_duplo = true
				# O terceiro quadro é a explosão principal, agora em 0,8 s de animação.
				await get_tree().create_timer(2.0 / efeito.sprite_frames.get_animation_speed("efeito")).timeout
				EfeitosCombate.clarao(self, Color(0.65, 1.0, 0.55), 0.16)
		for alvo in atingidos:
			var dano := alvo.receber_dano(_calcular_dano(poder, alvo))
			_numero_flutuante(alvo, str(dano), Color.VIOLET)
			if not efeito_duplo:
				EfeitosCombate.explosao(self, alvo.position + Vector2(0, -60), Color(0.8, 0.5, 1.0))
			if not alvo.vivo:
				Sons.tocar("derrotado")
		_atualizar_status()
		await _mensagem("O combo atinge todos os inimigos!", 0.7)
		if combo.nome == "Investida Dupla" and encontro == "final" and not colapso_desbloqueado and not _vivos(inimigos).is_empty() and _buscar_monstro("Thyr") != null:
			colapso_desbloqueado = true
			await _mensagem("A Investida Dupla desestabilizou os inimigos! Colapso Magmático liberado para Thyr.", 1.2)
		for alvo in atingidos:
			if not alvo.vivo:
				await _mensagem("%s foi derrotado!" % alvo.dados.nome, 0.6)
		lbl_combo.text = ""


## Colapso é uma opção extra, não entra nas habilidades persistentes do personagem.
func _pode_colapso(c: Combatente) -> bool:
	return encontro == "final" and c.dados.nome == "Thyr" and c.vivo and colapso_desbloqueado and not colapso_usado


func _liberar_colapso(c: Combatente) -> void:
	colapso_carregando = false
	c.liberar_colapso_visual()
	lbl_combo.text = "COLAPSO MAGMÁTICO!"
	lbl_mensagem.text = "Thyr libera toda a energia acumulada!"
	Sons.tocar("onda_infernal")
	await c.tocar("habilidade")
	var atingidos := _vivos(inimigos)
	var centro := Vector2.ZERO
	var base_y := 0.0
	for alvo in atingidos:
		centro += alvo.position
		base_y = maxf(base_y, alvo.position.y)
	centro /= float(atingidos.size())
	centro.y = base_y + 10.0
	var efeito := FolhaSprites.criar("res://arte/efeitos/colapso_magmatico_sprites", 330.0)
	var duracoes := [0.35, 0.60, 0.20, 0.50, 0.45, 0.40]
	if efeito != null:
		efeito.position += centro
		efeito.z_index = 20
		efeito.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(efeito)
	# A explosão e o dano ocorrem no quarto quadro (índice 3).
	for i in duracoes.size():
		if efeito != null:
			FolhaSprites.posar(efeito, "efeito", i)
		if i == 3:
			Sons.tocar("colapso_explosao", 0.0, 0.0)
			EfeitosCombate.clarao(self, Color(1.0, 0.55, 0.3), 0.26)
			for alvo in atingidos:
				# Com o poder mágico 22 do Thyr: cerca de 70 no Líder e 45 nos demais (antes 100/65,
				# o que derrubava os lacaios de uma vez e encerrava o confronto final cedo demais).
				var poder := 30.0 + c.dados.poder_magico * 1.9 if alvo.dados.nome == "Líder" else 14.0 + c.dados.poder_magico * 1.45
				var dano := alvo.receber_dano(_calcular_dano_magico(poder, alvo))
				_som_dano(alvo, "impacto_forte")
				_numero_flutuante(alvo, str(dano), Color(1.0, 0.5, 0.2))
				if efeito == null:
					EfeitosCombate.explosao(self, alvo.position + Vector2(0, -55), Color(1.0, 0.4, 0.3))
			_atualizar_status()
		await get_tree().create_timer(duracoes[i]).timeout
	if efeito != null:
		efeito.queue_free()
	await _mensagem("O Colapso Magmático atingiu todos os inimigos!", 0.9)
	for alvo in atingidos:
		if not alvo.vivo:
			await _mensagem("%s foi derrotado!" % alvo.dados.nome, 0.6)
	lbl_combo.text = ""


## Dano por turno de veneno e de queimadura.
func _aplicar_veneno(c: Combatente) -> void:
	if c.veneno_turnos > 0:
		c.veneno_turnos -= 1
		await _dano_continuo(c, c.veneno_dano, "veneno", "do veneno", Color.GREEN_YELLOW)
	if c.vivo and c.queimadura_turnos > 0:
		c.queimadura_turnos -= 1
		await _dano_continuo(c, c.queimadura_dano, "magia_fogo", "da queimadura", Color(1.0, 0.55, 0.3))


func _dano_continuo(c: Combatente, quantidade: int, som: String, origem: String, cor: Color) -> void:
	var dano := c.receber_dano(quantidade, true)
	Sons.tocar(som)
	if not c.vivo:
		Sons.tocar("derrotado")
	_numero_flutuante(c, str(dano), cor)
	_atualizar_status()
	await _mensagem("%s sofre %d de dano %s." % [c.dados.nome, dano, origem], 0.7)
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
	lbl_mensagem.text = dados_encontro.vitoria if vitoria else "DERROTA... os monstros caíram."
	lbl_info.text = dados_encontro.info_vitoria if vitoria else "Pressione Z para tentar de novo (os monstros voltam com pelo menos metade do HP)."
	if vitoria:
		_registrar_vitoria()
	Sons.parar_musica(0.4)
	Sons.tocar("vitoria" if vitoria else "derrota", 0.0, 0.0)
	for c in (monstros if vitoria else inimigos):
		if c.vivo:
			c.liberar_colapso_visual()
			# Nas folhas dos mercenários (lacaio, arqueiro, líder) a linha "vitoria" é um
			# desenho deles caídos; quando os inimigos vencem, ficam de pé na pose parada.
			c.tocar("vitoria" if vitoria else "parado")
	if autoteste:
		var vidas := []
		for m in monstros:
			vidas.append("%s %d/%d" % [m.dados.nome, m.hp, m.hp_max])
		print("RESULTADO: %s em %d rodadas (%s) [%s]" % ["vitoria" if vitoria else "derrota", rodada, encontro, ", ".join(vidas)])
		if get_tree().has_meta("teste_fluxo"):
			# Teste do fluxo completo (testes/teste_fluxo.tscn): segue o jogo em vez de fechar
			await get_tree().create_timer(1.0).timeout
			if vitoria:
				_voltar_para_exploracao()
			else:
				_tentar_de_novo()
			return
		get_tree().quit()


## Derrota: recomeça o combate com a equipe recomposta (mínimo de 50% de HP), para o
## HP persistente nunca deixar o jogador preso numa luta impossível.
func _tentar_de_novo() -> void:
	if veio_da_exploracao:
		Progresso.recompor_para_nova_tentativa()
	get_tree().reload_current_scene()


## Vitória: grava no Progresso os itens usados, HP/SP/MP (scripts/comum/progresso.gd) e as moedas.
func _registrar_vitoria() -> void:
	for id: String in itens:
		var usados := Progresso.quantidade_de(id) - int(itens[id])
		if usados > 0:
			Progresso.remover_item(id, usados)
	if veio_da_exploracao:
		for m in monstros:
			Progresso.registrar_status_pos_combate(m.dados.nome, m.hp, m.hp_max, m.sp, m.dados.sp_max, m.mp, m.mp_max)
	var recompensa := int(dados_encontro.get("recompensa", 0))
	if recompensa > 0:
		Progresso.ganhar_dinheiro(recompensa)
		lbl_info.text = "+%d moedas.  %s" % [recompensa, lbl_info.text]


# ---------------------------------------------------------------- Menus

func _menu_principal() -> void:
	var total_itens := 0
	for id: String in itens:
		total_itens += int(itens[id])
	var itens_menu: Array[String] = ["Atacar", "Defender", "Especial", "Magia", "Item (x%d)" % total_itens, "Fugir"]
	var ids: Array[String] = ["atacar", "defender", "especial", "magia", "item", "fugir"]
	_abrir_menu(itens_menu, Estado.MENU_ACAO, ids)


func _abrir_menu(novas: Array[String], novo_estado: Estado, ids: Array[String] = []) -> void:
	opcoes = novas
	opcoes_ids = ids if not ids.is_empty() else novas
	indice = 0
	estado = novo_estado
	_desenhar_menu()


func _desenhar_menu() -> void:
	lbl_menu.text = ""
	_desenhar_botoes()
	_desenhar_equipe()
	_atualizar_info()


func _atualizar_info() -> void:
	match estado:
		Estado.MENU_ESPECIAL:
			if indice >= atual.dados.habilidades.size():
				lbl_info.text = "Colapso Magmático (uso único)\nCarrega agora e libera no próximo turno de Thyr, sem custo de SP."
				return
			var h: Habilidade = atual.dados.habilidades[indice]
			lbl_info.text = "%s  (%d SP)\n%s" % [h.nome, h.custo_sp, h.descricao]
			return
		Estado.MENU_MAGIA:
			var m: Magia = atual.dados.magias[indice]
			lbl_info.text = "%s  (%d MP)\n%s" % [m.nome, m.custo_mp, m.descricao]
			return
		Estado.MENU_ITEM:
			lbl_info.text = CatalogoItens.dados(opcoes_ids[indice]).get("descricao", "")
			return
	var dicas := {
		"atacar": "Ataque padrão baseado no ataque do personagem.",
		"defender": "Recebe metade do dano até o próximo turno.",
		"especial": "Habilidades especiais que custam SP.",
		"magia": "Magias aprendidas com pergaminhos. Gastam MP (MP %d/%d)." % [atual.mp, atual.mp_max],
		"item": "Usar uma poção ou éter da bolsa.",
		"fugir": "Tentar fugir do combate.",
	}
	lbl_info.text = dicas.get(opcoes_ids[indice], "")


func _confirmar_menu() -> void:
	match estado:
		Estado.MENU_ESPECIAL:
			if indice >= atual.dados.habilidades.size():
				if _pode_colapso(atual):
					Sons.tocar("menu_confirmar", 0.0, 0.0)
					_emitir({"tipo": "colapso"})
				return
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
		Estado.MENU_MAGIA:
			var m: Magia = atual.dados.magias[indice]
			if atual.mp < m.custo_mp:
				_erro("MP insuficiente para %s!" % m.nome)
				return
			Sons.tocar("menu_confirmar", 0.0, 0.0)
			acao_pendente = {"tipo": "magia", "magia": m}
			match m.alvo:
				Magia.Alvo.TODOS_INIMIGOS:
					_emitir(acao_pendente)
				Magia.Alvo.ALIADO:
					_escolher_alvo(_vivos(monstros))
				_:
					_escolher_alvo(_vivos(inimigos))
			return
		Estado.MENU_ITEM:
			Sons.tocar("menu_confirmar", 0.0, 0.0)
			acao_pendente = {"tipo": "item", "item": opcoes_ids[indice]}
			_escolher_alvo(_vivos(monstros))
			return

	match opcoes_ids[indice]:
		"atacar":
			Sons.tocar("menu_confirmar", 0.0, 0.0)
			acao_pendente = {"tipo": "atacar"}
			_escolher_alvo(_vivos(inimigos))
		"defender":
			Sons.tocar("menu_confirmar", 0.0, 0.0)
			_emitir({"tipo": "defender"})
		"especial":
			Sons.tocar("menu_confirmar", 0.0, 0.0)
			var nomes: Array[String] = []
			for h in atual.dados.habilidades:
				nomes.append("%s (%d SP)" % [h.nome, h.custo_sp])
			if _pode_colapso(atual):
				nomes.append("Colapso Magmático (1x)")
			_abrir_menu(nomes, Estado.MENU_ESPECIAL)
		"magia":
			if atual.dados.magias.is_empty():
				_erro("%s ainda não conhece magias. Procure pergaminhos!" % atual.dados.nome)
				return
			Sons.tocar("menu_confirmar", 0.0, 0.0)
			var nomes: Array[String] = []
			for m in atual.dados.magias:
				nomes.append("%s (%d MP)" % [m.nome, m.custo_mp])
			_abrir_menu(nomes, Estado.MENU_MAGIA)
		"item":
			var nomes: Array[String] = []
			var ids: Array[String] = []
			for id: String in itens:
				if int(itens[id]) > 0:
					nomes.append("%s x%d" % [CatalogoItens.nome(id), int(itens[id])])
					ids.append(id)
			if ids.is_empty():
				_erro("Não há itens na bolsa!")
				return
			Sons.tocar("menu_confirmar", 0.0, 0.0)
			_abrir_menu(nomes, Estado.MENU_ITEM, ids)
		"fugir":
			# Fugir ainda não é permitido em nenhum encontro: esse caso toca só o som de erro
			if batalha_chefe:
				_erro("Não é possível fugir de uma batalha contra chefe!")
			elif encontro == "resgate":
				_erro("Não é possível fugir durante o resgate!")
			else:
				_erro("Os invasores bloqueiam a saída!")


func _erro(texto: String) -> void:
	lbl_info.text = texto
	Sons.tocar("menu_erro", 0.0, 0.0)


func _escolher_alvo(lista: Array[Combatente]) -> void:
	alvos = lista
	indice_alvo = 0
	estado = Estado.ESCOLHER_ALVO
	lbl_menu.text = "ESCOLHA O ALVO\n\n← → ou ↑ ↓   trocar\nZ   confirmar\nX   voltar"
	_desenhar_botoes()
	_marcar_alvo()


func _marcar_alvo() -> void:
	for c in monstros + inimigos:
		c.selecionado = false
	var alvo := alvos[indice_alvo]
	alvo.selecionado = true
	lbl_info.text = "%s\nHP %d/%d" % [alvo.dados.nome, alvo.hp, alvo.hp_max]
	if alvo.mp_max > 0:
		lbl_info.text += "   MP %d/%d" % [alvo.mp, alvo.mp_max]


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
	_desenhar_botoes()
	_desenhar_equipe()
	acao_escolhida.emit(acao)


func _unhandled_input(event: InputEvent) -> void:
	if fim:
		if event.is_action_pressed("confirmar"):
			Sons.tocar("menu_confirmar", 0.0, 0.0)
			if vitoria_obtida:
				_voltar_para_exploracao()
			else:
				_tentar_de_novo()
		return

	match estado:
		Estado.MENU_ACAO, Estado.MENU_ESPECIAL, Estado.MENU_MAGIA, Estado.MENU_ITEM:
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
			elif event.is_action_pressed("voltar") and estado != Estado.MENU_ACAO:
				get_viewport().set_input_as_handled()     # Esc aqui não abre a pausa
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
				get_viewport().set_input_as_handled()
				Sons.tocar("menu_voltar", 0.0, 0.0)
				_limpar_selecao()
				_menu_principal()


## Consultado pelo autoload Pausa: nos submenus e na escolha de alvo, Esc é "voltar".
func pode_pausar() -> bool:
	return fim or estado in [Estado.AGUARDANDO, Estado.MENU_ACAO]


## Registra a vitória antes de retornar à exploração.
## A SceneTree permanece viva durante as trocas de cena.
func _voltar_para_exploracao() -> void:
	var marca: String = dados_encontro.marca
	if encontro == "resgate":
		# A Fase 1.1 guarda o progresso nos metadados da SceneTree (como antes)
		get_tree().set_meta(marca, true)
	else:
		Progresso.marcar(marca)
	get_tree().remove_meta("encontro")
	get_tree().change_scene_to_file(dados_encontro.retorno)


# ---------------------------------------------------------------- Montagem

func _criar_combatentes() -> void:
	# A equipe é a do Progresso: Spike sozinho no resgate, Gordot a partir da Fase 1.2
	# e Thyr a partir da Fase 1.4. Aberto direto (testes), usa a equipe padrão do encontro.
	var nomes: Array = Progresso.equipe if veio_da_exploracao else dados_encontro.equipe_padrao
	var dados_monstros: Array[DadosUnidade] = []
	for nome: String in nomes:
		var d := Progresso.dados_personagem(nome) if veio_da_exploracao else BancoDados.monstro(nome)
		if d == null:
			continue
		if not veio_da_exploracao:
			# Teste direto: monstros com as magias inatas e as dos pergaminhos da masmorra
			for m in BancoDados.magias_inatas(nome):
				d.magias.append(BancoDados.magia(m))
			if encontro == "final":
				for m in ["Estilhaço de Cristal", "Luz Restauradora", "Tempestade Arcana"]:
					d.magias.append(BancoDados.magia(m))
		dados_monstros.append(d)
	var dados_inimigos: Array[DadosUnidade] = []
	dados_inimigos.assign(dados_encontro.inimigos)

	for i in dados_monstros.size():
		var c := _novo_combatente(dados_monstros[i], POS_MONSTROS[i % POS_MONSTROS.size()])
		if veio_da_exploracao:
			# Status persistentes: cada combate começa como o anterior terminou
			c.hp = Progresso.hp_de(c.dados.nome)
			c.sp = Progresso.sp_de(c.dados.nome)
			c.mp = Progresso.mp_de(c.dados.nome)
			c.queue_redraw()
		monstros.append(c)
	var posicoes: Array = dados_encontro.posicoes
	for i in dados_inimigos.size():
		inimigos.append(_novo_combatente(dados_inimigos[i], posicoes[i % posicoes.size()]))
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


func _montar_fundo() -> void:
	var caminho := Encontros.caminho_cenario(dados_encontro.cenario)

	if ResourceLoader.exists(caminho):
		var fundo := Sprite2D.new()
		fundo.texture = load(caminho)
		fundo.centered = false
		# Cenários provisórios usam a mesma tinta da exploração
		if dados_encontro.cenario != "sala_resgate":
			fundo.modulate = Cenarios.tinta(dados_encontro.cenario)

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

	# Painel inferior: pedra e ouro, como o inventário e a pausa
	var painel := EstiloUI.painel(camada, Vector2(8, 530), Vector2(1264, 182))
	ui_equipe = Control.new()
	ui_equipe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	painel.add_child(ui_equipe)
	ui_opcoes = Control.new()
	ui_opcoes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	painel.add_child(ui_opcoes)
	# Quadro de informação (descrição da ação, alvo escolhido, recompensa)
	var quadro_info := EstiloUI.quadro(painel, Vector2(810, 14), Vector2(438, 154))
	lbl_info = _label(quadro_info, Vector2(14, 10), Vector2(410, 134), 17)
	lbl_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_info.add_theme_color_override("font_color", EstiloUI.PERGAMINHO)
	# Texto livre do meio (escolha de alvo, avisos); os botões ficam em ui_opcoes
	lbl_menu = _label(painel, Vector2(510, 16), Vector2(290, 150), 16)
	lbl_menu.add_theme_color_override("font_color", EstiloUI.TEXTO)
	lbl_status = _label(painel, Vector2.ZERO, Vector2.ZERO, 1)
	lbl_status.hide()

	# Topo: de quem é a vez e a rodada
	ui_turno = Panel.new()
	ui_turno.position = Vector2(16, 14)
	ui_turno.size = Vector2(300, 44)
	ui_turno.add_theme_stylebox_override("panel", EstiloUI.caixa(Color(EstiloUI.PEDRA, 0.88), EstiloUI.BRONZE, 2, 3))
	camada.add_child(ui_turno)
	lbl_turno = _label(ui_turno, Vector2(14, 0), Vector2(200, 44), 20)
	lbl_turno.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl_turno.add_theme_color_override("font_color", EstiloUI.OURO)
	lbl_rodada = _label(ui_turno, Vector2(180, 0), Vector2(108, 44), 15)
	lbl_rodada.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl_rodada.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl_rodada.add_theme_color_override("font_color", EstiloUI.APAGADO)

	# Mensagens da batalha e anúncios de combo: texto com fundo de pedra (AvisoTexto)
	lbl_mensagem = AvisoTexto.new()
	lbl_mensagem.position = Vector2(0, 74)
	lbl_mensagem.size = Vector2(1280, 40)
	lbl_mensagem.add_theme_font_size_override("font_size", 21)
	camada.add_child(lbl_mensagem)
	lbl_combo = AvisoTexto.new()
	lbl_combo.cor_borda = Color(0.85, 0.6, 1.0)
	lbl_combo.margem = Vector2(28, 8)
	lbl_combo.position = Vector2(0, 132)
	lbl_combo.size = Vector2(1280, 50)
	lbl_combo.add_theme_font_size_override("font_size", 30)
	lbl_combo.add_theme_color_override("font_color", Color(0.9, 0.7, 1.0))
	lbl_combo.add_theme_constant_override("outline_size", 7)
	camada.add_child(lbl_combo)


## Cartões da equipe no painel: retrato, nome e barras de HP, SP e MP. O monstro da vez brilha.
func _desenhar_equipe() -> void:
	if ui_equipe == null:
		return
	# Tira da tela agora e apaga depois: o botão sob o mouse pode estar no meio
	# do próprio sinal (mouse_entered), e apagá-lo na hora fechava o jogo.
	for filho in ui_equipe.get_children():
		ui_equipe.remove_child(filho)
		filho.queue_free()
	for i in monstros.size():
		var m := monstros[i]
		var da_vez := m == atual and estado != Estado.AGUARDANDO
		var cartao := EstiloUI.quadro(ui_equipe, Vector2(14, 12 + i * 54), Vector2(480, 50), da_vez)
		if not m.vivo:
			cartao.modulate = Color(1, 1, 1, 0.45)
		EstiloUI.espaco_item(cartao, Vector2(4, 3), 44, CaixaDialogo.retrato(m.dados.nome))
		EstiloUI.rotulo(cartao, m.dados.nome.to_upper(), Vector2(56, 0), Vector2(90, 50), 16,
			EstiloUI.OURO if da_vez else EstiloUI.TEXTO, 3)
		var barras := [["HP", m.hp, m.hp_max, EstiloUI.VIDA], ["SP", m.sp, m.dados.sp_max, Color(0.95, 0.75, 0.3)],
			["MP", m.mp, m.mp_max, EstiloUI.MANA]]
		for k in barras.size():
			var b: Array = barras[k]
			var x := 146.0 + k * 110.0
			var baixo: bool = b[0] == "HP" and b[1] <= b[2] * 0.3
			EstiloUI.rotulo(cartao, "%s %d/%d" % [b[0], b[1], b[2]], Vector2(x, 4), Vector2(104, 20), 12,
				EstiloUI.PENALIDADE if baixo else EstiloUI.APAGADO, 2)
			EstiloUI.barra(cartao, Vector2(x, 28), 98, float(b[1]), float(b[2]), b[3], 9)


## Botões das ações (Atacar, Especial...) no meio do painel.
func _desenhar_botoes() -> void:
	if ui_opcoes == null:
		return
	# Tira da tela agora e apaga depois: o botão sob o mouse pode estar no meio
	# do próprio sinal (mouse_entered), e apagá-lo na hora fechava o jogo.
	for filho in ui_opcoes.get_children():
		ui_opcoes.remove_child(filho)
		filho.queue_free()
	if estado in [Estado.AGUARDANDO, Estado.ESCOLHER_ALVO]:
		return
	var altura := 24.0 if opcoes.size() > 5 else 28.0
	for i in opcoes.size():
		var escolhida := i == indice
		var botao := EstiloUI.quadro(ui_opcoes, Vector2(506, 12 + i * (altura + 2)), Vector2(290, altura), escolhida)
		EstiloUI.rotulo(botao, opcoes[i], Vector2(26, 0), Vector2(258, altura), 15,
			EstiloUI.OURO if escolhida else EstiloUI.TEXTO, 3)
		if escolhida:
			botao.add_child(EstiloUI.losango(Vector2(13, altura / 2.0), 7, EstiloUI.CRISTAL))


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
		texto += "%-7s HP %d/%d  SP %d/%d  MP %d/%d\n" % [m.dados.nome.to_upper(), m.hp, m.hp_max, m.sp, m.dados.sp_max, m.mp, m.mp_max]
	texto += "\nRodada %d" % rodada
	lbl_status.text = texto
	if lbl_rodada:
		lbl_rodada.text = "RODADA %d" % rodada
	_desenhar_equipe()
	for c in monstros + inimigos:
		c.queue_redraw()


func _atualizar_dica_combo() -> void:
	lbl_combo.text = ""
	if _pode_colapso(atual):
		lbl_combo.text = "COLAPSO MAGMÁTICO DISPONÍVEL!"
		return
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


func _mais_ferido(lista: Array[Combatente]) -> Combatente:
	var vivos := _vivos(lista)
	var escolhido: Combatente = vivos[0]
	for c in vivos:
		if float(c.hp) / c.hp_max < float(escolhido.hp) / escolhido.hp_max:
			escolhido = c
	return escolhido


func _buscar_monstro(nome: String) -> Combatente:
	for m in monstros:
		if m.dados.nome == nome and m.vivo:
			return m
	return null


## Usado só no --autoteste: Spike prepara o combo e Gordot (ou Thyr) o completa.
## Thyr usa a Onda Infernal; quem tem Luz Restauradora cura um aliado muito ferido.
func _acao_automatica(c: Combatente) -> Dictionary:
	var alvo: Combatente = _vivos(inimigos)[0]
	# --so-ataque: simula um jogador que só usa o ataque básico (pior caso do balanceamento)
	if "--so-ataque" in OS.get_cmdline_user_args():
		return {"tipo": "atacar", "alvo": alvo}
	if _pode_colapso(c):
		return {"tipo": "colapso"}
	# No teste final, deixa Spike e Gordot completarem a Investida Dupla antes
	# de consumir a preparação de Spike com o combo Inferno Esmeralda.
	if encontro == "final" and c.dados.nome == "Thyr" and not colapso_desbloqueado:
		var gordot := _buscar_monstro("Gordot")
		if gordot != null and gordot.sp >= 10:
			return {"tipo": "atacar", "alvo": alvo}
	var ferido := _mais_ferido(monstros)
	for m in c.dados.magias:
		if m.cura and c.mp >= m.custo_mp and ferido.hp < ferido.hp_max * 0.35:
			return {"tipo": "magia", "magia": m, "alvo": ferido}
	var preferida := "Impacto Colossal"
	if c.dados.nome == "Spike":
		preferida = "Investida Esmeralda"
	elif c.dados.nome == "Thyr":
		preferida = "Onda Infernal"
	for h in c.dados.habilidades:
		if h.nome == preferida and c.sp >= h.custo_sp:
			return {"tipo": "habilidade", "habilidade": h, "alvo": alvo}
	for m in c.dados.magias:
		if not m.cura and c.mp >= m.custo_mp and c.dados.poder_magico >= 15:
			return {"tipo": "magia", "magia": m, "alvo": alvo}
	return {"tipo": "atacar", "alvo": alvo}
