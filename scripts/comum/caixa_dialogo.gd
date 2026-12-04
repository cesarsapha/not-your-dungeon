class_name CaixaDialogo
extends CanvasLayer
## Caixa de diálogo com retrato, no visual dos menus (scripts/menu/estilo_ui.gd): moldura de
## pedra e ouro, retrato emoldurado, placa com o nome (cor de cada personagem) e o texto
## aparecendo letra por letra (Z completa a fala; Z de novo passa para a próxima).
## Usada por todas as salas; as da Fase 1.1 controlam as falas sozinhas e usam exibir().
##
## Uso:  await dialogo.falar([["Gordot", "Que lugar é este?"], ["Spike", "A biblioteca."]])
## Z (ou Enter) avança as falas. A caixa consome a tecla, para a sala não interagir junto.

signal terminou

## Folhas de onde sai o retrato de cada personagem (linha "retrato" da folha de sprites).
const FOLHAS := {
	"Spike": "res://arte/personagens/monstros/spike_sprites",
	"Gordot": "res://arte/personagens/monstros/gordot_sprites",
	"Thyr": "res://arte/personagens/monstros/thyr_sprites",
	"Zork": "res://arte/personagens/monstros/zork_sprites",
	"Mago": "res://arte/inimigos/mercenario_sprites",
	"Mercenário": "res://arte/inimigos/mercenario_sprites",
}
## Retratos que são imagens avulsas.
const IMAGENS := {
	"Kobold": "res://arte/personagens/npcs/vendedor_retrato.png",
	"Líder": "res://arte/inimigos/mercenario_chefe.png",
}

## Cor do nome de cada personagem na placa da caixa.
const CORES_NOME := {
	"Spike": Color(0.55, 0.95, 0.55), "Gordot": Color(0.85, 0.6, 1.0), "Thyr": Color(1.0, 0.6, 0.35),
	"Zork": Color(0.45, 0.95, 1.0), "Kobold": Color(1.0, 0.85, 0.4),
	"Mago": Color(0.8, 0.6, 1.0), "Mercenário": Color(1.0, 0.5, 0.45), "Líder": Color(1.0, 0.42, 0.38),
}
## Tom da "voz" (sílabas curtas enquanto o texto é digitado) de cada personagem.
const TOM_VOZ := {
	"Spike": 1.2, "Gordot": 0.72, "Thyr": 0.58, "Zork": 0.62, "Kobold": 1.65,
	"Mago": 0.95, "Mercenário": 0.8, "Líder": 0.66,
}
## Uma sílaba a cada tantas letras.
const LETRAS_POR_SILABA := 3
## Letras por segundo no efeito de máquina de escrever.
const VELOCIDADE_TEXTO := 60.0
const POS_CAIXA := Vector2(110, 512)
const TAMANHO_CAIXA := Vector2(1060, 192)

static var _cache := {}

var caixa: Panel
var lbl_nome: Label
var lbl_fala: Label
var img_retrato: TextureRect
var placa_nome: Panel
var moldura_retrato: Panel
var indicador: Control
var falas: Array = []
var indice := -1
var aberta := false
## Efeito de digitação: quantas letras já aparecem.
var _letras := 0.0
var _digitando := false
var _instantaneo := false
var _tempo := 0.0
var _tom_voz := 1.0
var _ultima_silaba := 0


func _ready() -> void:
	layer = 5
	_instantaneo = "--autoteste" in OS.get_cmdline_user_args()
	caixa = EstiloUI.painel(self, POS_CAIXA, TAMANHO_CAIXA)
	caixa.visibility_changed.connect(_ao_mudar_visibilidade)

	# Retrato numa moldura própria, com um brilho suave atrás
	moldura_retrato = EstiloUI.quadro(caixa, Vector2(18, 18), Vector2(156, 156), true)
	EstiloUI.aura(moldura_retrato, Vector2(78, 84), 70, Color(EstiloUI.CRISTAL, 0.18))
	img_retrato = TextureRect.new()
	img_retrato.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img_retrato.position = Vector2(6, 6)
	img_retrato.size = Vector2(144, 144)
	img_retrato.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	img_retrato.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	moldura_retrato.add_child(img_retrato)

	# Placa com o nome, apoiada na borda de cima da caixa
	placa_nome = Panel.new()
	placa_nome.position = Vector2(196, -20)
	placa_nome.size = Vector2(200, 38)
	placa_nome.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var e := EstiloUI.caixa(Color(EstiloUI.PEDRA_CLARA, 1.0), EstiloUI.OURO, 2, 4)
	e.shadow_color = Color(0, 0, 0, 0.5)
	e.shadow_size = 6
	placa_nome.add_theme_stylebox_override("panel", e)
	caixa.add_child(placa_nome)
	placa_nome.add_child(EstiloUI.losango(Vector2(16, 19), 8, EstiloUI.CRISTAL))
	lbl_nome = EstiloUI.rotulo(placa_nome, "", Vector2(30, 0), Vector2(200, 38), 20, EstiloUI.OURO, 4)

	lbl_fala = EstiloUI.rotulo(caixa, "", Vector2(198, 34), Vector2(828, 118), 21, EstiloUI.TEXTO, 4,
		HORIZONTAL_ALIGNMENT_LEFT, true)
	lbl_fala.add_theme_constant_override("line_spacing", 4)
	EstiloUI.divisoria(caixa, Vector2(198, 156), 620)

	# Indicador de continuar: chip da tecla e um losango que pulsa
	indicador = Control.new()
	indicador.mouse_filter = Control.MOUSE_FILTER_IGNORE
	indicador.position = Vector2(870, 150)
	caixa.add_child(indicador)
	EstiloUI.dica_tecla(indicador, 0, 0, "Z", "continuar")
	var seta := EstiloUI.losango(Vector2(150, 13), 9, EstiloUI.OURO)
	seta.name = "Seta"
	indicador.add_child(seta)
	caixa.hide()


