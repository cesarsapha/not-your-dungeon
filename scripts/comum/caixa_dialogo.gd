class_name CaixaDialogo
extends CanvasLayer
## Caixa de diálogo com retrato, no mesmo estilo da sala do trono e da sala de resgate.
## Usada pelas salas das Fases 1.2 a 1.5 (as salas da Fase 1.1 mantêm a caixa própria).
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

static var _cache := {}

var caixa: Panel
var lbl_nome: Label
var lbl_fala: Label
var img_retrato: TextureRect
var falas: Array = []
var indice := -1
var aberta := false


func _ready() -> void:
	layer = 5
	caixa = Panel.new()
	caixa.position = Vector2(120, 520)
	caixa.size = Vector2(1040, 180)
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.07, 0.06, 0.09, 0.95)
	estilo.border_color = Color(0.5, 0.45, 0.55)
	estilo.set_border_width_all(3)
	caixa.add_theme_stylebox_override("panel", estilo)
	add_child(caixa)

	img_retrato = TextureRect.new()
	img_retrato.position = Vector2(14, 14)
	img_retrato.size = Vector2(150, 150)
	img_retrato.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img_retrato.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	img_retrato.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	caixa.add_child(img_retrato)
	lbl_nome = _label(Vector2(185, 14), Vector2(800, 30), 22)
	lbl_nome.add_theme_color_override("font_color", Color(0.93, 0.85, 0.65))
	lbl_fala = _label(Vector2(185, 50), Vector2(830, 100), 21)
	lbl_fala.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var continuar := _label(Vector2(860, 145), Vector2(170, 24), 15)
	continuar.text = "Z para continuar"
	continuar.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	caixa.hide()


func _label(pos: Vector2, tamanho: Vector2, fonte: int) -> Label:
	var l := Label.new()
	l.position = pos
	l.size = tamanho
	l.add_theme_font_size_override("font_size", fonte)
	caixa.add_child(l)
	return l


## Mostra as falas ([quem, texto], ...) e espera o jogador passar todas.
func falar(lista: Array) -> void:
	falas = lista
	indice = -1
	aberta = true
	caixa.show()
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
	lbl_nome.text = quem.to_upper()
	lbl_fala.text = falas[indice][1]
	img_retrato.texture = retrato(quem)
	if "--autoteste" in OS.get_cmdline_user_args():
		print("%s: %s" % [quem, falas[indice][1]])


## Avança (usado também pelo teste automático).
func avancar() -> void:
	if aberta:
		_proxima()


func _unhandled_input(evento: InputEvent) -> void:
	if aberta and evento.is_action_pressed("confirmar"):
		get_viewport().set_input_as_handled()
		_proxima()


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
