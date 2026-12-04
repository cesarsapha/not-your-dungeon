class_name MenuEquipe
extends CanvasLayer
## Menu da equipe na exploração (tecla C ou Tab): atributos, equipamentos, magias e bolsa.
## Tudo fica gravado no Progresso, então vale para os próximos combates.
##
## Controles: setas/WASD navegam (esquerda/direita trocam a aba), Z confirma, X volta ou fecha.
## Bolsa: Z numa poção/éter usa o item fora do combate; Z num pergaminho escolhe quem aprende a
## magia (cada pergaminho ensina um único monstro). Itens-chave (picareta) só ficam guardados.
##
## Visual (scripts/menu/estilo_ui.gd): moldura de pedra e ouro, cartões dos monstros com
## retrato e barras, o monstro escolhido animado sobre um pedestal de cristal, espaços de
## equipamento com ícones e comparação de atributos antes de equipar.
## A interface é refeita a cada mudança (_desenhar); só o monstro animado é mantido.

signal fechou

const ABAS := ["Equipe", "Equipamentos", "Magias", "Bolsa"]

enum Nivel { PERSONAGEM, ESPACO, ESCOLHA }

## Folhas de animação dos monstros (vitrine da aba Equipe).
const FOLHAS := {
	"Spike": "res://arte/personagens/monstros/spike_sprites",
	"Gordot": "res://arte/personagens/monstros/gordot_sprites",
	"Thyr": "res://arte/personagens/monstros/thyr_sprites",
}

## Atributos mostrados nas fichas: [chave do bônus, sigla, nome].
const ATRIBUTOS := [
	["hp", "HP", "Vida"], ["ataque", "ATQ", "Ataque"],
	["sp", "SP", "Especial"], ["defesa", "DEF", "Defesa"],
	["mp", "MP", "Mana"], ["velocidade", "VEL", "Velocidade"],
	["magia", "MAG", "Poder mágico"], ["resistencia", "RES", "Resistência"],
]

const POS_PAINEL := Vector2(60, 34)
const TAMANHO_PAINEL := Vector2(1160, 652)
const LINHAS_VISIVEIS := 8

var aba := 0
var nivel := Nivel.PERSONAGEM
var i_personagem := 0
var i_espaco := 0
var i_escolha := 0
## Monstro escolhido para usar um item da bolsa.
var i_alvo := 0
## Opções da lista de escolha (ids de itens, "" = remover; ou nomes de magias).
var escolhas: Array[String] = []
## Aviso curto no rodapé (ex.: limite de magias); some na próxima ação.
var aviso := ""

var painel: Panel
## Tudo o que é redesenhado fica aqui dentro.
var conteudo: Control
## Monstro animado da aba Equipe (fora do "conteudo" para a animação não reiniciar).
var vitrine: Node2D
var nome_vitrine := ""


func _ready() -> void:
	layer = 20
	EstiloUI.fundo_escuro(self, 0.62)
	painel = EstiloUI.painel(self, POS_PAINEL, TAMANHO_PAINEL)
	vitrine = Node2D.new()
	vitrine.z_index = 1
	painel.add_child(vitrine)
	conteudo = Control.new()
	conteudo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	painel.add_child(conteudo)
	# Entrada suave
	painel.modulate.a = 0.0
	painel.position.y += 14
	var t := create_tween().set_parallel(true)
	t.tween_property(painel, "modulate:a", 1.0, 0.15)
	t.tween_property(painel, "position:y", POS_PAINEL.y, 0.15)
	_desenhar()


func _personagem() -> String:
	return Progresso.equipe[i_personagem]


# ---------------------------------------------------------------- Desenho

func _desenhar() -> void:
	# Tira da tela agora e apaga depois: o botão sob o mouse pode estar no meio
	# do próprio sinal (mouse_entered), e apagá-lo na hora fechava o jogo.
	for filho in conteudo.get_children():
		conteudo.remove_child(filho)
		filho.queue_free()
	_cabecalho()
	match aba:
		0:
			_cartoes_equipe(true)
			_ficha_personagem(_personagem())
		1:
			_cartoes_equipe(nivel == Nivel.PERSONAGEM)
			_desenhar_equipamentos()
		2:
			_cartoes_equipe(nivel == Nivel.PERSONAGEM)
			_desenhar_magias()
		3:
			_desenhar_bolsa()
	_atualizar_vitrine()
	_rodape()


func _cabecalho() -> void:
	var x := 28.0
	for i in ABAS.size():
		var ativa := i == aba
		var guia := EstiloUI.quadro(conteudo, Vector2(x, 20), Vector2(176, 42), ativa)
		EstiloUI.rotulo(guia, ABAS[i].to_upper(), Vector2.ZERO, guia.size, 18,
			EstiloUI.OURO if ativa else EstiloUI.APAGADO, 4, HORIZONTAL_ALIGNMENT_CENTER)
		if ativa:
			conteudo.add_child(EstiloUI.losango(Vector2(x + 88, 66), 8, EstiloUI.CRISTAL))
		x += 186
	# Moedas
	var caixa := EstiloUI.quadro(conteudo, Vector2(TAMANHO_PAINEL.x - 198, 20), Vector2(170, 42))
	EstiloUI.icone(caixa, CatalogoItens.icone("moeda"), Vector2(8, 3), 36)
	EstiloUI.rotulo(caixa, str(Progresso.dinheiro), Vector2(44, 0), Vector2(116, 42), 22,
		EstiloUI.OURO, 4, HORIZONTAL_ALIGNMENT_RIGHT)
	EstiloUI.divisoria(conteudo, Vector2(24, 78), TAMANHO_PAINEL.x - 48)


