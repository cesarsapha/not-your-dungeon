class_name EstiloUI
extends RefCounted
## Identidade visual dos menus (inventário, loja e pausa), na linha da tela inicial e das
## caixas de diálogo: pedra escura da masmorra, moldura de ouro envelhecido, destaques em
## dourado e o brilho ciano dos cristais do Abismo.
## Só cria nós de interface; cada menu cuida da própria lógica.

const OURO := Color(1.0, 0.84, 0.45)
const BRONZE := Color(0.62, 0.48, 0.3)
const PERGAMINHO := Color(0.86, 0.8, 0.68)
const TEXTO := Color(0.9, 0.88, 0.84)
const APAGADO := Color(0.58, 0.55, 0.52)
const CRISTAL := Color(0.45, 0.95, 1.0)
const BONUS := Color(0.5, 1.0, 0.55)
const PENALIDADE := Color(1.0, 0.45, 0.4)
const PEDRA := Color(0.07, 0.065, 0.09)
const PEDRA_CLARA := Color(0.13, 0.12, 0.16)
const VIDA := Color(0.85, 0.27, 0.3)
const MANA := Color(0.35, 0.65, 1.0)
## Barra de SP (mesma cor do combate).
const ESPECIAL := Color(0.95, 0.75, 0.3)

## Cor de cada tipo de item (etiquetas e bordas dos espaços).
const CORES_TIPO := {
	"consumivel": Color(0.55, 0.95, 0.6),
	"arma": Color(1.0, 0.62, 0.4),
	"armadura": Color(0.65, 0.75, 0.95),
	"acessorio": Color(0.45, 0.95, 1.0),
	"pergaminho": Color(0.85, 0.65, 1.0),
}
const NOMES_TIPO := {
	"consumivel": "Consumível", "arma": "Arma", "armadura": "Armadura",
	"acessorio": "Acessório", "pergaminho": "Pergaminho",
}


static func caixa(fundo: Color, borda: Color, espessura := 2, raio := 3) -> StyleBoxFlat:
	var e := StyleBoxFlat.new()
	e.bg_color = fundo
	e.border_color = borda
	e.set_border_width_all(espessura)
	e.set_corner_radius_all(raio)
	e.anti_aliasing = false
	return e


## Painel principal: pedra escura com moldura dupla de bronze e sombra.
static func painel(pai: Node, pos: Vector2, tamanho: Vector2) -> Panel:
	var p := Panel.new()
	p.position = pos
	p.size = tamanho
	var e := caixa(Color(PEDRA, 0.97), BRONZE, 3, 4)
	e.shadow_color = Color(0, 0, 0, 0.65)
	e.shadow_size = 18
	p.add_theme_stylebox_override("panel", e)
	pai.add_child(p)
	# Filete dourado interno
	var filete := Panel.new()
	filete.position = Vector2(7, 7)
	filete.size = tamanho - Vector2(14, 14)
	filete.mouse_filter = Control.MOUSE_FILTER_IGNORE
	filete.add_theme_stylebox_override("panel", caixa(Color(0, 0, 0, 0), Color(OURO, 0.28), 1, 2))
	p.add_child(filete)
	cantos(p, tamanho)
	return p


## Losangos de cristal nos quatro cantos da moldura.
static func cantos(pai: Control, tamanho: Vector2, cor := CRISTAL) -> void:
	for canto in [Vector2(0, 0), Vector2(tamanho.x, 0), Vector2(0, tamanho.y), tamanho]:
		pai.add_child(losango(canto, 9.0, cor))


## Losango (quadrado girado), usado em cantos, marcadores e magias.
static func losango(centro: Vector2, lado: float, cor: Color) -> ColorRect:
	var r := ColorRect.new()
	r.size = Vector2(lado, lado)
	r.pivot_offset = r.size / 2.0
	r.position = centro - r.size / 2.0
	r.rotation_degrees = 45
	r.color = cor
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## Quadro interno (fichas, espaços, cartões). Selecionado = borda dourada com brilho.
static func quadro(pai: Node, pos: Vector2, tamanho: Vector2, selecionado := false, borda := Color(0, 0, 0, 0)) -> Panel:
	var p := Panel.new()
	p.position = pos
	p.size = tamanho
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cor_borda := borda if borda.a > 0 else Color(BRONZE, 0.55)
	var e := caixa(Color(PEDRA_CLARA, 0.92) if selecionado else Color(0.1, 0.09, 0.12, 0.85),
		OURO if selecionado else cor_borda, 2, 3)
	if selecionado:
		e.shadow_color = Color(OURO, 0.28)
		e.shadow_size = 7
	p.add_theme_stylebox_override("panel", e)
	pai.add_child(p)
	return p


