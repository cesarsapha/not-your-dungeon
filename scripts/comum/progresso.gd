extends Node
## Autoload "Progresso": tudo o que precisa sobreviver às trocas de cena.
## Dinheiro, inventário, equipamentos, magias aprendidas, equipe recrutada,
## HP, SP e MP atuais de cada monstro e marcas de progresso das salas (baús abertos, moedas pegas...).
## O save (scripts/comum/salvamento.gd) grava tudo isso com exportar() e restaura com importar().
##
## As salas da Fase 1.1 continuam usando os metadados da SceneTree (get_tree().get_meta),
## como antes; as fases novas usam Progresso.marcar()/tem().
## Jogo novo (tela inicial ou fim da demonstração): Progresso.reiniciar().
##
## Uso:  Progresso.ganhar_dinheiro(10)
##       Progresso.adicionar_item("pocao")
##       Progresso.equipar("Spike", "espada_enferrujada")
##       Progresso.aprender_magia("Spike", "Estilhaço de Cristal")
##       Progresso.dados_personagem("Thyr")   -> DadosUnidade com bônus e magias aplicados

signal dinheiro_mudou(valor: int)
signal equipe_mudou

## Máximo de magias equipadas por monstro (GDD, página 07).
const MAX_MAGIAS := 4
## Fração do MP perdido que volta depois de cada combate (GDD: "recuperação parcial").
const RECUPERACAO_MP := 0.5
## Fração do SP perdido que volta depois de cada combate (o SP não se regenera durante a luta).
const RECUPERACAO_SP := 0.5
## O HP NÃO se recupera sozinho entre combates: só com poções (menu [C] > Bolsa) ou descansando.
## Quem cair num combate vencido se levanta com esta fração do HP máximo.
const HP_AO_LEVANTAR := 0.25
## Ao tentar de novo um combate perdido, ninguém começa com menos que isto (evita ficar preso).
const HP_MINIMO_NOVA_TENTATIVA := 0.5
## Itens com que um jogo novo começa (as 2 poções que o combate de resgate já dava).
const ITENS_INICIAIS := {"pocao": 2}

var dinheiro := 0
## id do item -> quantidade (consumíveis e equipamentos guardados, não equipados).
var itens := {}
## Monstros recrutados, na ordem em que aparecem no combate.
var equipe: Array[String] = ["Spike"]
## personagem -> { "arma": id, "armadura": id, "acessorio": id } ("" = vazio)
var equipados := {}
## Todas as magias já aprendidas com pergaminhos, por qualquer monstro (para os resumos).
var grimorio: Array[String] = []
## personagem -> Array[String] com as magias que ELE aprendeu com pergaminhos.
## Cada pergaminho ensina a magia a um único monstro (escolhido ao ler).
var magias_aprendidas := {}
## personagem -> Array[String] com as magias equipadas (até MAX_MAGIAS).
var magias_equipadas := {}
## personagem -> HP, SP e MP atuais. Sem registro = cheio.
var hp_atual := {}
var sp_atual := {}
var mp_atual := {}
## Marcas de progresso das salas novas (ex.: "bau_tesouro_1", "moeda_corredor_3").
var marcas := {}


func _ready() -> void:
	reiniciar()


## Começa um jogo novo: zera dinheiro, itens, equipe, magias e marcas.
func reiniciar() -> void:
	dinheiro = 0
	itens = ITENS_INICIAIS.duplicate()
	equipe.assign(["Spike"])
	equipados = {}
	grimorio.clear()
	magias_aprendidas = {}
	magias_equipadas = {}
	hp_atual = {}
	sp_atual = {}
	mp_atual = {}
	marcas = {}
	_preparar_personagem("Spike")
	dinheiro_mudou.emit(dinheiro)
	equipe_mudou.emit()


# ---------------------------------------------------------------- Marcas

func marcar(marca: String, valor: Variant = true) -> void:
	marcas[marca] = valor


func tem(marca: String) -> bool:
	return bool(marcas.get(marca, false))


func valor(marca: String, padrao: Variant = null) -> Variant:
	return marcas.get(marca, padrao)


# ---------------------------------------------------------------- Dinheiro