## Mostra a fala de alguém (usado também pelas salas da Fase 1.1, que controlam a ordem
## das falas sozinhas). textura: retrato; null = busca pelo nome.
func exibir(quem: String, texto: String, textura: Texture2D = null) -> void:
	var chave := quem.get_slice(" ", 0)
	_tom_voz = TOM_VOZ.get(chave, 1.0)
	_ultima_silaba = 0
	lbl_nome.text = quem.to_upper()
	lbl_nome.add_theme_color_override("font_color", CORES_NOME.get(chave, EstiloUI.OURO))
	var largura := lbl_nome.get_theme_font("font").get_string_size(lbl_nome.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
	placa_nome.size.x = largura + 50
	lbl_nome.size.x = largura + 20
	img_retrato.texture = textura if textura != null else retrato(quem)
	moldura_retrato.visible = img_retrato.texture != null
	var x_texto := 198.0 if moldura_retrato.visible else 34.0
	lbl_fala.position.x = x_texto
	lbl_fala.size.x = TAMANHO_CAIXA.x - x_texto - 34
	placa_nome.position.x = x_texto - 2
	lbl_fala.text = texto
	_letras = 0.0
	_digitando = not _instantaneo
	lbl_fala.visible_characters = -1 if _instantaneo else 0
	indicador.visible = _instantaneo
	if not caixa.visible:
		caixa.show()


## Ainda está escrevendo a fala atual?
func digitando() -> bool:
	return _digitando


## Mostra a fala inteira de uma vez (primeiro Z durante a digitação).
func completar() -> void:
	_digitando = false
	lbl_fala.visible_characters = -1
	indicador.visible = true


func _process(delta: float) -> void:
	if not caixa.visible:
		return
	_tempo += delta
	if _digitando:
		_letras += delta * VELOCIDADE_TEXTO
		lbl_fala.visible_characters = int(_letras)
		_falar_silaba()
		if _letras >= lbl_fala.get_total_character_count():
			completar()
	elif indicador.visible:
		var seta := indicador.get_node("Seta") as Control
		seta.position.y = 13 - 4.5 + sin(_tempo * 6.0) * 3.0


## "Voz" de quem fala: uma sílaba curtinha a cada poucas letras (pula espaços e pontuação).
func _falar_silaba() -> void:
	var n := int(_letras)
	if n - _ultima_silaba < LETRAS_POR_SILABA or n <= 0 or n > lbl_fala.text.length():
		return
	_ultima_silaba = n
	var letra := lbl_fala.text[n - 1]
	if letra in " .,!?…:;-—\"'()":
		return
	Sons.tocar("voz", -7.0, 0.06, _tom_voz)


## Entrada suave sempre que a caixa aparece.
func _ao_mudar_visibilidade() -> void:
	if not caixa.visible or _instantaneo:
		return
	caixa.modulate.a = 0.0
	caixa.position.y = POS_CAIXA.y + 18
	var t := create_tween().set_parallel(true)
	t.tween_property(caixa, "modulate:a", 1.0, 0.18)
	t.tween_property(caixa, "position:y", POS_CAIXA.y, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## Mostra as falas ([quem, texto], ...) e espera o jogador passar todas.
func falar(lista: Array) -> void:
	falas = lista
	indice = -1
	aberta = true
	_proxima()
	await terminou


func _proxima() -> void:
	indice += 1
	Sons.tocar("dialogo_avancar", 0.0, 0.03)
	if indice >= falas.size():
		caixa.hide()
		aberta = false
		terminou.emit()
		return
	var quem: String = falas[indice][0]
	exibir(quem, falas[indice][1])
	if _instantaneo:
		print("%s: %s" % [quem, falas[indice][1]])


## Avança (usado também pelo teste automático): o primeiro toque completa a fala.
func avancar() -> void:
	if not aberta:
		return
	if _digitando:
		completar()
	else:
		_proxima()


func _unhandled_input(evento: InputEvent) -> void:
	if aberta and evento.is_action_pressed("confirmar"):
		get_viewport().set_input_as_handled()
		avancar()


## Retrato do personagem pelo nome ("Mago 2" usa o retrato de "Mago"). null se não houver.
static func retrato(quem: String) -> Texture2D:
	var chave := quem.get_slice(" ", 0)
	if _cache.has(chave):
		return _cache[chave]
	var tex: Texture2D = null
	if IMAGENS.has(chave) and ResourceLoader.exists(IMAGENS[chave]):
		tex = load(IMAGENS[chave])
	elif FOLHAS.has(chave):
		var anim := FolhaSprites.criar(FOLHAS[chave], 100.0)
		if anim and anim.sprite_frames.has_animation("retrato"):
			tex = FolhaSprites.textura(anim, "retrato")
		if anim:
			anim.free()
	_cache[chave] = tex
	return tex