## Coluna da esquerda: um cartão por monstro, com retrato, HP, SP e MP.
func _cartoes_equipe(ativo: bool) -> void:
	for i in Progresso.equipe.size():
		var nome: String = Progresso.equipe[i]
		var d := Progresso.dados_personagem(nome)
		var escolhido := i == i_personagem
		var cartao := EstiloUI.quadro(conteudo, Vector2(28, 96 + i * 112), Vector2(290, 102), escolhido and ativo)
		if escolhido and not ativo:
			cartao.add_theme_stylebox_override("panel", EstiloUI.caixa(Color(EstiloUI.PEDRA_CLARA, 0.9), Color(EstiloUI.OURO, 0.45), 2, 3))
		EstiloUI.espaco_item(cartao, Vector2(10, 12), 78, CaixaDialogo.retrato(nome))
		EstiloUI.rotulo(cartao, nome.to_upper(), Vector2(100, 4), Vector2(180, 28), 21,
			EstiloUI.OURO if escolhido else EstiloUI.TEXTO)
		var hp_max := _hp(d)
		var hp := Progresso.hp_de(nome)
		# Três linhas: HP, SP e MP
		var linhas := [
			["HP", hp, hp_max, EstiloUI.VIDA],
			["SP", Progresso.sp_de(nome), d.sp_max, EstiloUI.ESPECIAL],
			["MP", Progresso.mp_de(nome), d.mp_max, EstiloUI.MANA],
		]
		for j in linhas.size():
			var l: Array = linhas[j]
			var y := 32.0 + j * 22.0
			EstiloUI.rotulo(cartao, l[0], Vector2(100, y), Vector2(30, 20), 13, EstiloUI.APAGADO, 2)
			EstiloUI.barra(cartao, Vector2(130, y + 7), 96, l[1], l[2], l[3])
			var baixo: bool = j == 0 and l[1] <= l[2] * 0.3
			EstiloUI.rotulo(cartao, "%d/%d" % [l[1], l[2]], Vector2(222, y), Vector2(62, 20), 13,
				EstiloUI.PENALIDADE if baixo else EstiloUI.TEXTO, 2, HORIZONTAL_ALIGNMENT_RIGHT)


func _hp(d: DadosUnidade) -> int:
	return roundi(d.hp_max * (1.0 + d.bonus_vida))


## Valor de um atributo da ficha (com equipamentos).
func _valor(d: DadosUnidade, chave: String) -> int:
	match chave:
		"hp": return _hp(d)
		"sp": return d.sp_max
		"mp": return d.mp_max
		"ataque": return d.ataque
		"defesa": return d.defesa
		"velocidade": return d.velocidade
		"magia": return d.poder_magico
		"resistencia": return d.resistencia_magica
	return 0


## Quadro de atributos em duas colunas; o bônus dos equipamentos aparece em verde.
func _quadro_atributos(nome: String, pos: Vector2, largura: float) -> float:
	var d := Progresso.dados_personagem(nome)
	var bonus := Progresso.bonus_total(nome)
	EstiloUI.rotulo(conteudo, "ATRIBUTOS", pos, Vector2(largura, 24), 15, EstiloUI.BRONZE, 3)
	var coluna := (largura - 12) / 2.0
	for i in ATRIBUTOS.size():
		var a: Array = ATRIBUTOS[i]
		var p := pos + Vector2((i % 2) * (coluna + 12), 28 + (i / 2) * 36)
		var fundo := EstiloUI.quadro(conteudo, p, Vector2(coluna, 32))
		EstiloUI.rotulo(fundo, a[1], Vector2(10, 0), Vector2(44, 32), 15, EstiloUI.OURO, 3)
		EstiloUI.rotulo(fundo, a[2], Vector2(54, 0), Vector2(coluna - 60, 32), 13, EstiloUI.APAGADO, 2)
		var extra := int(bonus.get(a[0], 0))
		EstiloUI.rotulo(fundo, str(_valor(d, a[0])), Vector2(0, 0), Vector2(coluna - (48 if extra else 10), 32), 18,
			EstiloUI.TEXTO, 3, HORIZONTAL_ALIGNMENT_RIGHT)
		if extra:
			EstiloUI.rotulo(fundo, "%+d" % extra, Vector2(coluna - 46, 0), Vector2(40, 32), 14,
				EstiloUI.BONUS, 3, HORIZONTAL_ALIGNMENT_RIGHT)
	return pos.y + 28 + 4 * 36


# ---------------------------------------------------------------- Aba Equipe

