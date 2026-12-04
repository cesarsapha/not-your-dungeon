class_name TelaSaves
extends CanvasLayer
## Tela dos espaços de save (scripts/comum/salvamento.gd), no visual dos menus.
##   modo "salvar"   (Esc > Salvar jogo): os 3 espaços manuais; Z num espaço vazio salva,
##                   num ocupado pergunta se sobrescreve. Também dá para excluir.
##   modo "carregar" (tela inicial e Esc > Carregar jogo): o automático e os 3 manuais;
##                   Z abre Carregar / Excluir.
## Cada espaço mostra a equipe (retratos), a sala, a data e as moedas.
## Excluir e sobrescrever sempre pedem confirmação (começando no "Não").
##
## Uso:  var tela := TelaSaves.criar("salvar")
##       get_tree().root.add_child(tela)
##       var carregou: bool = await tela.fechou
## Controles: cima/baixo escolhem, Z confirma, X ou Esc voltam. Também funciona com o mouse.

signal fechou(carregou: bool)

const LARGURA_PAINEL := 820.0
const ALTURA_LINHA := 100.0
const PASSO_LINHA := 110.0

var modo := "carregar"
var slots: Array[String] = []
var indice := 0
## "lista", "acoes" (janela com as ações do espaço) ou "confirmar" (Sim / Não).
var estado := "lista"
var acoes: Array = []
var indice_acao := 0
## O que está sendo confirmado: "sobrescrever" ou "excluir".
var confirmando := ""
var aviso := ""
var cor_aviso := EstiloUI.BONUS
## Algum save foi criado ou excluído (a tela inicial se atualiza ao fechar).
var mudou := false
var fechando := false

var painel: Panel
var conteudo: Control
## Tamanho e posição do painel: a altura acompanha o número de espaços.
var tamanho_painel := Vector2(LARGURA_PAINEL, 592)
var pos_painel := Vector2(230, 64)


static func criar(modo_tela: String) -> TelaSaves:
	var t := TelaSaves.new()
	t.modo = modo_tela
	return t


func _ready() -> void:
	layer = 70
	process_mode = Node.PROCESS_MODE_ALWAYS
	slots.assign(Salvamento.MANUAIS if modo == "salvar" else Salvamento.TODOS)
	if modo == "carregar":
		indice = maxi(0, slots.find(Salvamento.mais_recente()))
	tamanho_painel.y = 96.0 + slots.size() * PASSO_LINHA + 76.0
	pos_painel = Vector2((1280.0 - LARGURA_PAINEL) / 2.0, (720.0 - tamanho_painel.y) / 2.0)
	EstiloUI.fundo_escuro(self, 0.72)
	painel = EstiloUI.painel(self, pos_painel, tamanho_painel)
	conteudo = Control.new()
	conteudo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	painel.add_child(conteudo)
	painel.modulate.a = 0.0
	painel.position.y += 16
	var t := create_tween().set_parallel(true)
	t.tween_property(painel, "modulate:a", 1.0, 0.15)
	t.tween_property(painel, "position:y", pos_painel.y, 0.15)
	_desenhar()


# ---------------------------------------------------------------- Desenho

func _desenhar() -> void:
	# Tira da tela agora e apaga depois: o botão sob o mouse pode estar no meio
	# do próprio sinal (mouse_entered), e apagá-lo na hora fechava o jogo.
	for filho in conteudo.get_children():
		conteudo.remove_child(filho)
		filho.queue_free()
	var titulo := "SALVAR JOGO" if modo == "salvar" else "CARREGAR JOGO"
	EstiloUI.rotulo(conteudo, titulo, Vector2(30, 18), Vector2(400, 40), 28, EstiloUI.OURO, 6)
	var explicacao := "Escolha um espaço para guardar a partida." if modo == "salvar" \
		else "O jogo salva sozinho ao entrar em cada sala (espaço Automático)."
	EstiloUI.rotulo(conteudo, explicacao, Vector2(30, 52), Vector2(760, 24), 15, EstiloUI.APAGADO, 3)
	EstiloUI.divisoria(conteudo, Vector2(24, 82), tamanho_painel.x - 48)
	for i in slots.size():
		_desenhar_slot(i, 96.0 + i * PASSO_LINHA)
	_rodape()
	if estado != "lista":
		_desenhar_janela()


