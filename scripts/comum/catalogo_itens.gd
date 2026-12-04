class_name CatalogoItens
extends RefCounted
## Todos os itens da primeira masmorra: consumíveis, equipamentos e pergaminhos.
## Mudem os números aqui para balancear preços e bônus.
##
## Campos de cada item:
##   nome, tipo ("consumivel", "arma", "armadura", "acessorio", "pergaminho", "chave"),
##   (itens "chave" — como a picareta — não são vendidos nem usados: ficam na bolsa)
##   preco (compra na loja; a venda paga metade), descricao, icone (arte/ui/icones/<id>.png)
##   bonus: { "ataque", "defesa", "hp", "mp", "magia" (poder mágico), "resistencia", "velocidade" }
##   cura_hp / cura_mp (consumíveis), magia (pergaminhos: nome da magia ensinada)

const PASTA_ICONES := "res://arte/ui/icones/"

## Ordem dos espaços de equipamento de cada personagem.
const ESPACOS := ["arma", "armadura", "acessorio"]
const NOMES_ESPACOS := {"arma": "Arma", "armadura": "Armadura", "acessorio": "Acessório"}

const NOMES_BONUS := {
	"ataque": "ATQ", "defesa": "DEF", "hp": "HP", "mp": "MP",
	"magia": "MAG", "resistencia": "RES", "velocidade": "VEL",
}

const ITENS := {
	# ---------------------------------------------------------------- Consumíveis
	"pocao": {
		"nome": "Poção", "tipo": "consumivel", "preco": 15, "cura_hp": 40,
		"descricao": "Recupera 40 HP de um aliado em combate.",
	},
	"eter": {
		"nome": "Éter", "tipo": "consumivel", "preco": 20, "cura_mp": 20,
		"descricao": "Recupera 20 MP de um aliado em combate.",
	},
	# ---------------------------------------------------------------- Armas
	"espada_enferrujada": {
		"nome": "Espada Enferrujada", "tipo": "arma", "preco": 30,
		"bonus": {"ataque": 3},
		"descricao": "Lâmina velha deixada pelos invasores. Ainda corta.",
	},
	"machado_guerra": {
		"nome": "Machado de Guerra", "tipo": "arma", "preco": 70,
		"bonus": {"ataque": 6},
		"descricao": "Machado pesado de mercenário, revendido pelos kobolds.",
	},
	"cajado_cristal": {
		"nome": "Cajado de Cristal", "tipo": "arma", "preco": 65,
		"bonus": {"ataque": 1, "magia": 6, "mp": 10},
		"descricao": "Cristal do Abismo preso num cabo de madeira. Fortalece magias.",
	},
	# ---------------------------------------------------------------- Armaduras
	"couraca_couro": {
		"nome": "Couraça de Couro", "tipo": "armadura", "preco": 30,
		"bonus": {"defesa": 3},
		"descricao": "Proteção simples de couro curtido.",
	},
	"escudo_ferro": {
		"nome": "Escudo de Ferro", "tipo": "armadura", "preco": 65,
		"bonus": {"defesa": 5, "hp": 10},
		"descricao": "Escudo de ferro batido. Pesado, mas confiável.",
	},
	# ---------------------------------------------------------------- Acessórios
	"amuleto_cristal": {
		"nome": "Amuleto de Cristal", "tipo": "acessorio", "preco": 40,
		"bonus": {"hp": 15, "resistencia": 2},
		"descricao": "Um fragmento do Abismo que pulsa como um coração.",
	},
	"anel_veloz": {
		"nome": "Anel Veloz", "tipo": "acessorio", "preco": 45,
		"bonus": {"velocidade": 3, "ataque": 1},
		"descricao": "Deixa os passos mais leves.",
	},
	"talisma_arcano": {
		"nome": "Talismã Arcano", "tipo": "acessorio", "preco": 55,
		"bonus": {"magia": 4, "mp": 10, "resistencia": 3},
		"descricao": "Amplia o fluxo de mana de quem o carrega.",
	},
	"cristal_oculto": {
		"nome": "Cristal Oculto", "tipo": "acessorio", "preco": 90,
		"bonus": {"magia": 5, "resistencia": 4, "hp": 10},
		"descricao": "Escondido entre os livros da biblioteca. Brilha com luz própria.",
	},
	"cristal_dourado": {
		"nome": "Cristal Dourado", "tipo": "acessorio", "preco": 120,
		"bonus": {"ataque": 3, "defesa": 3, "velocidade": 1, "magia": 3},
		"descricao": "O cristal que o Imperador queria para o trono. Saiu na oitava picaretada.",
	},
	# ---------------------------------------------------------------- Itens-chave
	"picareta": {
		"nome": "Picareta de Ferro", "tipo": "chave", "preco": 0,
		"descricao": "Achada no corredor. Serve para minerar os cristais do Abismo.",
	},
	"chave_correntes": {
		"nome": "Chave das Correntes", "tipo": "chave", "preco": 0,
		"descricao": "Caiu do mercenário derrotado. Abre as correntes que prendem Gordot.",
	},
	# ---------------------------------------------------------------- Pergaminhos
	"pergaminho_cristal": {
		"nome": "Pergaminho: Estilhaço de Cristal", "tipo": "pergaminho", "preco": 0,
		"magia": "Estilhaço de Cristal", "icone": "pergaminho_cristal",
		"descricao": "Ensina Estilhaço de Cristal (dano mágico em um inimigo).",
	},
	"pergaminho_cura": {
		"nome": "Pergaminho: Luz Restauradora", "tipo": "pergaminho", "preco": 0,
		"magia": "Luz Restauradora", "icone": "pergaminho_cura",
		"descricao": "Ensina Luz Restauradora (recupera HP de um aliado).",
	},
	"pergaminho_arcano": {
		"nome": "Pergaminho: Tempestade Arcana", "tipo": "pergaminho", "preco": 0,
		"magia": "Tempestade Arcana", "icone": "pergaminho_arcano",
		"descricao": "Ensina Tempestade Arcana (dano mágico em todos os inimigos).",
	},
}


static func existe(id: String) -> bool:
	return ITENS.has(id)


static func dados(id: String) -> Dictionary:
	return ITENS.get(id, {})


static func nome(id: String) -> String:
	return str(dados(id).get("nome", id))


static func tipo(id: String) -> String:
	return str(dados(id).get("tipo", ""))


static func preco(id: String) -> int:
	return int(dados(id).get("preco", 0))


## Valor pago pelos kobolds ao comprar um item do jogador.
static func preco_venda(id: String) -> int:
	return maxi(1, preco(id) / 2)


static func eh_equipamento(id: String) -> bool:
	return tipo(id) in ESPACOS


static func bonus(id: String) -> Dictionary:
	return dados(id).get("bonus", {})


## Texto curto dos bônus, ex.: "ATQ +3  DEF +2".
static func texto_bonus(id: String) -> String:
	var partes: Array[String] = []
	var b := bonus(id)
	for chave in NOMES_BONUS:
		if b.has(chave):
			partes.append("%s %+d" % [NOMES_BONUS[chave], int(b[chave])])
	return "  ".join(partes)


## Ícone do item; se a arte não existir, devolve null (os menus mostram só o texto).
static func icone(id: String) -> Texture2D:
	var arquivo := str(dados(id).get("icone", id))
	var caminho := PASTA_ICONES + arquivo + ".png"
	if ResourceLoader.exists(caminho):
		return load(caminho)
	return null