func ganhar_dinheiro(quantia: int) -> void:
	dinheiro += quantia
	dinheiro_mudou.emit(dinheiro)


## Tira o dinheiro se houver o bastante. Devolve false (e não gasta nada) se faltar.
func gastar(quantia: int) -> bool:
	if quantia > dinheiro:
		return false
	dinheiro -= quantia
	dinheiro_mudou.emit(dinheiro)
	return true


# ---------------------------------------------------------------- Itens

func adicionar_item(id: String, quantidade := 1) -> void:
	if not CatalogoItens.existe(id):
		push_warning("Progresso: item desconhecido '%s'" % id)
		return
	# Pergaminhos também vão para a bolsa: quem lê é escolhido depois (ler_pergaminho)
	itens[id] = int(itens.get(id, 0)) + quantidade


func remover_item(id: String, quantidade := 1) -> bool:
	if quantidade_de(id) < quantidade:
		return false
	itens[id] = quantidade_de(id) - quantidade
	if itens[id] <= 0:
		itens.erase(id)
	return true


func quantidade_de(id: String) -> int:
	return int(itens.get(id, 0))


## Ids dos itens da bolsa de um tipo ("consumivel", "arma"...), em ordem alfabética.
func itens_do_tipo(tipo: String) -> Array[String]:
	var lista: Array[String] = []
	for id: String in itens:
		if CatalogoItens.tipo(id) == tipo and quantidade_de(id) > 0:
			lista.append(id)
	lista.sort()
	return lista


# ---------------------------------------------------------------- Equipe

func recrutar(nome: String) -> void:
	if nome in equipe:
		return
	equipe.append(nome)
	_preparar_personagem(nome)
	equipe_mudou.emit()


func na_equipe(nome: String) -> bool:
	return nome in equipe


## Cria os espaços de equipamento e equipa as magias inatas do monstro.
func _preparar_personagem(nome: String) -> void:
	if not equipados.has(nome):
		equipados[nome] = {"arma": "", "armadura": "", "acessorio": ""}
	if not magias_equipadas.has(nome):
		var lista: Array[String] = []
		for m in BancoDados.magias_inatas(nome):
			lista.append(m)
		magias_equipadas[nome] = lista


# ---------------------------------------------------------------- Equipamentos

func equipado(personagem: String, espaco: String) -> String:
	return str(equipados.get(personagem, {}).get(espaco, ""))


## Equipa um item da bolsa; o que estava no espaço volta para a bolsa.
func equipar(personagem: String, id: String) -> bool:
	if not CatalogoItens.eh_equipamento(id) or not remover_item(id):
		return false
	_preparar_personagem(personagem)
	var espaco := CatalogoItens.tipo(id)
	var antigo := equipado(personagem, espaco)
	if antigo != "":
		adicionar_item(antigo)
	equipados[personagem][espaco] = id
	_limitar_mp(personagem)
	return true


func desequipar(personagem: String, espaco: String) -> void:
	var antigo := equipado(personagem, espaco)
	if antigo == "":
		return
	adicionar_item(antigo)
	equipados[personagem][espaco] = ""
	_limitar_mp(personagem)


## Soma dos bônus de todos os equipamentos do personagem.
func bonus_total(personagem: String) -> Dictionary:
	var total := {}
	for espaco in CatalogoItens.ESPACOS:
		var id := equipado(personagem, espaco)
		if id == "":
			continue
		var b := CatalogoItens.bonus(id)
		for chave: String in b:
			total[chave] = int(total.get(chave, 0)) + int(b[chave])
	return total


# ---------------------------------------------------------------- Magias

## Ensina uma magia a um monstro (pergaminho). Se ele tiver espaço livre, já a equipa.
func aprender_magia(personagem: String, nome_magia: String) -> void:
	_preparar_personagem(personagem)
	var aprendidas: Array = magias_aprendidas.get(personagem, [])
	if not nome_magia in aprendidas:
		aprendidas.append(nome_magia)
	magias_aprendidas[personagem] = aprendidas
	if not nome_magia in grimorio:
		grimorio.append(nome_magia)
	var lista: Array = magias_equipadas[personagem]
	if lista.size() < MAX_MAGIAS and not nome_magia in lista:
		lista.append(nome_magia)


