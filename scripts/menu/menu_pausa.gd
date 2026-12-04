class_name MenuPausa
extends CanvasLayer
## Menu de pausa (tecla Esc, aberto pelo autoload Pausa em scripts/comum/pausa.gd).
## Pausa o jogo (SceneTree.paused) e oferece:
##   Continuar            fecha o menu (Esc ou X também fecham)
##   Equipe e itens       abre o menu da equipe (nas salas de exploração)
##   Salvar jogo          abre os espaços de save (scripts/menu/tela_saves.gd): escolher onde
##                        salvar, sobrescrever ou excluir; o jogo também salva sozinho ao
##                        entrar em cada sala (espaço Automático)
##   Carregar jogo        abre os espaços para carregar (ou excluir) um save
##   Voltar à tela inicial  pede confirmação; o progresso da partida é perdido (jogo novo)
##   Sair do jogo         pede confirmação e fecha o jogo
## Ao lado, um quadro com os controles. Funciona com teclado (setas/WASD, Z, X/Esc) e mouse.
## A música continua tocando (o autoload Sons roda mesmo com o jogo pausado).

const TELA_INICIAL := "res://cenas/tela_inicial.tscn"
const LOGO := "res://arte/ui/logo_transparente.png"

const CONTROLES := [
	["WASD / Setas", "Mover e navegar"],
	["Z / Enter", "Interagir e confirmar"],
	["X", "Voltar e cancelar"],
	["C / Tab", "Equipe e itens"],
	["Esc", "Pausa"],
	["F11", "Tela cheia"],
]

const POS_PAINEL := Vector2(250, 178)
const TAMANHO_PAINEL := Vector2(780, 524)

## Opções visíveis: [id, texto].
var opcoes: Array = []
var indice := 0
## "" = lista principal; "tela_inicial" ou "sair" = pedindo confirmação.
var confirmando := ""
var painel: Panel
var conteudo: Control
var fechando := false
## Aviso curto no pé do painel ("Jogo salvo!").
var aviso := ""
## Tela de espaços de save aberta por cima (o menu espera ela fechar).
var tela_saves: TelaSaves
## Tela de opções aberta por cima (tela cheia e volumes).
var tela_opcoes: TelaOpcoes


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	Sons.tocar("menu_abrir", 0.0, 0.0)
	EstiloUI.fundo_escuro(self, 0.68)
	_logo()
	painel = EstiloUI.painel(self, POS_PAINEL, TAMANHO_PAINEL)
	conteudo = Control.new()
	conteudo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	painel.add_child(conteudo)
	_montar_opcoes()
	# Entrada suave
	painel.modulate.a = 0.0
	painel.position.y += 16
	var t := create_tween().set_parallel(true)
	t.tween_property(painel, "modulate:a", 1.0, 0.15)
	t.tween_property(painel, "position:y", POS_PAINEL.y, 0.15)
	_desenhar()


func _logo() -> void:
	if not ResourceLoader.exists(LOGO):
		return
	var logo := TextureRect.new()
	logo.texture = load(LOGO)
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.position = Vector2(440, 22)
	logo.size = Vector2(400, 160)
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(logo)


func _sala() -> SalaBase:
	var cena := get_tree().current_scene
	return cena as SalaBase


func _montar_opcoes() -> void:
	if confirmando != "":
		opcoes = [["nao", "Não, continuar jogando"], ["sim", "Sim, voltar à tela inicial" if confirmando == "tela_inicial" else "Sim, sair do jogo"]]
		return
	opcoes = [["continuar", "Continuar"]]
	if Pausa.pode_abrir_equipe_na_pausa():
		opcoes.append(["equipe", "Equipe e itens"])
	if Salvamento.pode_salvar():
		opcoes.append(["salvar", "Salvar jogo"])
	if Salvamento.ativo and Salvamento.existe():
		opcoes.append(["carregar", "Carregar jogo"])
	opcoes.append(["opcoes", "Opções"])
	opcoes.append(["tela_inicial", "Voltar à tela inicial"])
	opcoes.append(["sair", "Sair do jogo"])


# ---------------------------------------------------------------- Desenho

