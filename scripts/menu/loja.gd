class_name Loja
extends CanvasLayer
## Loja dos kobolds comerciantes (Fase 1.2, Tela 3).
## Comprar: gasta as moedas da exploração. Vender: os kobolds pagam metade do preço.
## Os itens comprados vão para a bolsa (Progresso); equipamentos são vestidos no menu [C].
##
## Controles: esquerda/direita trocam Comprar/Vender, cima/baixo escolhem, Z confirma, X sai.

signal fechou

## Estoque dos kobolds (ids de scripts/comum/catalogo_itens.gd). Estoque sem limite.
const ESTOQUE := ["pocao", "eter", "machado_guerra", "cajado_cristal", "escudo_ferro", "anel_veloz", "talisma_arcano"]

var vendendo := false
var indice := 0
var lista: Array[String] = []

const POS_PAINEL := Vector2(60, 34)
const TAMANHO_PAINEL := Vector2(1160, 652)
const LINHAS_VISIVEIS := 7

## Fala atual do vendedor (muda depois de comprar/vender).
var fala_atual := ""
var painel: Panel
var conteudo: Control


## Música da sala antes da loja abrir (volta ao fechar).
var _musica_anterior := ""


func _ready() -> void:
	layer = 20
	_musica_anterior = Sons.musica_atual()
	Sons.tocar_musica("kobolds", 0.8)
	tree_exiting.connect(func() -> void:
		if _musica_anterior != "":
			Sons.tocar_musica(_musica_anterior, 1.0))
	EstiloUI.fundo_escuro(self, 0.6)
	painel = EstiloUI.painel(self, POS_PAINEL, TAMANHO_PAINEL)
	conteudo = Control.new()
	conteudo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	painel.add_child(conteudo)
	painel.modulate.a = 0.0
	create_tween().tween_property(painel, "modulate:a", 1.0, 0.15)
	_desenhar()


func _atualizar_lista() -> void:
	lista.clear()
	if vendendo:
		for tipo in ["consumivel", "arma", "armadura", "acessorio"]:
			lista.append_array(Progresso.itens_do_tipo(tipo))
	else:
		lista.assign(ESTOQUE)
	indice = clampi(indice, 0, maxi(0, lista.size() - 1))


func _preco(id: String) -> int:
	return CatalogoItens.preco_venda(id) if vendendo else CatalogoItens.preco(id)


func _desenhar(fala := "") -> void:
	if fala != "":
		fala_atual = fala
	_atualizar_lista()
	# Tira da tela agora e apaga depois: o botão sob o mouse pode estar no meio
	# do próprio sinal (mouse_entered), e apagá-lo na hora fechava o jogo.
	for filho in conteudo.get_children():
		conteudo.remove_child(filho)
		filho.queue_free()
	_cabecalho()
	_lista_itens()
	if not lista.is_empty():
		_detalhe(lista[indice])
	_rodape()


func _cabecalho() -> void:
	EstiloUI.espaco_item(conteudo, Vector2(28, 22), 112, CaixaDialogo.retrato("Kobold"), false, EstiloUI.OURO)
	EstiloUI.rotulo(conteudo, "KOBOLDS COMERCIANTES", Vector2(158, 22), Vector2(520, 34), 26, EstiloUI.OURO, 5)
	# Balão de fala do vendedor
	var balao := EstiloUI.quadro(conteudo, Vector2(158, 62), Vector2(640, 40))
	var texto := fala_atual if fala_atual != "" else "\"Tudo pela metade do dobro do preço, sss!\""
	EstiloUI.rotulo(balao, texto, Vector2(14, 0), Vector2(612, 40), 16, EstiloUI.PERGAMINHO, 3)
	# Guias Comprar / Vender
	for i in 2:
		var ativa := (i == 1) == vendendo
		var guia := EstiloUI.quadro(conteudo, Vector2(158 + i * 150, 110), Vector2(140, 34), ativa)
		EstiloUI.rotulo(guia, ["COMPRAR", "VENDER"][i], Vector2.ZERO, guia.size, 16,
			EstiloUI.OURO if ativa else EstiloUI.APAGADO, 3, HORIZONTAL_ALIGNMENT_CENTER)
	# Moedas
	var caixa := EstiloUI.quadro(conteudo, Vector2(TAMANHO_PAINEL.x - 198, 22), Vector2(170, 42))
	EstiloUI.icone(caixa, CatalogoItens.icone("moeda"), Vector2(8, 3), 36)
	EstiloUI.rotulo(caixa, str(Progresso.dinheiro), Vector2(44, 0), Vector2(116, 42), 22, EstiloUI.OURO, 4, HORIZONTAL_ALIGNMENT_RIGHT)
	EstiloUI.divisoria(conteudo, Vector2(24, 158), TAMANHO_PAINEL.x - 48)