## Lê um pergaminho da bolsa: o monstro escolhido aprende a magia e o pergaminho é gasto.
## Devolve false se não houver o pergaminho ou se o monstro já conhecer a magia.
func ler_pergaminho(personagem: String, id: String) -> bool:
	if CatalogoItens.tipo(id) != "pergaminho" or quantidade_de(id) <= 0:
		return false
	var nome_magia := str(CatalogoItens.dados(id).get("magia", ""))
	if nome_magia == "" or nome_magia in magias_conhecidas(personagem):
		return false
	remover_item(id)
	aprender_magia(personagem, nome_magia)
	return true


## Magias que o personagem pode equipar: as inatas e as que ELE aprendeu.
func magias_conhecidas(personagem: String) -> Array[String]:
	var lista: Array[String] = []
	for m in BancoDados.magias_inatas(personagem):
		lista.append(m)
	for m: String in magias_aprendidas.get(personagem, []):
		if not m in lista:
			lista.append(m)
	return lista


func magia_equipada(personagem: String, nome_magia: String) -> bool:
	return nome_magia in magias_equipadas.get(personagem, [])


## Liga/desliga uma magia. Devolve false se já houver MAX_MAGIAS equipadas.
func alternar_magia(personagem: String, nome_magia: String) -> bool:
	_preparar_personagem(personagem)
	var lista: Array = magias_equipadas[personagem]
	if nome_magia in lista:
		lista.erase(nome_magia)
		return true
	if lista.size() >= MAX_MAGIAS:
		return false
	lista.append(nome_magia)
	return true


# ---------------------------------------------------------------- HP, SP e MP

## HP máximo já com equipamentos e o bônus de vida (Gordot).
func hp_max_de(personagem: String) -> int:
	var d := dados_personagem(personagem)
	return roundi(d.hp_max * (1.0 + d.bonus_vida))


func hp_de(personagem: String) -> int:
	var maximo := hp_max_de(personagem)
	return clampi(int(hp_atual.get(personagem, maximo)), 0, maximo)


func sp_de(personagem: String) -> int:
	var maximo := dados_personagem(personagem).sp_max
	return clampi(int(sp_atual.get(personagem, maximo)), 0, maximo)


func mp_de(personagem: String) -> int:
	var maximo := dados_personagem(personagem).mp_max
	return clampi(int(mp_atual.get(personagem, maximo)), 0, maximo)


## Chamado no fim de um combate vencido: guarda HP, SP e MP de cada monstro.
## HP fica como terminou (quem caiu levanta com HP_AO_LEVANTAR); SP e MP recuperam metade do gasto.
func registrar_status_pos_combate(personagem: String, hp: int, hp_max: int, sp: int, sp_max: int, mp: int, mp_max: int) -> void:
	hp_atual[personagem] = hp if hp > 0 else maxi(1, ceili(hp_max * HP_AO_LEVANTAR))
	sp_atual[personagem] = mini(sp_max, sp + ceili((sp_max - sp) * RECUPERACAO_SP))
	mp_atual[personagem] = mini(mp_max, mp + ceili((mp_max - mp) * RECUPERACAO_MP))


## Mantido por compatibilidade: só o MP.
func registrar_mp_pos_combate(personagem: String, mp_final: int, mp_max: int) -> void:
	mp_atual[personagem] = mini(mp_max, mp_final + ceili((mp_max - mp_final) * RECUPERACAO_MP))


## Depois de uma derrota, antes de tentar o combate de novo: ninguém abaixo de 50% de HP.
func recompor_para_nova_tentativa() -> void:
	for p in equipe:
		var minimo := ceili(hp_max_de(p) * HP_MINIMO_NOVA_TENTATIVA)
		if hp_de(p) < minimo:
			hp_atual[p] = minimo


## Usa uma poção ou éter fora do combate (menu da equipe). Devolve false se não adiantar.
func usar_consumivel(personagem: String, id: String) -> bool:
	if CatalogoItens.tipo(id) != "consumivel" or quantidade_de(id) <= 0:
		return false
	var d := CatalogoItens.dados(id)
	var cura_hp := int(d.get("cura_hp", 0))
	var cura_mp := int(d.get("cura_mp", 0))
	var hp := hp_de(personagem)
	var mp := mp_de(personagem)
	var util := (cura_hp > 0 and hp < hp_max_de(personagem)) or (cura_mp > 0 and mp < dados_personagem(personagem).mp_max)
	if not util:
		return false
	remover_item(id)
	if cura_hp > 0:
		hp_atual[personagem] = mini(hp_max_de(personagem), hp + cura_hp)
	if cura_mp > 0:
		mp_atual[personagem] = mini(dados_personagem(personagem).mp_max, mp + cura_mp)
	return true