static func rotulo(pai: Node, texto: String, pos: Vector2, tamanho: Vector2, fonte := 18,
		cor := TEXTO, contorno := 4, alinhamento := HORIZONTAL_ALIGNMENT_LEFT, quebra_linha := false) -> Label:
	var l := Label.new()
	# A quebra de linha precisa vir antes do tamanho (senão a largura do texto vira o mínimo)
	if quebra_linha:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.text = texto
	l.position = pos
	l.size = tamanho
	l.horizontal_alignment = alinhamento
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP if quebra_linha else VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", fonte)
	l.add_theme_color_override("font_color", cor)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", contorno)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(l)
	return l


## Texto longo com quebra de linha (descrições).
static func paragrafo(pai: Node, texto: String, pos: Vector2, largura: float, fonte := 17, cor := PERGAMINHO) -> Label:
	return rotulo(pai, texto, pos, Vector2(largura, 0), fonte, cor, 3, HORIZONTAL_ALIGNMENT_LEFT, true)


## Ícone em pixel art ampliado sem borrar.
static func icone(pai: Node, textura: Texture2D, pos: Vector2, tamanho: float) -> TextureRect:
	var t := TextureRect.new()
	# expand_mode antes do tamanho: senão o tamanho da textura vira o mínimo do nó
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture = textura
	t.position = pos
	t.size = Vector2(tamanho, tamanho)
	# Pixel art ampliada fica nítida; imagens grandes reduzidas (retratos) ficam suaves
	var reduzindo := textura != null and textura.get_width() > tamanho * 1.5
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if reduzindo else CanvasItem.TEXTURE_FILTER_NEAREST
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(t)
	return t


## Espaço de item: quadro com o ícone centralizado (ou vazio, com um losango apagado).
static func espaco_item(pai: Node, pos: Vector2, lado: float, textura: Texture2D, selecionado := false, borda := Color(0, 0, 0, 0)) -> Panel:
	var q := quadro(pai, pos, Vector2(lado, lado), selecionado, borda)
	if textura:
		icone(q, textura, Vector2(4, 4), lado - 8)
	else:
		q.add_child(losango(Vector2(lado, lado) / 2.0, lado * 0.18, Color(APAGADO, 0.35)))
	return q


## Barra fina de HP/MP com moldura.
static func barra(pai: Node, pos: Vector2, largura: float, valor: float, maximo: float, cor: Color, altura := 8.0) -> void:
	var fundo := ColorRect.new()
	fundo.position = pos - Vector2(1, 1)
	fundo.size = Vector2(largura + 2, altura + 2)
	fundo.color = Color(0, 0, 0, 0.85)
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(fundo)
	var cheio := ColorRect.new()
	cheio.position = pos
	cheio.size = Vector2(largura * clampf(valor / maxf(maximo, 1.0), 0.0, 1.0), altura)
	cheio.color = cor
	cheio.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(cheio)
	var brilho := ColorRect.new()
	brilho.position = pos
	brilho.size = Vector2(cheio.size.x, 2)
	brilho.color = Color(1, 1, 1, 0.25)
	brilho.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(brilho)


## Etiqueta colorida pequena (tipo do item, "EQUIPADA"...). Devolve a largura usada.
static func etiqueta(pai: Node, texto: String, pos: Vector2, cor: Color, fonte := 13) -> float:
	var largura := texto.length() * fonte * 0.62 + 16
	var p := Panel.new()
	p.position = pos
	p.size = Vector2(largura, fonte + 10)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", caixa(Color(cor, 0.16), Color(cor, 0.8), 1, 3))
	pai.add_child(p)
	rotulo(p, texto, Vector2.ZERO, p.size, fonte, cor, 2, HORIZONTAL_ALIGNMENT_CENTER)
	return largura


## Dica de controle: tecla em "chip" seguida do texto. Devolve o x onde a próxima começa.
static func dica_tecla(pai: Node, x: float, y: float, tecla: String, texto: String) -> float:
	var largura := maxf(30.0, tecla.length() * 11.0 + 14.0)
	var chip := Panel.new()
	chip.position = Vector2(x, y)
	chip.size = Vector2(largura, 26)
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var e := caixa(Color(0.2, 0.18, 0.22), Color(PERGAMINHO, 0.7), 1, 3)
	e.border_width_bottom = 3
	chip.add_theme_stylebox_override("panel", e)
	pai.add_child(chip)
	rotulo(chip, tecla, Vector2(0, -1), chip.size, 14, PERGAMINHO, 2, HORIZONTAL_ALIGNMENT_CENTER)
	var l := rotulo(pai, texto, Vector2(x + largura + 7, y), Vector2(texto.length() * 9.5 + 10, 26), 15, APAGADO, 3)
	return l.position.x + l.size.x + 14