func _lista_itens() -> void:
	var x := 28.0
	var largura := 560.0
	if lista.is_empty():
		var vazio := EstiloUI.quadro(conteudo, Vector2(x, 174), Vector2(largura, 90))
		EstiloUI.rotulo(vazio, "Nada para vender.", Vector2.ZERO, vazio.size, 17, EstiloUI.APAGADO, 3, HORIZONTAL_ALIGNMENT_CENTER)
		return
	var inicio := clampi(indice - LINHAS_VISIVEIS / 2, 0, maxi(0, lista.size() - LINHAS_VISIVEIS))
	for n in range(inicio, mini(lista.size(), inicio + LINHAS_VISIVEIS)):
		var id := lista[n]
		var tipo := CatalogoItens.tipo(id)
		var cor_tipo: Color = EstiloUI.CORES_TIPO.get(tipo, EstiloUI.BRONZE)
		var linha := EstiloUI.quadro(conteudo, Vector2(x, 174 + (n - inicio) * 56), Vector2(largura, 50), n == indice)
		EstiloUI.espaco_item(linha, Vector2(5, 5), 40, CatalogoItens.icone(id), false, Color(cor_tipo, 0.6))
		EstiloUI.rotulo(linha, CatalogoItens.nome(id), Vector2(56, 0), Vector2(250, 50), 17, EstiloUI.TEXTO, 3)
		var qtd := Progresso.quantidade_de(id)
		if qtd > 0:
			EstiloUI.rotulo(linha, "tem %d" % qtd, Vector2(300, 0), Vector2(90, 50), 13, EstiloUI.APAGADO, 2)
		var pode := vendendo or Progresso.dinheiro >= _preco(id)
		EstiloUI.icone(linha, CatalogoItens.icone("moeda"), Vector2(largura - 104, 13), 24)
		EstiloUI.rotulo(linha, str(_preco(id)), Vector2(largura - 76, 0), Vector2(62, 50), 18,
			EstiloUI.OURO if pode else EstiloUI.PENALIDADE, 3, HORIZONTAL_ALIGNMENT_RIGHT)
	if inicio > 0:
		conteudo.add_child(EstiloUI.losango(Vector2(x + largura / 2.0, 168), 8, EstiloUI.OURO))
	if inicio + LINHAS_VISIVEIS < lista.size():
		conteudo.add_child(EstiloUI.losango(Vector2(x + largura / 2.0, 174 + LINHAS_VISIVEIS * 56), 8, EstiloUI.OURO))


func _detalhe(id: String) -> void:
	var x := 610.0
	var largura := TAMANHO_PAINEL.x - x - 28
	var d := CatalogoItens.dados(id)
	var tipo := CatalogoItens.tipo(id)
	var cor_tipo: Color = EstiloUI.CORES_TIPO.get(tipo, EstiloUI.BRONZE)
	var caixa := EstiloUI.quadro(conteudo, Vector2(x, 174), Vector2(largura, 404))
	EstiloUI.aura(caixa, Vector2(80, 80), 66, Color(cor_tipo, 0.3))
	EstiloUI.espaco_item(caixa, Vector2(26, 26), 108, CatalogoItens.icone(id), false, Color(cor_tipo, 0.8))
	EstiloUI.rotulo(caixa, str(d.get("nome", id)), Vector2(152, 26), Vector2(largura - 166, 34), 24, EstiloUI.OURO, 5)
	EstiloUI.etiqueta(caixa, EstiloUI.NOMES_TIPO.get(tipo, tipo), Vector2(154, 66), cor_tipo, 13)
	var bonus := CatalogoItens.texto_bonus(id)
	if d.has("cura_hp"):
		bonus = "Recupera %d HP" % int(d.cura_hp)
	elif d.has("cura_mp"):
		bonus = "Recupera %d MP" % int(d.cura_mp)
	EstiloUI.rotulo(caixa, bonus, Vector2(154, 98), Vector2(largura - 170, 26), 16, EstiloUI.BONUS, 3)
	EstiloUI.divisoria(caixa, Vector2(20, 150), largura - 40)
	EstiloUI.paragrafo(caixa, str(d.get("descricao", "")), Vector2(20, 166), largura - 40, 16)
	# Resumo do negócio
	var resumo := EstiloUI.quadro(caixa, Vector2(16, 310), Vector2(largura - 32, 78))
	var preco := _preco(id)
	var depois := Progresso.dinheiro + preco if vendendo else Progresso.dinheiro - preco
	EstiloUI.rotulo(resumo, "Os kobolds pagam" if vendendo else "Preço", Vector2(14, 6), Vector2(200, 30), 15, EstiloUI.APAGADO, 2)
	EstiloUI.rotulo(resumo, "%d moedas" % preco, Vector2(200, 6), Vector2(largura - 260, 30), 17, EstiloUI.OURO, 3, HORIZONTAL_ALIGNMENT_RIGHT)
	EstiloUI.rotulo(resumo, "Suas moedas depois", Vector2(14, 40), Vector2(200, 30), 15, EstiloUI.APAGADO, 2)
	EstiloUI.rotulo(resumo, str(depois) if depois >= 0 else "insuficientes", Vector2(200, 40), Vector2(largura - 260, 30), 17,
		EstiloUI.TEXTO if depois >= 0 else EstiloUI.PENALIDADE, 3, HORIZONTAL_ALIGNMENT_RIGHT)