func _desenhar_slot(i: int, y: float) -> void:
	var slot := slots[i]
	var escolhido := i == indice
	var linha := EstiloUI.quadro(conteudo, Vector2(30, y), Vector2(760, ALTURA_LINHA), escolhido)
	linha.mouse_filter = Control.MOUSE_FILTER_STOP
	linha.mouse_entered.connect(_passar_mouse.bind(i))
	linha.gui_input.connect(_clique_slot.bind(i))
	if escolhido:
		linha.add_child(EstiloUI.losango(Vector2(0, ALTURA_LINHA / 2.0), 11, EstiloUI.CRISTAL))
	# Nome do espaço
	var cor_nome := EstiloUI.OURO if escolhido else EstiloUI.TEXTO
	EstiloUI.rotulo(linha, Salvamento.nome_slot(slot).to_upper(), Vector2(20, 12), Vector2(150, 28), 19, cor_nome, 4)
	if slot == Salvamento.AUTOMATICO:
		EstiloUI.etiqueta(linha, "AUTO", Vector2(20, 48), EstiloUI.CRISTAL, 12)
	var dados := Salvamento.ler(slot)
	if dados.is_empty():
		var vazio := "— Espaço vazio —" if not Salvamento.existe(slot) else "— Save danificado —"
		EstiloUI.rotulo(linha, vazio, Vector2(170, 0), Vector2(560, ALTURA_LINHA), 17, EstiloUI.APAGADO, 3,
			HORIZONTAL_ALIGNMENT_CENTER)
		return
	var progresso: Dictionary = dados.get("progresso", {})
	# Retratos da equipe
	var x := 170.0
	for nome in Array(progresso.get("equipe", ["Spike"])):
		EstiloUI.espaco_item(linha, Vector2(x, 21), 58, CaixaDialogo.retrato(str(nome)))
		x += 64.0
	# Sala e data
	EstiloUI.rotulo(linha, Salvamento.nome_sala(str(dados.get("sala", ""))), Vector2(374, 14), Vector2(260, 30), 19,
		EstiloUI.TEXTO, 4)
	EstiloUI.rotulo(linha, _formatar_data(str(dados.get("data", ""))), Vector2(374, 50), Vector2(260, 26), 15,
		EstiloUI.APAGADO, 3)
	# Moedas
	if ResourceLoader.exists("res://arte/ui/icones/moeda.png"):
		EstiloUI.icone(linha, load("res://arte/ui/icones/moeda.png"), Vector2(640, 34), 30)
	EstiloUI.rotulo(linha, str(int(progresso.get("dinheiro", 0))), Vector2(674, 30), Vector2(70, 36), 20, EstiloUI.OURO, 4)


## "2026-12-04 14:32:10" -> "04/12/2026  14:32"
func _formatar_data(data: String) -> String:
	var partes := data.split(" ")
	if partes.size() < 2:
		return data
	var d := partes[0].split("-")
	if d.size() < 3:
		return data
	return "%s/%s/%s   %s" % [d[2], d[1], d[0], partes[1].left(5)]


func _rodape() -> void:
	var y := tamanho_painel.y - 46
	if aviso != "":
		EstiloUI.rotulo(conteudo, aviso, Vector2(30, y - 34), Vector2(760, 26), 16, cor_aviso, 3,
			HORIZONTAL_ALIGNMENT_CENTER)
	var dica := Control.new()
	dica.mouse_filter = Control.MOUSE_FILTER_IGNORE
	conteudo.add_child(dica)
	var x := EstiloUI.dica_tecla(dica, 0, 0, "Z", "Escolher")
	x = EstiloUI.dica_tecla(dica, x, 0, "X", "Voltar")
	dica.position = Vector2((tamanho_painel.x - x + 14) / 2.0, y)


