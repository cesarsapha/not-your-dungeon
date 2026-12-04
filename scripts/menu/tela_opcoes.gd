class_name TelaOpcoes
extends CanvasLayer
## Tela de opções (tela inicial e menu de pausa), no visual dos menus:
##   Tela cheia        Janela / Tela cheia (também F11 ou Alt+Enter em qualquer lugar)
##   Música            volume de 0 a 10
##   Efeitos sonoros   volume de 0 a 10 (toca um som de amostra ao mudar)
## As opções ficam em user://configuracoes.cfg (autoload Configuracoes).
##
## Controles: cima/baixo escolhem a linha, esquerda/direita (ou A/D) mudam o valor,
## Z alterna a tela cheia, X ou Esc voltam. Com o mouse: clique nos segmentos da barra.

signal fechou

const LARGURA := 720.0
const LINHAS := [["tela_cheia", "Tela cheia"], ["musica", "Música"], ["efeitos", "Efeitos sonoros"], ["voltar", "Voltar"]]

var indice := 0
var fechando := false
var painel: Panel
var conteudo: Control
var tamanho := Vector2(LARGURA, 0)


func _ready() -> void:
	layer = 72
	process_mode = Node.PROCESS_MODE_ALWAYS
	tamanho.y = 100.0 + (LINHAS.size() - 1) * 74.0 + 50.0 + 72.0
	var pos := (Vector2(1280, 720) - tamanho) / 2.0
	EstiloUI.fundo_escuro(self, 0.72)
	painel = EstiloUI.painel(self, pos, tamanho)
	conteudo = Control.new()
	conteudo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	painel.add_child(conteudo)
	painel.modulate.a = 0.0
	create_tween().tween_property(painel, "modulate:a", 1.0, 0.15)
	Configuracoes.mudou.connect(_desenhar)
	_desenhar()


func _desenhar() -> void:
	# O botão sob o mouse pode estar no meio do próprio sinal: apaga depois
	for filho in conteudo.get_children():
		conteudo.remove_child(filho)
		filho.queue_free()
	EstiloUI.rotulo(conteudo, "OPÇÕES", Vector2(30, 18), Vector2(400, 40), 28, EstiloUI.OURO, 6)
	EstiloUI.rotulo(conteudo, "As opções valem para todas as partidas.", Vector2(30, 52), Vector2(600, 24), 15,
		EstiloUI.APAGADO, 3)
	EstiloUI.divisoria(conteudo, Vector2(24, 84), LARGURA - 48)
	for i in LINHAS.size():
		_linha(i, 100.0 + i * 74.0)
	var dica := Control.new()
	dica.mouse_filter = Control.MOUSE_FILTER_IGNORE
	conteudo.add_child(dica)
	var x := EstiloUI.dica_tecla(dica, 0, 0, "←→", "Mudar")
	x = EstiloUI.dica_tecla(dica, x, 0, "Z", "Confirmar")
	x = EstiloUI.dica_tecla(dica, x, 0, "X", "Voltar")
	x = EstiloUI.dica_tecla(dica, x, 0, "F11", "Tela cheia")
	dica.position = Vector2((LARGURA - x + 14) / 2.0, tamanho.y - 46)


func _linha(i: int, y: float) -> void:
	var id: String = LINHAS[i][0]
	var escolhida := i == indice
	var altura := 62.0 if id != "voltar" else 50.0
	var largura := LARGURA - 60.0 if id != "voltar" else 260.0
	var x0 := 30.0 if id != "voltar" else (LARGURA - 260.0) / 2.0
	var linha := EstiloUI.quadro(conteudo, Vector2(x0, y), Vector2(largura, altura), escolhida)
	linha.mouse_filter = Control.MOUSE_FILTER_STOP
	linha.mouse_entered.connect(_passar_mouse.bind(i))
	linha.gui_input.connect(_clique_linha.bind(i))
	var cor := EstiloUI.OURO if escolhida else EstiloUI.TEXTO
	if id == "voltar":
		EstiloUI.rotulo(linha, "Voltar", Vector2.ZERO, linha.size, 19, cor, 4, HORIZONTAL_ALIGNMENT_CENTER)
		return
	if escolhida:
		linha.add_child(EstiloUI.losango(Vector2(0, altura / 2.0), 11, EstiloUI.CRISTAL))
	EstiloUI.rotulo(linha, LINHAS[i][1], Vector2(24, 0), Vector2(220, altura), 19, cor, 4)
	match id:
		"tela_cheia":
			_escolha_dupla(linha, ["Janela", "Tela cheia"], 1 if Configuracoes.tela_cheia else 0)
		"musica":
			_barra(linha, Configuracoes.volume_musica, "musica")
		"efeitos":
			_barra(linha, Configuracoes.volume_efeitos, "efeitos")


func _escolha_dupla(linha: Panel, textos: Array, ativo: int) -> void:
	for k in textos.size():
		var chip := Panel.new()
		chip.position = Vector2(300 + k * 160, 13)
		chip.size = Vector2(148, 36)
		chip.mouse_filter = Control.MOUSE_FILTER_STOP
		chip.gui_input.connect(_clique_tela_cheia.bind(k == 1))
		var ligado := k == ativo
		chip.add_theme_stylebox_override("panel", EstiloUI.caixa(
			Color(EstiloUI.OURO, 0.22) if ligado else Color(0.1, 0.09, 0.12, 0.9),
			EstiloUI.OURO if ligado else Color(EstiloUI.BRONZE, 0.5), 2, 4))
		linha.add_child(chip)
		EstiloUI.rotulo(chip, textos[k], Vector2.ZERO, chip.size, 16, EstiloUI.OURO if ligado else EstiloUI.APAGADO, 3,
			HORIZONTAL_ALIGNMENT_CENTER)