func _desenhar() -> void:
	# Tira da tela agora e apaga depois: o botão sob o mouse pode estar no meio
	# do próprio sinal (mouse_entered), e apagá-lo na hora fechava o jogo.
	for filho in conteudo.get_children():
		conteudo.remove_child(filho)
		filho.queue_free()
	var titulo := "PAUSA" if confirmando == "" else ("VOLTAR À TELA INICIAL?" if confirmando == "tela_inicial" else "SAIR DO JOGO?")
	EstiloUI.rotulo(conteudo, titulo, Vector2(30, 20), Vector2(400, 40), 28, EstiloUI.OURO, 6)
	EstiloUI.divisoria(conteudo, Vector2(24, 68), TAMANHO_PAINEL.x - 48)

	var y := 92.0
	if confirmando != "":
		EstiloUI.paragrafo(conteudo, "O que foi feito depois do último salvamento será perdido. O jogo salva sozinho ao entrar em cada sala.",
			Vector2(30, y), 360, 16, EstiloUI.PERGAMINHO)
		y += 70
	for i in opcoes.size():
		var escolhida := i == indice
		var botao := EstiloUI.quadro(conteudo, Vector2(30, y), Vector2(360, 48), escolhida)
		botao.mouse_filter = Control.MOUSE_FILTER_STOP
		botao.mouse_entered.connect(_passar_mouse.bind(i))
		botao.gui_input.connect(_clique.bind(i))
		var perigo: bool = opcoes[i][0] in ["sim"] or (opcoes[i][0] == "sair")
		var cor := EstiloUI.OURO if escolhida else EstiloUI.TEXTO
		if perigo and escolhida:
			cor = Color(1.0, 0.62, 0.5)
		EstiloUI.rotulo(botao, opcoes[i][1], Vector2.ZERO, botao.size, 20, cor, 4, HORIZONTAL_ALIGNMENT_CENTER)
		if escolhida:
			botao.add_child(EstiloUI.losango(Vector2(22, 24), 9, EstiloUI.CRISTAL))
			botao.add_child(EstiloUI.losango(Vector2(338, 24), 9, EstiloUI.CRISTAL))
		y += 58

	_quadro_controles()
	_resumo_partida()


func _quadro_controles() -> void:
	var caixa := EstiloUI.quadro(conteudo, Vector2(420, 92), Vector2(330, 284))
	EstiloUI.rotulo(caixa, "CONTROLES", Vector2(16, 8), Vector2(200, 24), 15, EstiloUI.BRONZE, 3)
	var y := 42.0
	for c: Array in CONTROLES:
		EstiloUI.rotulo(caixa, c[0], Vector2(16, y), Vector2(130, 30), 15, EstiloUI.OURO, 3)
		EstiloUI.rotulo(caixa, c[1], Vector2(146, y), Vector2(176, 30), 15, EstiloUI.TEXTO, 3)
		y += 38


func _resumo_partida() -> void:
	if aviso != "":
		EstiloUI.rotulo(conteudo, aviso, Vector2(420, 392), Vector2(330, 26), 16,
			EstiloUI.BONUS, 3, HORIZONTAL_ALIGNMENT_CENTER)
	var texto := "Equipe: %s     •     Moedas: %d" % [", ".join(Progresso.equipe), Progresso.dinheiro]
	EstiloUI.rotulo(conteudo, texto, Vector2(0, TAMANHO_PAINEL.y - 58), Vector2(TAMANHO_PAINEL.x, 26), 15,
		EstiloUI.APAGADO, 3, HORIZONTAL_ALIGNMENT_CENTER)
	EstiloUI.rotulo(conteudo, "Abismo de Cristais", Vector2(0, TAMANHO_PAINEL.y - 34), Vector2(TAMANHO_PAINEL.x, 22), 13,
		Color(EstiloUI.CRISTAL, 0.8), 3, HORIZONTAL_ALIGNMENT_CENTER)


# ---------------------------------------------------------------- Controle

func _unhandled_input(evento: InputEvent) -> void:
	if fechando or _sobreposta() or not evento is InputEventKey or not evento.pressed or evento.echo:
		return
	get_viewport().set_input_as_handled()
	if evento.is_action_pressed("voltar") or evento.is_action_pressed("pausa"):
		if confirmando != "":
			_cancelar_confirmacao()
		else:
			fechar()
	elif evento.is_action_pressed("confirmar"):
		_escolher(indice)
	elif _tecla(evento, "ui_up", KEY_W):
		_mover(-1)
	elif _tecla(evento, "ui_down", KEY_S):
		_mover(1)