## Janela pequena por cima da lista: ações do espaço ou confirmação.
func _desenhar_janela() -> void:
	var sombra := ColorRect.new()
	sombra.color = Color(0, 0, 0, 0.55)
	sombra.size = tamanho_painel
	sombra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	conteudo.add_child(sombra)
	var pergunta := ""
	match confirmando:
		"sobrescrever":
			pergunta = "Substituir o save do %s pela partida atual?" % Salvamento.nome_slot(slots[indice])
		"excluir":
			pergunta = "Excluir o save do %s? Isso não pode ser desfeito." % Salvamento.nome_slot(slots[indice])
		_:
			pergunta = Salvamento.nome_slot(slots[indice])
	var altura := 92.0 + acoes.size() * 54.0
	var janela := EstiloUI.painel(conteudo, Vector2(210, (tamanho_painel.y - altura) / 2.0), Vector2(400, altura))
	EstiloUI.rotulo(janela, pergunta, Vector2(24, 16), Vector2(352, 56), 17,
		EstiloUI.OURO if confirmando == "" else EstiloUI.PERGAMINHO, 4, HORIZONTAL_ALIGNMENT_CENTER, true)
	for k in acoes.size():
		var escolhida := k == indice_acao
		var botao := EstiloUI.quadro(janela, Vector2(40, 78 + k * 54), Vector2(320, 44), escolhida)
		botao.mouse_filter = Control.MOUSE_FILTER_STOP
		botao.mouse_entered.connect(_passar_mouse_acao.bind(k))
		botao.gui_input.connect(_clique_acao.bind(k))
		var perigo: bool = acoes[k][0] in ["excluir", "sim"]
		var cor := EstiloUI.OURO if escolhida else EstiloUI.TEXTO
		if perigo and escolhida:
			cor = Color(1.0, 0.62, 0.5)
		EstiloUI.rotulo(botao, acoes[k][1], Vector2.ZERO, botao.size, 18, cor, 4, HORIZONTAL_ALIGNMENT_CENTER)


# ---------------------------------------------------------------- Controle

func _unhandled_input(evento: InputEvent) -> void:
	if fechando or not evento is InputEventKey or not evento.pressed or evento.echo:
		return
	get_viewport().set_input_as_handled()
	if evento.is_action_pressed("voltar") or evento.is_action_pressed("pausa"):
		_voltar()
	elif evento.is_action_pressed("confirmar") or evento.is_action_pressed("ui_accept"):
		_confirmar()
	elif evento.is_action_pressed("ui_up") or (evento as InputEventKey).physical_keycode == KEY_W:
		_mover(-1)
	elif evento.is_action_pressed("ui_down") or (evento as InputEventKey).physical_keycode == KEY_S:
		_mover(1)


func _mover(passo: int) -> void:
	if estado == "lista":
		indice = posmod(indice + passo, slots.size())
	else:
		indice_acao = posmod(indice_acao + passo, acoes.size())
	Sons.tocar("menu_mover", 0.0, 0.0)
	_desenhar()


func _passar_mouse(i: int) -> void:
	if estado == "lista" and i != indice and not fechando:
		indice = i
		Sons.tocar("menu_mover", 0.0, 0.0)
		_desenhar.call_deferred()


func _clique_slot(evento: InputEvent, i: int) -> void:
	if estado == "lista" and evento is InputEventMouseButton and evento.pressed and evento.button_index == MOUSE_BUTTON_LEFT:
		indice = i
		_confirmar()


func _passar_mouse_acao(k: int) -> void:
	if k != indice_acao and not fechando:
		indice_acao = k
		Sons.tocar("menu_mover", 0.0, 0.0)
		_desenhar.call_deferred()


