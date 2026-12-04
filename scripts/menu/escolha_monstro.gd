class_name EscolhaMonstro
extends CanvasLayer
## Janela pequena para escolher um monstro da equipe (ex.: quem aprende o pergaminho que
## acabou de ser pego). Visual de scripts/menu/estilo_ui.gd.
##
## Uso:  var janela := EscolhaMonstro.criar("Quem vai aprender Estilhaço de Cristal?", detalhes)
##       add_child(janela)
##       var nome: String = await janela.escolheu      # "" = guardar / cancelar
##
## `detalhes`: nome -> texto curto mostrado ao lado de cada monstro (opcional).
## `texto_cancelar`: última opção (ex.: "Guardar na bolsa"); "" para não mostrar.
## Controles: cima/baixo escolhem, Z confirma, X cancela. No teste automático escolhe o 1º.

signal escolheu(nome: String)

var titulo := ""
var detalhes := {}
var texto_cancelar := "Guardar na bolsa"
var opcoes: Array[String] = []
var indice := 0
var painel: Panel
var conteudo: Control


static func criar(titulo_janela: String, detalhes_monstros := {}, cancelar := "Guardar na bolsa") -> EscolhaMonstro:
	var j := EscolhaMonstro.new()
	j.titulo = titulo_janela
	j.detalhes = detalhes_monstros
	j.texto_cancelar = cancelar
	return j


func _ready() -> void:
	layer = 25
	opcoes.assign(Progresso.equipe)
	if texto_cancelar != "":
		opcoes.append("")
	EstiloUI.fundo_escuro(self, 0.45)
	var altura := 96.0 + opcoes.size() * 64.0
	painel = EstiloUI.painel(self, Vector2(400, 360 - altura / 2.0), Vector2(480, altura))
	conteudo = Control.new()
	conteudo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	painel.add_child(conteudo)
	_desenhar()
	if "--autoteste" in OS.get_cmdline_user_args():
		await get_tree().create_timer(0.3).timeout
		_confirmar()


func _desenhar() -> void:
	# Tira da tela agora e apaga depois: o botão sob o mouse pode estar no meio
	# do próprio sinal (mouse_entered), e apagá-lo na hora fechava o jogo.
	for filho in conteudo.get_children():
		conteudo.remove_child(filho)
		filho.queue_free()
	EstiloUI.rotulo(conteudo, titulo, Vector2(24, 16), Vector2(432, 30), 18, EstiloUI.OURO, 4)
	EstiloUI.divisoria(conteudo, Vector2(20, 54), 440)
	for i in opcoes.size():
		var nome := opcoes[i]
		var linha := EstiloUI.quadro(conteudo, Vector2(24, 70 + i * 64), Vector2(432, 56), i == indice)
		if nome == "":
			EstiloUI.rotulo(linha, texto_cancelar, Vector2.ZERO, linha.size, 17, EstiloUI.APAGADO, 3, HORIZONTAL_ALIGNMENT_CENTER)
			continue
		EstiloUI.espaco_item(linha, Vector2(6, 4), 48, CaixaDialogo.retrato(nome))
		EstiloUI.rotulo(linha, nome.to_upper(), Vector2(66, 0), Vector2(160, 56), 19,
			EstiloUI.OURO if i == indice else EstiloUI.TEXTO)
		EstiloUI.rotulo(linha, str(detalhes.get(nome, "")), Vector2(200, 0), Vector2(220, 56), 14,
			EstiloUI.CRISTAL, 2, HORIZONTAL_ALIGNMENT_RIGHT)


func _unhandled_input(evento: InputEvent) -> void:
	if not evento is InputEventKey or not evento.pressed or evento.echo:
		return
	get_viewport().set_input_as_handled()
	if evento.is_action_pressed("confirmar"):
		_confirmar()
	elif evento.is_action_pressed("voltar") and texto_cancelar != "":
		Sons.tocar("menu_voltar", 0.0, 0.0)
		_fechar("")
	elif evento.is_action_pressed("ui_up") or (evento as InputEventKey).physical_keycode == KEY_W:
		indice = posmod(indice - 1, opcoes.size())
		Sons.tocar("menu_mover", 0.0, 0.0)
		_desenhar()
	elif evento.is_action_pressed("ui_down") or (evento as InputEventKey).physical_keycode == KEY_S:
		indice = posmod(indice + 1, opcoes.size())
		Sons.tocar("menu_mover", 0.0, 0.0)
		_desenhar()


func _confirmar() -> void:
	Sons.tocar("menu_confirmar", 0.0, 0.0)
	_fechar(opcoes[indice])


func _fechar(nome: String) -> void:
	set_process_unhandled_input(false)
	escolheu.emit(nome)
	queue_free()
