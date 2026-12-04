class_name BancoDados
extends RefCounted
## Valores do protótipo. Mudem os números aqui para balancear o combate.
##
## Sprites: se existir um PNG no caminho indicado em _textura(...), ele é usado
## no lugar do retângulo colorido. O PNG precisa ter FUNDO TRANSPARENTE.


## Réptil veloz com cimitarra (GDD: grande velocidade, tende a agir primeiro).
static func spike() -> DadosUnidade:
	var d := _unidade("Spike", true, 120, 40, 20, 6, 14, Color(0.3, 0.5, 0.35), Vector2(150, 150))
	d.sempre_primeiro = true
	_magico(d, 15, 8, 5)
	d.textura = _textura("res://arte/personagens/monstros/spike.png")
	d.animacoes = "res://arte/personagens/monstros/spike_sprites"
	d.som_ataque = "ataque_cimitarra"
	var investida := _habilidade("Investida Esmeralda", 8, 1.5, "Investida rápida com a cimitarra. Prepara o combo com Gordot.")
	investida.som = "investida_esmeralda"
	d.habilidades.assign([investida])
	return d


## Ogro roxo e tanque (GDD: possui vida adicional).
static func gordot() -> DadosUnidade:
	var d := _unidade("Gordot", true, 160, 30, 16, 10, 4, Color(0.55, 0.35, 0.65), Vector2(160, 160))
	d.bonus_vida = 0.2
	_magico(d, 12, 6, 7)
	d.textura = _textura("res://arte/personagens/monstros/gordot.png")
	d.animacoes = "res://arte/personagens/monstros/gordot_sprites"
	d.som_ataque = "ataque_tronco"
	var impacto := _habilidade("Impacto Colossal", 10, 1.7, "Golpe pesado com o tronco. Atrai os ataques inimigos por 2 turnos e reduz o dano recebido em 30%. Completa o combo iniciado por Spike.")
	impacto.provocar_turnos = 2
	# Som da habilidade de tronco do Gordot criado pelo Vitor (antes chamada Investida Relâmpago)
	impacto.som = "investida_relampago"
	d.habilidades.assign([impacto])
	return d


## Golem de armadura vazia (GDD: especialidade em magia, Onda Infernal em área).
## Atributos provisórios: mais frágil fisicamente que Spike e Gordot, mas com muito MP
## e poder mágico. Velocidade entre os dois, para poder fechar combos com o Spike.
static func thyr() -> DadosUnidade:
	var d := _unidade("Thyr", true, 105, 30, 14, 6, 7, Color(0.45, 0.25, 0.3), Vector2(150, 150))
	_magico(d, 45, 22, 10)
	d.textura = _textura("res://arte/personagens/monstros/thyr.png")
	d.animacoes = "res://arte/personagens/monstros/thyr_sprites"
	d.som_ataque = "ataque_espada"
	var onda := _habilidade("Onda Infernal", 12, 1.1, "Crava a garra flamejante no chão: onda de fogo roxo-alaranjado em TODOS os inimigos (dano mágico). Pode queimar.", true)
	onda.magica = true
	onda.chance_queimadura = 0.4
	onda.queimadura_turnos = 3
	onda.queimadura_dano = 6
	onda.cor_efeito = Color(0.95, 0.4, 0.75)
	onda.som = "onda_infernal"
	d.habilidades.assign([onda])
	return d


## Monstro jogável pelo nome (usado pelo Progresso para montar a equipe).
static func monstro(nome: String) -> DadosUnidade:
	match nome:
		"Spike":
			return spike()
		"Gordot":
			return gordot()
		"Thyr":
			return thyr()
	push_warning("BancoDados: monstro desconhecido '%s'" % nome)
	return null


## Magias que o monstro já sabe ao entrar na equipe (as outras vêm dos pergaminhos).
static func magias_inatas(nome: String) -> Array[String]:
	var lista: Array[String] = []
	if nome == "Thyr":
		lista.append("Chama Fátua")
	return lista


static func mercenario_lacaio(numero: int) -> DadosUnidade:
	var d := _unidade("Lacaio %d" % numero, false, 45, 0, 18, 4, 8, Color(0.6, 0.45, 0.3), Vector2(55, 100))
	d.textura = _textura("res://arte/inimigos/mercenario.png")
	d.animacoes = "res://arte/inimigos/mercenario_sprites"
	d.tamanho = Vector2(150, 140)
	d.espelhar = true
	return d

static func mercenario_arqueiro() -> DadosUnidade:
	var d := _unidade("Arqueiro", false, 35, 0, 21, 2, 10, Color(0.6, 0.45, 0.3), Vector2(150, 140))
	d.textura = _textura("res://arte/inimigos/mercenario_arqueiro.png")
	d.animacoes = "res://arte/inimigos/mercenario_arqueiro_sprites"
	d.espelhar = true
	return d

## Fase 1.3: mago mercenário saqueando a biblioteca. Frágil, mas com magias.
## Sprite provisório: o lacaio tingido de roxo até existir arte/inimigos/mercenario_mago_sprites.
static func mercenario_mago(numero: int) -> DadosUnidade:
	var d := _unidade("Mago %d" % numero, false, 100, 0, 10, 3, 9, Color(0.45, 0.3, 0.65), Vector2(150, 140))
	_magico(d, 40, 21, 8)
	d.espelhar = true
	var definitivo := "res://arte/inimigos/mercenario_mago_sprites"
	if ResourceLoader.exists(definitivo + ".png"):
		d.animacoes = definitivo
	else:
		d.animacoes = "res://arte/inimigos/mercenario_sprites"
		d.tinta = Color(0.72, 0.55, 1.0)
	d.textura = _textura("res://arte/inimigos/mercenario_mago.png")
	d.magias.assign([magia("Raio Arcano"), magia("Chuva de Faíscas")])
	return d