func _ficha_personagem(nome: String) -> void:
	var d := Progresso.dados_personagem(nome)
	# Pedestal do monstro (a vitrine animada fica por cima)
	var palco := EstiloUI.quadro(conteudo, Vector2(336, 96), Vector2(300, 480))
	EstiloUI.aura(palco, Vector2(150, 330), 140, Color(EstiloUI.CRISTAL, 0.22))
	var sombra := EstiloUI.aura(palco, Vector2(150, 392), 90, Color(0, 0, 0, 0.6))
	sombra.pivot_offset = sombra.size / 2.0
	sombra.scale = Vector2(1, 0.22)
	EstiloUI.rotulo(palco, nome.to_upper(), Vector2(0, 412), Vector2(300, 34), 26, EstiloUI.OURO, 5, HORIZONTAL_ALIGNMENT_CENTER)
	EstiloUI.rotulo(palco, _papel(nome), Vector2(0, 442), Vector2(300, 24), 14, EstiloUI.PERGAMINHO, 3, HORIZONTAL_ALIGNMENT_CENTER)

	var x := 656.0
	var largura := TAMANHO_PAINEL.x - x - 28
	var y := _quadro_atributos(nome, Vector2(x, 92), largura) + 10

	# Especial
	for h in d.habilidades:
		var caixa := EstiloUI.quadro(conteudo, Vector2(x, y), Vector2(largura, 66))
		EstiloUI.rotulo(caixa, "ESPECIAL", Vector2(12, 4), Vector2(120, 20), 12, EstiloUI.BRONZE, 2)
		EstiloUI.rotulo(caixa, h.nome, Vector2(12, 22), Vector2(300, 26), 19, EstiloUI.OURO)
		EstiloUI.etiqueta(caixa, "%d SP" % h.custo_sp, Vector2(largura - 72, 20), EstiloUI.CRISTAL)
		EstiloUI.rotulo(caixa, _resumo(h.descricao), Vector2(12, 44), Vector2(largura - 24, 20), 12, EstiloUI.APAGADO, 2)
		y += 76

	# Equipamentos
	EstiloUI.rotulo(conteudo, "EQUIPAMENTO", Vector2(x, y), Vector2(largura, 22), 15, EstiloUI.BRONZE, 3)
	y += 26
	var passo := largura / 3.0
	for i in CatalogoItens.ESPACOS.size():
		var espaco: String = CatalogoItens.ESPACOS[i]
		var id := Progresso.equipado(nome, espaco)
		var px := x + i * passo
		EstiloUI.espaco_item(conteudo, Vector2(px, y), 52, CatalogoItens.icone(id) if id != "" else null,
			false, Color(EstiloUI.CORES_TIPO[espaco], 0.7))
		EstiloUI.rotulo(conteudo, CatalogoItens.NOMES_ESPACOS[espaco], Vector2(px + 60, y + 2), Vector2(passo - 64, 18), 12, EstiloUI.APAGADO, 2)
		var texto_item := CatalogoItens.nome(id) if id != "" else "vazio"
		EstiloUI.paragrafo(conteudo, texto_item, Vector2(px + 60, y + 18), passo - 66, 14,
			EstiloUI.TEXTO if id != "" else EstiloUI.APAGADO)
	y += 66

	# Magias equipadas
	EstiloUI.rotulo(conteudo, "MAGIAS", Vector2(x, y), Vector2(largura, 22), 15, EstiloUI.BRONZE, 3)
	y += 28
	if d.magias.is_empty():
		EstiloUI.rotulo(conteudo, "Nenhuma magia. Pergaminhos ensinam magias novas.", Vector2(x, y), Vector2(largura, 24), 14, EstiloUI.APAGADO, 2)
	var mx := x
	for m in d.magias:
		var texto := "%s  %d MP" % [m.nome, m.custo_mp]
		if mx + texto.length() * 8.1 + 16 > x + largura:
			mx = x
			y += 32
		mx += EstiloUI.etiqueta(conteudo, texto, Vector2(mx, y), m.cor) + 8


func _papel(nome: String) -> String:
	match nome:
		"Spike": return "Ágil  •  age primeiro"
		"Gordot": return "Tanque  •  bônus de vida, provoca"
		"Thyr": return "Mago de fogo  •  ataques em área"
	return ""


## Primeira frase de uma descrição (para caber em uma linha).
func _resumo(texto: String) -> String:
	var t := texto.strip_edges().replace("\n", " ")
	var ponto := t.find(". ")
	return t.substr(0, ponto + 1) if ponto > 0 else t


func _atualizar_vitrine() -> void:
	var nome := _personagem() if aba == 0 else ""
	vitrine.visible = nome != ""
	if nome == nome_vitrine:
		return
	nome_vitrine = nome
	for filho in vitrine.get_children():
		filho.queue_free()
	if nome == "" or not FOLHAS.has(nome):
		return
	var anim := FolhaSprites.criar(FOLHAS[nome], 230.0)
	if anim == null:
		return
	vitrine.position = Vector2(336 + 150, 96 + 392)
	vitrine.add_child(anim)
	anim.play("parado" if anim.sprite_frames.has_animation("parado") else anim.sprite_frames.get_animation_names()[0])


# ---------------------------------------------------------------- Aba Equipamentos