func _tecla(evento: InputEvent, acao: String, tecla: Key) -> bool:
	return evento.is_action_pressed(acao) or (evento is InputEventKey and evento.physical_keycode == tecla)


func _mover(passo: int) -> void:
	indice = posmod(indice + passo, opcoes.size())
	Sons.tocar("menu_mover", 0.0, 0.0)
	_desenhar()


func _sobreposta() -> bool:
	return is_instance_valid(tela_saves) or is_instance_valid(tela_opcoes)


func _passar_mouse(i: int) -> void:
	if _sobreposta():
		return
	if i != indice and not fechando:
		indice = i
		Sons.tocar("menu_mover", 0.0, 0.0)
		_desenhar.call_deferred()


func _clique(evento: InputEvent, i: int) -> void:
	if evento is InputEventMouseButton and evento.pressed and evento.button_index == MOUSE_BUTTON_LEFT:
		_escolher(i)


func _escolher(i: int) -> void:
	if fechando or _sobreposta():
		return
	indice = i
	match opcoes[i][0]:
		"continuar":
			fechar()
		"equipe":
			fechar()
			Pausa.abrir_equipe()
		"salvar", "carregar":
			_abrir_saves(opcoes[i][0])
		"opcoes":
			Sons.tocar("menu_confirmar", 0.0, 0.0)
			tela_opcoes = TelaOpcoes.new()
			get_tree().root.add_child(tela_opcoes)
			await tela_opcoes.fechou
			_desenhar.call_deferred()
		"tela_inicial", "sair":
			Sons.tocar("menu_confirmar", 0.0, 0.0)
			confirmando = opcoes[i][0]
			indice = 0      # começa no "Não", para não perder o progresso sem querer
			_montar_opcoes()
			_desenhar()
		"nao":
			_cancelar_confirmacao()
		"sim":
			Sons.tocar("menu_confirmar", 0.0, 0.0)
			if confirmando == "sair":
				get_tree().quit()
			else:
				_voltar_tela_inicial()


func _abrir_saves(modo_tela: String) -> void:
	Sons.tocar("menu_confirmar", 0.0, 0.0)
	tela_saves = TelaSaves.criar(modo_tela)
	get_tree().root.add_child(tela_saves)
	var carregou: bool = await tela_saves.fechou
	if carregou:
		# O save já trocou de cena e despausou o jogo
		fechando = true
		queue_free()
		return
	var salvo: bool = tela_saves.mudou and modo_tela == "salvar"
	aviso = "Jogo salvo!" if salvo and Salvamento.existe() else ""
	_montar_opcoes()
	indice = clampi(indice, 0, opcoes.size() - 1)
	_desenhar()


func _cancelar_confirmacao() -> void:
	Sons.tocar("menu_voltar", 0.0, 0.0)
	var anterior := confirmando
	confirmando = ""
	_montar_opcoes()
	indice = maxi(0, opcoes.map(func(o: Array) -> String: return o[0]).find(anterior))
	_desenhar()


func fechar() -> void:
	if fechando:
		return
	fechando = true
	Sons.tocar("menu_fechar", 0.0, 0.0)
	get_tree().paused = false
	queue_free()


## Jogo novo na próxima vez: limpa o progresso e as marcas da Fase 1.1 (como no fim da demo).
func _voltar_tela_inicial() -> void:
	fechando = true
	var cortina := ColorRect.new()
	cortina.color = Color(0, 0, 0, 0)
	cortina.size = Vector2(1280, 720)
	add_child(cortina)
	Sons.parar_musica(0.5)
	var t := create_tween()
	t.tween_property(cortina, "color:a", 1.0, 0.4)
	await t.finished
	for chave in get_tree().get_meta_list():
		get_tree().remove_meta(chave)
	Progresso.reiniciar()
	Engine.time_scale = 1.0
	get_tree().paused = false
	get_tree().change_scene_to_file(TELA_INICIAL)
	queue_free()
