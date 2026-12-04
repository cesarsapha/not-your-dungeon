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

var lbl_titulo: Label
var lbl_lista: Label
var lbl_detalhe: Label
var lbl_rodape: Label
var icone: TextureRect
var retrato: TextureRect


func _ready() -> void:
	layer = 20
	var fundo := ColorRect.new()
	fundo.color = Color(0, 0, 0, 0.5)
	fundo.size = Vector2(1280, 720)
	add_child(fundo)
	var painel := Panel.new()
	painel.position = Vector2(90, 60)
	painel.size = Vector2(1100, 600)
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.09, 0.07, 0.06, 0.97)
	estilo.border_color = Color(0.65, 0.5, 0.3)
	estilo.set_border_width_all(3)
	painel.add_theme_stylebox_override("panel", estilo)
	add_child(painel)

	retrato = TextureRect.new()
	retrato.position = Vector2(20, 20)
	retrato.size = Vector2(120, 120)
	retrato.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	retrato.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	retrato.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	retrato.texture = CaixaDialogo.retrato("Kobold")
	painel.add_child(retrato)

	lbl_titulo = _label(painel, Vector2(160, 24), Vector2(900, 100), 22)
	lbl_lista = _label(painel, Vector2(30, 160), Vector2(520, 360), 20)
	lbl_detalhe = _label(painel, Vector2(580, 160), Vector2(480, 360), 19)
	lbl_detalhe.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	icone = TextureRect.new()
	icone.position = Vector2(990, 150)
	icone.size = Vector2(80, 80)
	icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	painel.add_child(icone)
	lbl_rodape = _label(painel, Vector2(30, 540), Vector2(1040, 40), 17)
	lbl_rodape.modulate = Color(0.85, 0.8, 0.75)
	_desenhar()


func _label(pai: Node, pos: Vector2, tamanho: Vector2, fonte: int) -> Label:
	var l := Label.new()
	l.position = pos
	l.size = tamanho
	l.add_theme_font_size_override("font_size", fonte)
	pai.add_child(l)
	return l


func _atualizar_lista() -> void:
	lista.clear()
	if vendendo:
		for tipo in ["consumivel", "arma", "armadura", "acessorio"]:
			lista.append_array(Progresso.itens_do_tipo(tipo))
	else:
		lista.assign(ESTOQUE)
	indice = clampi(indice, 0, maxi(0, lista.size() - 1))


func _desenhar(fala := "") -> void:
	_atualizar_lista()
	var abas := "[COMPRAR]    Vender " if not vendendo else " Comprar    [VENDER]"
	lbl_titulo.text = "KOBOLDS COMERCIANTES        Moedas: %d\n%s\n%s" % [Progresso.dinheiro, abas,
		fala if fala != "" else "\"Tudo pela metade do dobro do preço, sss!\""]
	var t := ""
	for i in lista.size():
		var id := lista[i]
		var preco := CatalogoItens.preco_venda(id) if vendendo else CatalogoItens.preco(id)
		var qtd := Progresso.quantidade_de(id)
		t += ("> " if i == indice else "   ") + "%-24s %4d moedas" % [CatalogoItens.nome(id), preco]
		t += ("   (tem %d)" % qtd if qtd > 0 else "") + "\n"
	lbl_lista.text = t if t != "" else "Nada para vender."
	icone.texture = null
	lbl_detalhe.text = ""
	if not lista.is_empty():
		var id := lista[indice]
		var d := CatalogoItens.dados(id)
		lbl_detalhe.text = "%s\n%s\n\n%s" % [d.nome, CatalogoItens.texto_bonus(id), d.descricao]
		icone.texture = CatalogoItens.icone(id)
	lbl_rodape.text = "Esquerda/direita: comprar ou vender   Z: confirmar   X: sair"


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