func _desenhar_equipamentos() -> void:
	var nome := _personagem()
	var x := 336.0
	EstiloUI.rotulo(conteudo, "EQUIPAMENTO DE %s" % nome.to_upper(), Vector2(x, 92), Vector2(380, 24), 15, EstiloUI.BRONZE, 3)
	for i in CatalogoItens.ESPACOS.size():
		var espaco: String = CatalogoItens.ESPACOS[i]
		var id := Progresso.equipado(nome, espaco)
		var escolhido := nivel != Nivel.PERSONAGEM and i == i_espaco
		var linha := EstiloUI.quadro(conteudo, Vector2(x, 122 + i * 96), Vector2(380, 86), escolhido and nivel == Nivel.ESPACO)
		if escolhido and nivel == Nivel.ESCOLHA:
			linha.add_theme_stylebox_override("panel", EstiloUI.caixa(Color(EstiloUI.PEDRA_CLARA, 0.9), Color(EstiloUI.OURO, 0.45), 2, 3))
		EstiloUI.espaco_item(linha, Vector2(10, 10), 66, CatalogoItens.icone(id) if id != "" else null,
			false, Color(EstiloUI.CORES_TIPO[espaco], 0.75))
		EstiloUI.rotulo(linha, CatalogoItens.NOMES_ESPACOS[espaco].to_upper(), Vector2(90, 8), Vector2(200, 20), 12,
			EstiloUI.CORES_TIPO[espaco], 2)
		EstiloUI.rotulo(linha, CatalogoItens.nome(id) if id != "" else "— vazio —", Vector2(90, 28), Vector2(280, 28), 19,
			EstiloUI.TEXTO if id != "" else EstiloUI.APAGADO)
		if id != "":
			EstiloUI.rotulo(linha, CatalogoItens.texto_bonus(id), Vector2(90, 56), Vector2(280, 20), 14, EstiloUI.BONUS, 2)

	var xd := 740.0
	var largura := TAMANHO_PAINEL.x - xd - 28
	if nivel != Nivel.ESCOLHA:
		_quadro_atributos(nome, Vector2(xd, 92), largura)
		var dica := "Escolha um monstro e pressione Z." if nivel == Nivel.PERSONAGEM else "Escolha o espaço e pressione Z para ver o que há na bolsa."
		EstiloUI.paragrafo(conteudo, dica, Vector2(xd, 290), largura, 15, EstiloUI.APAGADO)
		return

	# Lista da bolsa para o espaço escolhido + comparação
	var espaco_atual: String = CatalogoItens.ESPACOS[i_espaco]
	EstiloUI.rotulo(conteudo, "BOLSA  •  %s" % CatalogoItens.NOMES_ESPACOS[espaco_atual].to_upper(), Vector2(xd, 92), Vector2(largura, 24), 15, EstiloUI.BRONZE, 3)
	var inicio := _inicio_janela(i_escolha, escolhas.size(), 5)
	for n in range(inicio, mini(escolhas.size(), inicio + 5)):
		var id := escolhas[n]
		var y := 122 + (n - inicio) * 50
		var linha := EstiloUI.quadro(conteudo, Vector2(xd, y), Vector2(largura, 44), n == i_escolha)
		if id == "":
			linha.add_child(EstiloUI.losango(Vector2(24, 22), 10, EstiloUI.PENALIDADE))
			EstiloUI.rotulo(linha, "Guardar na bolsa (remover)", Vector2(50, 0), Vector2(largura - 60, 44), 16, EstiloUI.PERGAMINHO, 3)
		else:
			EstiloUI.icone(linha, CatalogoItens.icone(id), Vector2(8, 4), 36)
			EstiloUI.rotulo(linha, CatalogoItens.nome(id), Vector2(50, 0), Vector2(largura - 110, 44), 16, EstiloUI.TEXTO, 3)
			EstiloUI.rotulo(linha, "x%d" % Progresso.quantidade_de(id), Vector2(largura - 60, 0), Vector2(50, 44), 15,
				EstiloUI.APAGADO, 3, HORIZONTAL_ALIGNMENT_RIGHT)
	_comparacao(nome, espaco_atual, escolhas[i_escolha], Vector2(xd, 384), largura)