func _clique_acao(evento: InputEvent, k: int) -> void:
	if evento is InputEventMouseButton and evento.pressed and evento.button_index == MOUSE_BUTTON_LEFT:
		indice_acao = k
		_confirmar()


func _confirmar() -> void:
	if fechando:
		return
	if estado == "lista":
		_escolher_slot()
	else:
		_executar(str(acoes[indice_acao][0]))


func _escolher_slot() -> void:
	var slot := slots[indice]
	var ocupado := Salvamento.existe(slot)
	aviso = ""
	if modo == "salvar" and not ocupado:
		_salvar(slot)
		return
	if modo == "carregar" and not ocupado:
		Sons.tocar("menu_erro", 0.0, 0.0)
		return
	Sons.tocar("menu_confirmar", 0.0, 0.0)
	if modo == "salvar":
		acoes = [["salvar", "Salvar aqui"], ["excluir", "Excluir save"], ["cancelar", "Cancelar"]]
	elif Salvamento.ler(slot).is_empty():
		acoes = [["excluir", "Excluir save"], ["cancelar", "Cancelar"]]
	else:
		acoes = [["carregar", "Carregar"], ["excluir", "Excluir save"], ["cancelar", "Cancelar"]]
	estado = "acoes"
	confirmando = ""
	indice_acao = 0
	_desenhar()


func _executar(id: String) -> void:
	var slot := slots[indice]
	match id:
		"salvar":
			_perguntar("sobrescrever")
		"excluir":
			_perguntar("excluir")
		"carregar":
			_carregar(slot)
		"cancelar", "nao":
			_voltar()
		"sim":
			if confirmando == "sobrescrever":
				_salvar(slot)
			else:
				_excluir(slot)


func _perguntar(o_que: String) -> void:
	Sons.tocar("menu_confirmar", 0.0, 0.0)
	confirmando = o_que
	estado = "confirmar"
	acoes = [["nao", "Não"], ["sim", "Sim, substituir" if o_que == "sobrescrever" else "Sim, excluir"]]
	indice_acao = 0
	_desenhar()


func _salvar(slot: String) -> void:
	if Salvamento.salvar(slot):
		Sons.tocar("salvar_jogo", 0.0, 0.0)
		aviso = "Jogo salvo no %s!" % Salvamento.nome_slot(slot)
		cor_aviso = EstiloUI.BONUS
		mudou = true
	else:
		Sons.tocar("menu_erro", 0.0, 0.0)
		aviso = "Não foi possível salvar aqui."
		cor_aviso = EstiloUI.PENALIDADE
	_fechar_janela()


func _excluir(slot: String) -> void:
	Salvamento.apagar(slot)
	Sons.tocar("excluir", 0.0, 0.0)
	aviso = "Save do %s excluído." % Salvamento.nome_slot(slot)
	cor_aviso = EstiloUI.PENALIDADE
	mudou = true
	_fechar_janela()


func _carregar(slot: String) -> void:
	fechando = true
	Sons.tocar("inicio_jogo", 0.0, 0.0)
	Sons.parar_musica(0.4)
	var cortina := ColorRect.new()
	cortina.color = Color(0, 0, 0, 0)
	cortina.size = Vector2(1280, 720)
	add_child(cortina)
	var t := create_tween()
	t.tween_property(cortina, "color:a", 1.0, 0.4)
	await t.finished
	var ok := Salvamento.carregar(slot)
	fechou.emit(ok)
	queue_free()


func _fechar_janela() -> void:
	estado = "lista"
	confirmando = ""
	_desenhar()


func _voltar() -> void:
	if estado == "confirmar":
		Sons.tocar("menu_voltar", 0.0, 0.0)
		# Volta para as ações do espaço
		_escolher_slot()
		return
	if estado == "acoes":
		Sons.tocar("menu_voltar", 0.0, 0.0)
		_fechar_janela()
		return
	fechar()


func fechar() -> void:
	if fechando:
		return
	fechando = true
	Sons.tocar("menu_voltar", 0.0, 0.0)
	fechou.emit(false)
	queue_free()