## Ponto de descanso: HP, SP e MP cheios para todos.
func descansar() -> void:
	hp_atual.clear()
	sp_atual.clear()
	mp_atual.clear()


func _limitar_mp(personagem: String) -> void:
	if mp_atual.has(personagem):
		mp_atual[personagem] = mini(int(mp_atual[personagem]), dados_personagem(personagem).mp_max)
	if hp_atual.has(personagem):
		hp_atual[personagem] = mini(int(hp_atual[personagem]), hp_max_de(personagem))


# ---------------------------------------------------------------- Atributos

## Dados de combate do monstro com equipamentos e magias equipadas já aplicados.
func dados_personagem(nome: String) -> DadosUnidade:
	var d := BancoDados.monstro(nome)
	if d == null:
		return null
	var b := bonus_total(nome)
	d.ataque += int(b.get("ataque", 0))
	d.defesa += int(b.get("defesa", 0))
	d.hp_max += int(b.get("hp", 0))
	d.mp_max += int(b.get("mp", 0))
	d.poder_magico += int(b.get("magia", 0))
	d.resistencia_magica += int(b.get("resistencia", 0))
	d.velocidade += int(b.get("velocidade", 0))
	var lista: Array[Magia] = []
	for nome_magia: String in magias_equipadas.get(nome, BancoDados.magias_inatas(nome)):
		var m := BancoDados.magia(nome_magia)
		if m:
			lista.append(m)
	d.magias.assign(lista)
	return d


# ---------------------------------------------------------------- Save

## Estado completo em tipos simples (vai para o JSON do save).
func exportar() -> Dictionary:
	return {
		"dinheiro": dinheiro, "itens": itens, "equipe": Array(equipe), "equipados": equipados,
		"grimorio": Array(grimorio), "magias_aprendidas": magias_aprendidas,
		"magias_equipadas": magias_equipadas, "hp_atual": hp_atual, "sp_atual": sp_atual,
		"mp_atual": mp_atual, "marcas": marcas,
	}


## Restaura o que exportar() gravou (números do JSON chegam como float: são convertidos).
func importar(dados: Dictionary) -> void:
	reiniciar()
	dinheiro = int(dados.get("dinheiro", 0))
	itens = _inteiros(dados.get("itens", {}))
	equipe.assign(dados.get("equipe", ["Spike"]))
	for nome in equipe:
		_preparar_personagem(nome)
	var eq: Dictionary = dados.get("equipados", {})
	for nome: String in eq:
		equipados[nome] = (eq[nome] as Dictionary).duplicate()
	grimorio.assign(dados.get("grimorio", []))
	magias_aprendidas = _listas(dados.get("magias_aprendidas", {}))
	var equipadas := _listas(dados.get("magias_equipadas", {}))
	for nome: String in equipadas:
		magias_equipadas[nome] = equipadas[nome]
	hp_atual = _inteiros(dados.get("hp_atual", {}))
	sp_atual = _inteiros(dados.get("sp_atual", {}))
	mp_atual = _inteiros(dados.get("mp_atual", {}))
	marcas = (dados.get("marcas", {}) as Dictionary).duplicate()
	for chave: String in marcas:
		if marcas[chave] is float and is_equal_approx(marcas[chave], roundf(marcas[chave])):
			marcas[chave] = int(marcas[chave])
	dinheiro_mudou.emit(dinheiro)
	equipe_mudou.emit()


func _inteiros(d: Dictionary) -> Dictionary:
	var r := {}
	for k: String in d:
		r[k] = int(d[k])
	return r


func _listas(d: Dictionary) -> Dictionary:
	var r := {}
	for k: String in d:
		var lista: Array[String] = []
		lista.assign(d[k])
		r[k] = lista
	return r