## Mostra como os atributos ficam se o item for equipado ("" = remover o atual).
func _comparacao(nome: String, espaco: String, id_novo: String, pos: Vector2, largura: float) -> void:
	var caixa := EstiloUI.quadro(conteudo, pos, Vector2(largura, 196))
	EstiloUI.rotulo(caixa, "SE EQUIPAR", Vector2(12, 6), Vector2(200, 20), 12, EstiloUI.BRONZE, 2)
	var d := Progresso.dados_personagem(nome)
	var atual := CatalogoItens.bonus(Progresso.equipado(nome, espaco))
	var novo := CatalogoItens.bonus(id_novo) if id_novo != "" else {}
	var y := 30.0
	var mudou := false
	for a: Array in ATRIBUTOS:
		var chave: String = a[0]
		var diferenca := int(novo.get(chave, 0)) - int(atual.get(chave, 0))
		if diferenca == 0:
			continue
		mudou = true
		var antes := _valor(d, chave)
		var depois := antes + (roundi(diferenca * (1.0 + d.bonus_vida)) if chave == "hp" else diferenca)
		EstiloUI.rotulo(caixa, a[1], Vector2(14, y), Vector2(60, 26), 16, EstiloUI.OURO, 3)
		EstiloUI.rotulo(caixa, str(antes), Vector2(70, y), Vector2(60, 26), 16, EstiloUI.TEXTO, 3, HORIZONTAL_ALIGNMENT_RIGHT)
		EstiloUI.rotulo(caixa, "→", Vector2(136, y), Vector2(30, 26), 16, EstiloUI.APAGADO, 3, HORIZONTAL_ALIGNMENT_CENTER)
		EstiloUI.rotulo(caixa, str(depois), Vector2(166, y), Vector2(50, 26), 16,
			EstiloUI.BONUS if diferenca > 0 else EstiloUI.PENALIDADE, 3)
		EstiloUI.rotulo(caixa, "(%+d)" % diferenca, Vector2(220, y), Vector2(80, 26), 14,
			EstiloUI.BONUS if diferenca > 0 else EstiloUI.PENALIDADE, 2)
		y += 26
	if not mudou:
		EstiloUI.rotulo(caixa, "Nenhuma mudança.", Vector2(14, y), Vector2(largura - 28, 26), 15, EstiloUI.APAGADO, 2)
	elif id_novo != "":
		EstiloUI.paragrafo(caixa, CatalogoItens.dados(id_novo).get("descricao", ""), Vector2(14, minf(y + 8, 150)), largura - 28, 13, EstiloUI.APAGADO)


# ---------------------------------------------------------------- Aba Magias

func _desenhar_magias() -> void:
	var nome := _personagem()
	var conhecidas := Progresso.magias_conhecidas(nome)
	var x := 336.0
	var largura := 400.0
	var equipadas: int = Progresso.magias_equipadas.get(nome, []).size()
	EstiloUI.rotulo(conteudo, "GRIMÓRIO DE %s" % nome.to_upper(), Vector2(x, 92), Vector2(280, 24), 15, EstiloUI.BRONZE, 3)
	EstiloUI.rotulo(conteudo, "%d/%d equipadas" % [equipadas, Progresso.MAX_MAGIAS], Vector2(x + 200, 92), Vector2(200, 24), 14,
		EstiloUI.CRISTAL, 3, HORIZONTAL_ALIGNMENT_RIGHT)
	if conhecidas.is_empty():
		var vazio := EstiloUI.quadro(conteudo, Vector2(x, 122), Vector2(largura, 120))
		EstiloUI.paragrafo(vazio, "Nenhuma magia conhecida.\nPergaminhos encontrados pela masmorra ensinam magias novas.",
			Vector2(16, 18), largura - 32, 16, EstiloUI.APAGADO)
		return
	var destaque := i_escolha if nivel == Nivel.ESCOLHA else -1
	var inicio := _inicio_janela(maxi(destaque, 0), conhecidas.size(), 7)
	for n in range(inicio, mini(conhecidas.size(), inicio + 7)):
		var m := BancoDados.magia(conhecidas[n])
		if m == null:
			continue
		var y := 122 + (n - inicio) * 64
		var linha := EstiloUI.quadro(conteudo, Vector2(x, y), Vector2(largura, 56), n == destaque)
		EstiloUI.aura(linha, Vector2(30, 28), 24, Color(m.cor, 0.45))
		linha.add_child(EstiloUI.losango(Vector2(30, 28), 16, m.cor))
		EstiloUI.rotulo(linha, m.nome, Vector2(58, 4), Vector2(250, 28), 18, EstiloUI.TEXTO)
		EstiloUI.rotulo(linha, "%d MP" % m.custo_mp, Vector2(58, 28), Vector2(100, 22), 13, EstiloUI.MANA, 2)
		if Progresso.magia_equipada(nome, m.nome):
			EstiloUI.etiqueta(linha, "EQUIPADA", Vector2(largura - 104, 16), EstiloUI.CRISTAL, 12)
		else:
			EstiloUI.rotulo(linha, "guardada", Vector2(largura - 110, 16), Vector2(96, 24), 13, EstiloUI.APAGADO, 2, HORIZONTAL_ALIGNMENT_CENTER)
	_detalhe_magia(BancoDados.magia(conhecidas[clampi(destaque, 0, conhecidas.size() - 1)]))