## Linha horizontal decorativa (filete de ouro que some nas pontas).
static func divisoria(pai: Node, pos: Vector2, largura: float) -> void:
	var grad := Gradient.new()
	grad.set_color(0, Color(OURO, 0.0))
	grad.add_point(0.5, Color(OURO, 0.55))
	grad.set_color(grad.get_point_count() - 1, Color(OURO, 0.0))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.width = int(largura)
	tex.height = 2
	var r := TextureRect.new()
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.texture = tex
	r.position = pos
	r.size = Vector2(largura, 2)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(r)


## Brilho redondo (pedestal do personagem, aura das magias).
static func aura(pai: Node, centro: Vector2, raio: float, cor: Color) -> TextureRect:
	var grad := Gradient.new()
	grad.set_color(0, cor)
	grad.set_color(1, Color(cor, 0.0))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 128
	tex.height = 128
	var r := TextureRect.new()
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.texture = tex
	r.position = centro - Vector2(raio, raio)
	r.size = Vector2(raio, raio) * 2.0
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(r)
	return r


## Fundo escurecido com vinheta, atrás dos menus.
static func fundo_escuro(pai: Node, opacidade := 0.6) -> void:
	var f := ColorRect.new()
	f.color = Color(0.01, 0.01, 0.03, opacidade)
	f.size = Vector2(1280, 720)
	f.mouse_filter = Control.MOUSE_FILTER_STOP
	pai.add_child(f)


## Faixa de título que atravessa a tela (entrada de fase, chefes, conclusão): fundo escuro
## que some nas pontas, filetes de ouro em cima e embaixo, título dourado entre losangos e
## subtítulo opcional. Devolve o nó raiz (para animar a entrada e a saída).
static func faixa_titulo(pai: Node, titulo: String, subtitulo := "", y := 250.0, fonte := 40) -> Control:
	var raiz := Control.new()
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.position = Vector2(0, y)
	pai.add_child(raiz)
	var altura := fonte + 44.0 + (34.0 if subtitulo != "" else 0.0)
	var grad := Gradient.new()
	grad.set_color(0, Color(PEDRA, 0.0))
	grad.add_point(0.25, Color(PEDRA, 0.88))
	grad.add_point(0.75, Color(PEDRA, 0.88))
	grad.set_color(grad.get_point_count() - 1, Color(PEDRA, 0.0))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.width = 256
	tex.height = 4
	var fundo := TextureRect.new()
	fundo.texture = tex
	fundo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fundo.stretch_mode = TextureRect.STRETCH_SCALE
	fundo.size = Vector2(1280, altura)
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(fundo)
	divisoria(raiz, Vector2(240, 2), 800)
	divisoria(raiz, Vector2(240, altura - 4), 800)
	var l := rotulo(raiz, titulo, Vector2(0, 14), Vector2(1280, fonte + 14), fonte, OURO, 7, HORIZONTAL_ALIGNMENT_CENTER)
	var largura := l.get_theme_font("font").get_string_size(titulo, HORIZONTAL_ALIGNMENT_LEFT, -1, fonte).x
	for lado in [-1.0, 1.0]:
		raiz.add_child(losango(Vector2(640 + lado * (largura / 2.0 + 30.0), 14 + (fonte + 14) / 2.0), 12, CRISTAL))
		raiz.add_child(losango(Vector2(640 + lado * (largura / 2.0 + 52.0), 14 + (fonte + 14) / 2.0), 7, Color(CRISTAL, 0.6)))
	if subtitulo != "":
		rotulo(raiz, subtitulo, Vector2(0, fonte + 30), Vector2(1280, 30), 20, PERGAMINHO, 5, HORIZONTAL_ALIGNMENT_CENTER)
	return raiz


## Faixa de título que entra, fica alguns segundos e some sozinha.
static func faixa_passageira(pai: Node, titulo: String, subtitulo := "", y := 250.0, duracao := 2.0) -> Control:
	var faixa := faixa_titulo(pai, titulo, subtitulo, y)
	faixa.modulate.a = 0.0
	faixa.scale = Vector2(1.0, 0.6)
	faixa.pivot_offset = Vector2(640, 50)
	var t := faixa.create_tween()
	t.set_parallel(true)
	t.tween_property(faixa, "modulate:a", 1.0, 0.45)
	t.tween_property(faixa, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.set_parallel(false)
	t.tween_interval(duracao)
	t.tween_property(faixa, "modulate:a", 0.0, 0.6)
	t.tween_callback(faixa.queue_free)
	return faixa
