extends CorredorMasmorra
## Fase 1.2, Tela 1 (GDD): corredor estreito.
## Spike e Gordot encontram moedas espalhadas: apresenta a coleta de dinheiro.
## As moedas são pegas só de passar por cima e ficam guardadas no Progresso.
##
## Cenário definitivo esperado: arte/cenarios/masmorra_1/corredor_estreito.png

const PROXIMA_CENA := "res://cenas/sala_tesouros.tscn"

# Moedas espalhadas (coordenadas da tela, dentro da área caminhável do corredor)
const MOEDAS := [
	Vector2(340, 630), Vector2(410, 610), Vector2(388, 555), Vector2(385, 485),
	Vector2(395, 405), Vector2(420, 340), Vector2(530, 270), Vector2(700, 268),
	Vector2(875, 272),
]


# Coordenadas definitivas na tela lógica (1280 x 720).
const AREA_DEFINITIVA := [
	Vector2(345, 235), Vector2(450, 224), Vector2(550, 230), Vector2(680, 247),
	Vector2(790, 235), Vector2(900, 225), Vector2(1035, 230), Vector2(1055, 255),
	Vector2(1030, 288), Vector2(930, 307), Vector2(820, 300), Vector2(700, 306),
	Vector2(620, 305), Vector2(590, 288), Vector2(548, 330), Vector2(500, 370),
	Vector2(465, 410), Vector2(445, 465), Vector2(445, 515), Vector2(465, 570),
	Vector2(478, 622), Vector2(448, 652), Vector2(355, 674), Vector2(280, 651),
	Vector2(245, 615), Vector2(255, 585), Vector2(310, 561), Vector2(330, 510),
	Vector2(333, 440), Vector2(330, 385), Vector2(340, 325),
]


func area_tela() -> PackedVector2Array:
	return PackedVector2Array(AREA_DEFINITIVA)


func entrada_tela() -> Vector2:
	return Vector2(295, 625)


func saida_tela() -> Rect2:
	return Rect2(1000, 231, 50, 50)


func chegada_tela() -> Vector2:
	return Vector2(960, 265)


func _ready() -> void:
	montar_corredor("corredor_estreito", PROXIMA_CENA)
	for i in MOEDAS.size():
		adicionar_moeda("corredor_estreito_moeda_%d" % i, MOEDAS[i])
	hud.objetivo("atravessar o corredor (moedas: passe por cima)")
	if not Progresso.tem("corredor_estreito_visto"):
		Progresso.marcar("corredor_estreito_visto")
		hud.titulo_fase("FASE 1.2 — RIQUEZAS E ARMAMENTOS", "Masmorra 1 — Abismo de Cristais")
		bloquear()
		await get_tree().create_timer(2.6).timeout
		liberar()
		await falar([
			["Gordot", "Olha só, moedas pelo chão! Os mercenários deixaram cair na pressa."],
			["Spike", "Vamos recolher. Dinheiro pode comprar armas melhores contra eles."],
		])