func _detalhe_magia(m: Magia) -> void:
	if m == null:
		return
	var x := 756.0
	var largura := TAMANHO_PAINEL.x - x - 28
	var caixa := EstiloUI.quadro(conteudo, Vector2(x, 92), Vector2(largura, 486))
	EstiloUI.aura(caixa, Vector2(largura / 2.0, 90), 80, Color(m.cor, 0.4))
	caixa.add_child(EstiloUI.losango(Vector2(largura / 2.0, 90), 40, m.cor))
	caixa.add_child(EstiloUI.losango(Vector2(largura / 2.0, 90), 18, Color(1, 1, 1, 0.7)))
	EstiloUI.rotulo(caixa, m.nome, Vector2(0, 160), Vector2(largura, 34), 24, m.cor, 5, HORIZONTAL_ALIGNMENT_CENTER)
	var alvos := {Magia.Alvo.INIMIGO: "Um inimigo", Magia.Alvo.TODOS_INIMIGOS: "Todos os inimigos", Magia.Alvo.ALIADO: "Um aliado"}
	var linhas := [
		["Custo", "%d MP" % m.custo_mp],
		["Alvo", alvos.get(m.alvo, "-")],
		["Efeito", ("Cura %d + %.1f × poder" if m.cura else "Dano %d + %.1f × poder") % [m.base, m.multiplicador]],
	]
	if m.chance_queimadura > 0:
		linhas.append(["Queimadura", "%d%%, %d turnos" % [roundi(m.chance_queimadura * 100), m.queimadura_turnos]])
	var y := 206.0
	for l: Array in linhas:
		EstiloUI.rotulo(caixa, l[0], Vector2(18, y), Vector2(110, 26), 15, EstiloUI.OURO, 3)
		EstiloUI.rotulo(caixa, l[1], Vector2(126, y), Vector2(largura - 140, 26), 15, EstiloUI.TEXTO, 3)
		y += 30
	EstiloUI.divisoria(caixa, Vector2(18, y + 8), largura - 36)
	EstiloUI.paragrafo(caixa, m.descricao, Vector2(18, y + 20), largura - 36, 16)


# ---------------------------------------------------------------- Aba Bolsa

func _desenhar_bolsa() -> void:
	var ids := _ids_bolsa()
	var x := 28.0
	var largura := 560.0
	EstiloUI.rotulo(conteudo, "BOLSA DA EQUIPE", Vector2(x, 92), Vector2(300, 24), 15, EstiloUI.BRONZE, 3)
	EstiloUI.rotulo(conteudo, "%d itens" % ids.size(), Vector2(x + 300, 92), Vector2(largura - 300, 24), 14,
		EstiloUI.APAGADO, 3, HORIZONTAL_ALIGNMENT_RIGHT)
	if ids.is_empty():
		var vazio := EstiloUI.quadro(conteudo, Vector2(x, 122), Vector2(largura, 90))
		EstiloUI.rotulo(vazio, "A bolsa está vazia.", Vector2.ZERO, vazio.size, 17, EstiloUI.APAGADO, 3, HORIZONTAL_ALIGNMENT_CENTER)
		return
	i_escolha = clampi(i_escolha, 0, ids.size() - 1)
	var inicio := _inicio_janela(i_escolha, ids.size(), LINHAS_VISIVEIS)
	for n in range(inicio, mini(ids.size(), inicio + LINHAS_VISIVEIS)):
		var id := ids[n]
		var tipo := CatalogoItens.tipo(id)
		var linha := EstiloUI.quadro(conteudo, Vector2(x, 122 + (n - inicio) * 56), Vector2(largura, 50), n == i_escolha)
		EstiloUI.espaco_item(linha, Vector2(5, 5), 40, CatalogoItens.icone(id), false, Color(EstiloUI.CORES_TIPO.get(tipo, EstiloUI.BRONZE), 0.6))
		EstiloUI.rotulo(linha, CatalogoItens.nome(id), Vector2(56, 0), Vector2(280, 50), 17, EstiloUI.TEXTO, 3)
		EstiloUI.etiqueta(linha, EstiloUI.NOMES_TIPO.get(tipo, tipo), Vector2(largura - 200, 13), EstiloUI.CORES_TIPO.get(tipo, EstiloUI.BRONZE), 12)
		EstiloUI.rotulo(linha, "x%d" % Progresso.quantidade_de(id), Vector2(largura - 66, 0), Vector2(54, 50), 17,
			EstiloUI.OURO, 3, HORIZONTAL_ALIGNMENT_RIGHT)
	if inicio > 0:
		conteudo.add_child(EstiloUI.losango(Vector2(x + largura / 2.0, 116), 8, EstiloUI.OURO))
	if inicio + LINHAS_VISIVEIS < ids.size():
		conteudo.add_child(EstiloUI.losango(Vector2(x + largura / 2.0, 122 + LINHAS_VISIVEIS * 56), 8, EstiloUI.OURO))
	_detalhe_item(ids[i_escolha])