func _rodape() -> void:
	var y := TAMANHO_PAINEL.y - 56
	EstiloUI.divisoria(conteudo, Vector2(24, y - 10), TAMANHO_PAINEL.x - 48)
	var x := 30.0
	x = EstiloUI.dica_tecla(conteudo, x, y, "← →", "Comprar / vender")
	x = EstiloUI.dica_tecla(conteudo, x, y, "↑ ↓", "Escolher")
	x = EstiloUI.dica_tecla(conteudo, x, y, "Z", "Vender" if vendendo else "Comprar")
	EstiloUI.dica_tecla(conteudo, x, y, "X", "Sair")


func _unhandled_input(evento: InputEvent) -> void:
	if not evento is InputEventKey or not evento.pressed or evento.echo:
		return
	get_viewport().set_input_as_handled()
	if evento.is_action_pressed("voltar"):
		Sons.tocar("menu_voltar", 0.0, 0.0)
		fechou.emit()
		queue_free()
	elif evento.is_action_pressed("confirmar"):
		_confirmar()
	elif _tecla(evento, "ui_up", KEY_W) and not lista.is_empty():
		indice = posmod(indice - 1, lista.size())
		Sons.tocar("menu_mover", 0.0, 0.0)
		_desenhar()
	elif _tecla(evento, "ui_down", KEY_S) and not lista.is_empty():
		indice = posmod(indice + 1, lista.size())
		Sons.tocar("menu_mover", 0.0, 0.0)
		_desenhar()
	elif _tecla(evento, "ui_left", KEY_A) or _tecla(evento, "ui_right", KEY_D):
		vendendo = not vendendo
		indice = 0
		Sons.tocar("menu_mover", 0.0, 0.0)
		_desenhar()


func _tecla(evento: InputEvent, acao: String, tecla: Key) -> bool:
	return evento.is_action_pressed(acao) or (evento is InputEventKey and evento.physical_keycode == tecla)


func _confirmar() -> void:
	if lista.is_empty():
		Sons.tocar("menu_erro", 0.0, 0.0)
		return
	var id := lista[indice]
	if vendendo:
		if Progresso.remover_item(id):
			Progresso.ganhar_dinheiro(CatalogoItens.preco_venda(id))
			Sons.tocar("compra", 0.0, 0.0)
			_desenhar("\"Negócio fechado! Volte sempre, sss.\"")
		return
	if Progresso.gastar(CatalogoItens.preco(id)):
		Progresso.adicionar_item(id)
		Sons.tocar("compra", 0.0, 0.0)
		var fala := "\"Boa escolha! Equipe no menu [C], sss.\"" if CatalogoItens.eh_equipamento(id) else "\"Que dure até a próxima briga!\""
		_desenhar(fala)
	else:
		Sons.tocar("menu_erro", 0.0, 0.0)
		_desenhar("\"Moedas insuficientes, monstrinho. Procure mais pelos corredores.\"")


## Usado pelo teste automático: compra um item, se der.
func comprar(id: String) -> bool:
	if Progresso.gastar(CatalogoItens.preco(id)):
		Progresso.adicionar_item(id)
		return true
	return false
