extends Node
## Autoload "Progresso": tudo o que precisa sobreviver às trocas de cena.
## Dinheiro, inventário, equipamentos, magias aprendidas, equipe recrutada,
## MP atual de cada monstro e marcas de progresso das salas (baús abertos, moedas pegas...).
##
## As salas da Fase 1.1 continuam usando os metadados da SceneTree (get_tree().get_meta),
## como antes; as fases novas usam Progresso.marcar()/tem().
## Jogo novo (tela inicial ou fim da demonstração): Progresso.reiniciar().
##
## Uso:  Progresso.ganhar_dinheiro(10)
##       Progresso.adicionar_item("pocao")
##       Progresso.equipar("Spike", "espada_enferrujada")
##       Progresso.aprender_magia("Estilhaço de Cristal")
##       Progresso.dados_personagem("Thyr")   -> DadosUnidade com bônus e magias aplicados

signal dinheiro_mudou(valor: int)
signal equipe_mudou

## Máximo de magias equipadas por monstro (GDD, página 07).
const MAX_MAGIAS := 4
## Fração do MP perdido que volta depois de cada combate (GDD: "recuperação parcial").
const RECUPERACAO_MP := 0.5
## Itens com que um jogo novo começa (as 2 poções que o combate de resgate já dava).
const ITENS_INICIAIS := {"pocao": 2}

var dinheiro := 0
## id do item -> quantidade (consumíveis e equipamentos guardados, não equipados).
var itens := {}
## Monstros recrutados, na ordem em que aparecem no combate.
var equipe: Array[String] = ["Spike"]
## personagem -> { "arma": id, "armadura": id, "acessorio": id } ("" = vazio)
var equipados := {}
## Magias aprendidas pela equipe com pergaminhos (qualquer monstro pode equipá-las).
var grimorio: Array[String] = []
## personagem -> Array[String] com as magias equipadas (até MAX_MAGIAS).
var magias_equipadas := {}
## personagem -> MP atual. Sem registro = MP cheio.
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
	magias_equipadas = {}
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
	if CatalogoItens.tipo(id) == "pergaminho":
		# Pergaminho é lido na hora: ensina a magia em vez de ir para a bolsa
		aprender_magia(str(CatalogoItens.dados(id).magia))
		return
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

## Aprende uma magia (pergaminho). Quem tiver espaço livre já a equipa.
func aprender_magia(nome_magia: String) -> void:
	if nome_magia in grimorio:
		return
	grimorio.append(nome_magia)
	for personagem in equipe:
		_preparar_personagem(personagem)
		var lista: Array = magias_equipadas[personagem]
		if lista.size() < MAX_MAGIAS and not nome_magia in lista:
			lista.append(nome_magia)


## Magias que o personagem pode equipar: as inatas e as do grimório da equipe.
func magias_conhecidas(personagem: String) -> Array[String]:
	var lista: Array[String] = []
	for m in BancoDados.magias_inatas(personagem):
		lista.append(m)
	for m in grimorio:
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


# ---------------------------------------------------------------- MP

func mp_de(personagem: String) -> int:
	var maximo := dados_personagem(personagem).mp_max
	return mini(int(mp_atual.get(personagem, maximo)), maximo)


## Chamado no fim de um combate vencido: guarda o MP e devolve parte do que foi gasto.
func registrar_mp_pos_combate(personagem: String, mp_final: int, mp_max: int) -> void:
	var recuperado := ceili((mp_max - mp_final) * RECUPERACAO_MP)
	mp_atual[personagem] = mini(mp_max, mp_final + recuperado)


## Ponto de descanso: MP cheio para todos (o HP já começa cheio a cada combate).
func descansar() -> void:
	mp_atual.clear()


func _limitar_mp(personagem: String) -> void:
	if mp_atual.has(personagem):
		mp_atual[personagem] = mini(int(mp_atual[personagem]), dados_personagem(personagem).mp_max)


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