func _detalhe_item(id: String) -> void:
	var x := 610.0
	var largura := TAMANHO_PAINEL.x - x - 28
	var d := CatalogoItens.dados(id)
	var tipo := CatalogoItens.tipo(id)
	var cor_tipo: Color = EstiloUI.CORES_TIPO.get(tipo, EstiloUI.BRONZE)
	var caixa := EstiloUI.quadro(conteudo, Vector2(x, 92), Vector2(largura, 486))
	EstiloUI.aura(caixa, Vector2(90, 92), 76, Color(cor_tipo, 0.3))
	EstiloUI.espaco_item(caixa, Vector2(30, 32), 120, CatalogoItens.icone(id), false, Color(cor_tipo, 0.8))
	EstiloUI.rotulo(caixa, str(d.get("nome", id)), Vector2(170, 34), Vector2(largura - 186, 36), 26, EstiloUI.OURO, 5)
	EstiloUI.etiqueta(caixa, EstiloUI.NOMES_TIPO.get(tipo, tipo), Vector2(172, 78), cor_tipo, 13)
	EstiloUI.rotulo(caixa, "Quantidade: %d" % Progresso.quantidade_de(id), Vector2(172, 110), Vector2(220, 24), 15, EstiloUI.TEXTO, 3)
	var y := 176.0
	EstiloUI.divisoria(caixa, Vector2(20, y), largura - 40)
	y += 14
	var efeitos: Array[String] = []
	if d.has("cura_hp"):
		efeitos.append("Recupera %d HP" % int(d.cura_hp))
	if d.has("cura_mp"):
		efeitos.append("Recupera %d MP" % int(d.cura_mp))
	var b := CatalogoItens.bonus(id)
	for chave in CatalogoItens.NOMES_BONUS:
		if b.has(chave):
			efeitos.append("%s %+d" % [CatalogoItens.NOMES_BONUS[chave], int(b[chave])])
	for e in efeitos:
		var marcador := EstiloUI.losango(Vector2(30, y + 13), 7, EstiloUI.BONUS)
		caixa.add_child(marcador)
		EstiloUI.rotulo(caixa, e, Vector2(44, y), Vector2(largura - 60, 26), 17, EstiloUI.BONUS, 3)
		y += 28
	EstiloUI.paragrafo(caixa, str(d.get("descricao", "")), Vector2(20, y + 12), largura - 40, 16)
	var usos := {
		"consumivel": "Z: usar agora (ou em combate, pela ação Item).",
		"pergaminho": "Z: escolher quem aprende a magia (só um monstro).",
		"chave": "Item-chave: fica guardado na bolsa.",
	}
	EstiloUI.rotulo(caixa, usos.get(tipo, "Equipe na aba Equipamentos."), Vector2(20, 440), Vector2(largura - 40, 26), 14, EstiloUI.APAGADO, 2)
	if nivel == Nivel.ESCOLHA:
		_escolha_alvo(id, caixa, largura)


## Sobre a ficha do item: a lista de monstros para usar a poção ou ler o pergaminho.
func _escolha_alvo(id: String, caixa: Control, largura: float) -> void:
	var tipo := CatalogoItens.tipo(id)
	var painel_alvo := EstiloUI.quadro(caixa, Vector2(14, 150), Vector2(largura - 28, 320))
	painel_alvo.add_theme_stylebox_override("panel", EstiloUI.caixa(Color(EstiloUI.PEDRA, 0.98), EstiloUI.OURO, 2, 3))
	EstiloUI.rotulo(painel_alvo, "QUEM VAI APRENDER?" if tipo == "pergaminho" else "USAR EM QUEM?", Vector2(14, 8), Vector2(300, 24), 15, EstiloUI.BRONZE, 3)
	var magia := str(CatalogoItens.dados(id).get("magia", ""))
	for i in Progresso.equipe.size():
		var nome: String = Progresso.equipe[i]
		var linha := EstiloUI.quadro(painel_alvo, Vector2(12, 40 + i * 88), Vector2(largura - 52, 80), i == i_alvo)
		EstiloUI.espaco_item(linha, Vector2(8, 8), 64, CaixaDialogo.retrato(nome))
		EstiloUI.rotulo(linha, nome.to_upper(), Vector2(84, 6), Vector2(200, 26), 19, EstiloUI.OURO if i == i_alvo else EstiloUI.TEXTO)
		if tipo == "pergaminho":
			var conhece := magia in Progresso.magias_conhecidas(nome)
			EstiloUI.rotulo(linha, "já conhece esta magia" if conhece else "%d magias conhecidas" % Progresso.magias_conhecidas(nome).size(),
				Vector2(84, 38), Vector2(260, 24), 14, EstiloUI.APAGADO if conhece else EstiloUI.CRISTAL, 2)
		else:
			var hp_max := Progresso.hp_max_de(nome)
			var mp_max := Progresso.dados_personagem(nome).mp_max
			var sp_max := Progresso.dados_personagem(nome).sp_max
			EstiloUI.barra(linha, Vector2(84, 38), 150, Progresso.hp_de(nome), hp_max, EstiloUI.VIDA)
			EstiloUI.rotulo(linha, "HP %d/%d" % [Progresso.hp_de(nome), hp_max], Vector2(240, 30), Vector2(120, 22), 13, EstiloUI.TEXTO, 2)
			EstiloUI.barra(linha, Vector2(84, 54), 150, Progresso.sp_de(nome), sp_max, EstiloUI.ESPECIAL)
			EstiloUI.rotulo(linha, "SP %d/%d" % [Progresso.sp_de(nome), sp_max], Vector2(240, 46), Vector2(120, 22), 13, EstiloUI.TEXTO, 2)
			EstiloUI.barra(linha, Vector2(84, 70), 150, Progresso.mp_de(nome), mp_max, EstiloUI.MANA)
			EstiloUI.rotulo(linha, "MP %d/%d" % [Progresso.mp_de(nome), mp_max], Vector2(240, 62), Vector2(120, 22), 13, EstiloUI.TEXTO, 2)


func _ids_bolsa() -> Array[String]:
	var ids: Array[String] = []
	for tipo in ["consumivel", "pergaminho", "arma", "armadura", "acessorio", "chave"]:
		ids.append_array(Progresso.itens_do_tipo(tipo))
	return ids


## Primeira linha visível de uma lista rolável, mantendo a escolhida à vista.
func _inicio_janela(escolhido: int, total: int, visiveis: int) -> int:
	return clampi(escolhido - visiveis / 2, 0, maxi(0, total - visiveis))