func _barra(linha: Panel, valor: int, qual: String) -> void:
	for k in Configuracoes.MAXIMO:
		var seg := Panel.new()
		seg.position = Vector2(300 + k * 27, 16)
		seg.size = Vector2(22, 30)
		seg.mouse_filter = Control.MOUSE_FILTER_STOP
		seg.gui_input.connect(_clique_segmento.bind(qual, k + 1))
		var cheio := k < valor
		var cor := EstiloUI.CRISTAL.lerp(EstiloUI.OURO, k / 9.0)
		seg.add_theme_stylebox_override("panel", EstiloUI.caixa(
			Color(cor, 0.85) if cheio else Color(0.1, 0.09, 0.12, 0.9), Color(cor, 0.9) if cheio else Color(EstiloUI.BRONZE, 0.4), 1, 2))
		linha.add_child(seg)
	var texto := "Mudo" if valor == 0 else "%d" % valor
	EstiloUI.rotulo(linha, texto, Vector2(580, 0), Vector2(70, 62), 18, EstiloUI.OURO, 4, HORIZONTAL_ALIGNMENT_RIGHT)


# ---------------------------------------------------------------- Controle

func _unhandled_input(evento: InputEvent) -> void:
	if fechando or not evento is InputEventKey or not evento.pressed:
		return
	var tecla := evento as InputEventKey
	get_viewport().set_input_as_handled()
	if evento.is_echo() and not (evento.is_action_pressed("ui_left") or evento.is_action_pressed("ui_right")):
		return
	if evento.is_action_pressed("voltar") or evento.is_action_pressed("pausa"):
		fechar()
	elif evento.is_action_pressed("confirmar") or evento.is_action_pressed("ui_accept"):
		_confirmar()
	elif evento.is_action_pressed("ui_up") or tecla.physical_keycode == KEY_W:
		_mover(-1)
	elif evento.is_action_pressed("ui_down") or tecla.physical_keycode == KEY_S:
		_mover(1)
	elif evento.is_action_pressed("ui_left") or tecla.physical_keycode == KEY_A:
		_mudar(-1)
	elif evento.is_action_pressed("ui_right") or tecla.physical_keycode == KEY_D:
		_mudar(1)


func _mover(passo: int) -> void:
	indice = posmod(indice + passo, LINHAS.size())
	Sons.tocar("menu_mover", 0.0, 0.0)
	_desenhar()


func _mudar(passo: int) -> void:
	match LINHAS[indice][0]:
		"tela_cheia":
			Configuracoes.definir_tela_cheia(passo > 0)
			Sons.tocar("menu_mover", 0.0, 0.0)
		"musica":
			Configuracoes.definir_volume_musica(Configuracoes.volume_musica + passo)
			Sons.tocar("menu_mover", 0.0, 0.0)
		"efeitos":
			Configuracoes.definir_volume_efeitos(Configuracoes.volume_efeitos + passo)
			Sons.tocar("moeda", 0.0, 0.0)      # amostra do volume novo


func _confirmar() -> void:
	match LINHAS[indice][0]:
		"tela_cheia":
			Sons.tocar("menu_confirmar", 0.0, 0.0)
			Configuracoes.definir_tela_cheia(not Configuracoes.tela_cheia)
		"voltar":
			fechar()
		_:
			_mudar(1)


func _passar_mouse(i: int) -> void:
	if i != indice and not fechando:
		indice = i
		Sons.tocar("menu_mover", 0.0, 0.0)
		_desenhar.call_deferred()


func _clicou(evento: InputEvent) -> bool:
	return evento is InputEventMouseButton and evento.pressed and evento.button_index == MOUSE_BUTTON_LEFT


func _clique_linha(evento: InputEvent, i: int) -> void:
	if _clicou(evento) and LINHAS[i][0] == "voltar":
		fechar()


func _clique_tela_cheia(evento: InputEvent, ligada: bool) -> void:
	if _clicou(evento):
		Sons.tocar("menu_confirmar", 0.0, 0.0)
		Configuracoes.definir_tela_cheia.call_deferred(ligada)


func _clique_segmento(evento: InputEvent, qual: String, valor: int) -> void:
	if not _clicou(evento):
		return
	# Clicar no segmento que já é o último cheio zera (mudo)
	if qual == "musica":
		var novo := 0 if valor == Configuracoes.volume_musica and valor == 1 else valor
		Configuracoes.definir_volume_musica.call_deferred(novo)
		Sons.tocar("menu_mover", 0.0, 0.0)
	else:
		var novo := 0 if valor == Configuracoes.volume_efeitos and valor == 1 else valor
		Configuracoes.definir_volume_efeitos.call_deferred(novo)
		Sons.tocar("moeda", 0.0, 0.0)


func fechar() -> void:
	if fechando:
		return
	fechando = true
	Sons.tocar("menu_voltar", 0.0, 0.0)
	fechou.emit()
	queue_free()