static func mercenario_lider() -> DadosUnidade:
	var d := _unidade("Líder", false, 190, 0, 30, 8, 6, Color(0.55, 0.58, 0.65), Vector2(80, 125))
	d.nivel = 2
	# Provisório: ainda não há sprite do líder (maça de duas mãos); usa o mercenário maior
	d.textura = _textura("res://arte/inimigos/mercenario_chefe.png")
	d.animacoes = "res://arte/inimigos/mercenario_chefe_sprites"
	d.tamanho = Vector2(170, 175)
	d.espelhar = true
	var maca := _habilidade("Golpe de Maça", 0, 1.6, "Golpe pesado com a maça de duas mãos.")
	maca.som = "golpe_maca"
	d.habilidades.assign([maca])
	return d


# ---------------------------------------------------------------- Magias
# Dano = base + poder mágico x multiplicador - resistência mágica do alvo x 0,5

static func magia(nome: String) -> Magia:
	var m := Magia.new()
	m.nome = nome
	match nome:
		"Chama Fátua":
			# Magia inata do Thyr
			_dados_magia(m, 6, 8, 0.8, Magia.Alvo.INIMIGO, Color(1.0, 0.45, 0.7), "magia_fogo",
				"Chama fantasma da garra do Thyr. Pode queimar.")
			m.chance_queimadura = 0.3
			m.queimadura_turnos = 2
			m.queimadura_dano = 5
		"Estilhaço de Cristal":
			_dados_magia(m, 7, 14, 1.0, Magia.Alvo.INIMIGO, Color(0.45, 0.9, 1.0), "magia_cristal",
				"Lança lascas de cristal do Abismo em um inimigo.")
		"Luz Restauradora":
			_dados_magia(m, 9, 28, 1.0, Magia.Alvo.ALIADO, Color(0.55, 1.0, 0.55), "magia_cura",
				"Recupera HP de um aliado.")
			m.cura = true
			m.animacao = "item"
		"Tempestade Arcana":
			_dados_magia(m, 14, 6, 0.7, Magia.Alvo.TODOS_INIMIGOS, Color(0.75, 0.45, 1.0), "magia_arcana",
				"Descargas violetas atingem todos os inimigos.")
		# Magias dos magos mercenários
		"Raio Arcano":
			_dados_magia(m, 6, 6, 1.0, Magia.Alvo.INIMIGO, Color(0.7, 0.5, 1.0), "magia_arcana",
				"Raio de energia arcana.")
		"Chuva de Faíscas":
			_dados_magia(m, 12, 3, 0.55, Magia.Alvo.TODOS_INIMIGOS, Color(1.0, 0.8, 0.4), "magia_fogo",
				"Faíscas caem sobre todos os monstros.")
		_:
			push_warning("BancoDados: magia desconhecida '%s'" % nome)
			return null
	return m


static func _dados_magia(m: Magia, custo: int, base: int, mult: float, alvo: Magia.Alvo, cor: Color, som: String, descricao: String) -> void:
	m.custo_mp = custo
	m.base = base
	m.multiplicador = mult
	m.alvo = alvo
	m.cor = cor
	m.som = som
	m.descricao = descricao


static func _magico(d: DadosUnidade, mp: int, poder: int, resistencia: int) -> void:
	d.mp_max = mp
	d.poder_magico = poder
	d.resistencia_magica = resistencia


static func combos() -> Array[Combo]:
	var c := Combo.new()
	c.nome = "Investida Dupla"
	c.primeiro_unidade = "Spike"
	c.primeiro_habilidade = "Investida Esmeralda"
	c.segundo_unidade = "Gordot"
	c.segundo_habilidade = "Impacto Colossal"
	c.multiplicador = 0.8
	# Combo elemental com o Thyr (GDD: Onda Infernal "permite combinações elementais").
	# Investida Esmeralda do Spike seguida da Onda Infernal do Thyr na mesma rodada.
	var inferno := Combo.new()
	inferno.nome = "Inferno Esmeralda"
	inferno.primeiro_unidade = "Spike"
	inferno.primeiro_habilidade = "Investida Esmeralda"
	inferno.segundo_unidade = "Thyr"
	inferno.segundo_habilidade = "Onda Infernal"
	inferno.multiplicador = 0.7
	var lista: Array[Combo] = [c, inferno]
	return lista


static func _unidade(nome: String, eh_monstro: bool, hp: int, sp: int, atk: int, def: int, vel: int, cor: Color, tamanho: Vector2) -> DadosUnidade:
	var d := DadosUnidade.new()
	d.nome = nome
	d.eh_monstro = eh_monstro
	d.hp_max = hp
	d.sp_max = sp
	d.ataque = atk
	d.defesa = def
	d.velocidade = vel
	d.cor = cor
	d.tamanho = tamanho
	return d


static func _habilidade(nome: String, custo: int, mult: float, descricao: String, todos := false, veneno_turnos := 0, veneno_dano := 0) -> Habilidade:
	var h := Habilidade.new()
	h.nome = nome
	h.custo_sp = custo
	h.multiplicador = mult
	h.descricao = descricao
	h.alvo_todos = todos
	h.veneno_turnos = veneno_turnos
	h.veneno_dano = veneno_dano
	return h


static func _textura(caminho: String) -> Texture2D:
	if ResourceLoader.exists(caminho):
		return load(caminho)
	return null