# ---------------------------------------------------------------- Rodapé

func _rodape() -> void:
	var y := TAMANHO_PAINEL.y - 56
	EstiloUI.divisoria(conteudo, Vector2(24, y - 10), TAMANHO_PAINEL.x - 48)
	var x := 30.0
	var dicas: Array = []
	if nivel == Nivel.PERSONAGEM:
		dicas.append(["← →", "Abas"])
		dicas.append(["↑ ↓", "Escolher"])
		match aba:
			1: dicas.append(["Z", "Trocar equipamento"])
			2: dicas.append(["Z", "Escolher magias"])
			3: dicas.append(["Z", "Usar item"])
		dicas.append(["X", "Fechar"])
	elif aba == 3:
		dicas.append(["↑ ↓", "Escolher monstro"])
		dicas.append(["Z", "Confirmar"])
		dicas.append(["X", "Voltar"])
	else:
		dicas.append(["↑ ↓", "Escolher"])
		dicas.append(["Z", "Equipar / desequipar" if aba == 2 else ("Ver itens" if nivel == Nivel.ESPACO else "Equipar")])
		dicas.append(["X", "Voltar"])
	for dica: Array in dicas:
		x = EstiloUI.dica_tecla(conteudo, x, y, dica[0], dica[1])
	if aviso != "":
		EstiloUI.rotulo(conteudo, aviso, Vector2(x + 10, y), Vector2(TAMANHO_PAINEL.x - x - 40, 26), 15,
			EstiloUI.PENALIDADE, 3, HORIZONTAL_ALIGNMENT_RIGHT)


# ---------------------------------------------------------------- Controle

func _unhandled_input(evento: InputEvent) -> void:
	if not evento is InputEventKey or not evento.pressed or evento.echo:
		return
	get_viewport().set_input_as_handled()
	aviso = ""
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
		if nivel == Nivel.ESCOLHA:
			i_alvo = posmod(i_alvo + passo, Progresso.equipe.size())
		else:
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
	if aba == 3:
		_confirmar_bolsa()
		return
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
				Sons.tocar("equipar", 0.0, 0.04)
				_desenhar()
				return
		Sons.tocar("menu_confirmar", 0.0, 0.0)
	elif aba == 2:
		if nivel == Nivel.PERSONAGEM:
			escolhas = Progresso.magias_conhecidas(nome)
			if escolhas.is_empty():
				Sons.tocar("menu_erro", 0.0, 0.0)
				aviso = "%s ainda não conhece magias." % nome
				_desenhar()
				return
			nivel = Nivel.ESCOLHA
			i_escolha = 0
			Sons.tocar("menu_confirmar", 0.0, 0.0)
		elif Progresso.alternar_magia(nome, escolhas[i_escolha]):
			Sons.tocar("menu_confirmar", 0.0, 0.0)
		else:
			Sons.tocar("menu_erro", 0.0, 0.0)
			aviso = "Já há %d magias equipadas. Desequipe uma antes." % Progresso.MAX_MAGIAS
	_desenhar()


## Bolsa: escolhe o item; depois o monstro que usa a poção ou aprende o pergaminho.
func _confirmar_bolsa() -> void:
	var ids := _ids_bolsa()
	if ids.is_empty():
		Sons.tocar("menu_erro", 0.0, 0.0)
		return
	var id := ids[clampi(i_escolha, 0, ids.size() - 1)]
	var tipo := CatalogoItens.tipo(id)
	if nivel != Nivel.ESCOLHA:
		if tipo in ["consumivel", "pergaminho"]:
			nivel = Nivel.ESCOLHA
			i_alvo = 0
			Sons.tocar("menu_confirmar", 0.0, 0.0)
		else:
			Sons.tocar("menu_erro", 0.0, 0.0)
			aviso = "Equipamentos ficam na aba Equipamentos." if CatalogoItens.eh_equipamento(id) else "Este item não pode ser usado aqui."
		_desenhar()
		return
	var alvo: String = Progresso.equipe[i_alvo]
	if tipo == "pergaminho":
		if Progresso.ler_pergaminho(alvo, id):
			Sons.tocar("pergaminho", 0.0, 0.0)
			nivel = Nivel.PERSONAGEM
		else:
			Sons.tocar("menu_erro", 0.0, 0.0)
			aviso = "%s já conhece esta magia." % alvo
	elif Progresso.usar_consumivel(alvo, id):
		Sons.tocar("pocao", 0.0, 0.0)
		nivel = Nivel.PERSONAGEM
	else:
		Sons.tocar("menu_erro", 0.0, 0.0)
		aviso = "%s não precisa disso agora." % alvo
	_desenhar()


func _voltar() -> void:
	Sons.tocar("menu_voltar", 0.0, 0.0)
	match nivel:
		Nivel.ESCOLHA:
			nivel = Nivel.ESPACO if aba == 1 else Nivel.PERSONAGEM
		Nivel.ESPACO:
			nivel = Nivel.PERSONAGEM
		_:
			Sons.tocar("menu_fechar", 0.0, 0.0)
			fechou.emit()
			queue_free()
			return
	_desenhar()
