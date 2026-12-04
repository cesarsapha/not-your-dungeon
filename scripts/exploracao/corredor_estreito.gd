extends CorredorMasmorra
## Fase 1.2, Tela 1: corredor estreito.
## Spike e Gordot encontram moedas espalhadas.
## Cenário definitivo do Abismo de Cristais.

const PROXIMA_CENA := "res://cenas/sala_tesouros.tscn"

# Área caminhável do cenário definitivo.
# Coordenadas da tela (1280 x 720).
const AREA_ESTREITO := [
	Vector2(350, 235),
	Vector2(430, 220),
	Vector2(530, 226),
	Vector2(630, 242),
	Vector2(720, 240),
	Vector2(810, 238),
	Vector2(900, 230),
	Vector2(1000, 232),
	Vector2(1040, 244),
	Vector2(1035, 272),
	Vector2(995, 294),
	Vector2(925, 307),
	Vector2(855, 304),
	Vector2(780, 294),
	Vector2(700, 298),
	Vector2(630, 305),
	Vector2(590, 285),
	Vector2(560, 315),
	Vector2(530, 333),
	Vector2(495, 365),
	Vector2(465, 397),
	Vector2(445, 445),
	Vector2(445, 485),
	Vector2(450, 540),
	Vector2(465, 584),
	Vector2(480, 623),
	Vector2(455, 645),
	Vector2(400, 661),
	Vector2(320, 664),
	Vector2(270, 645),
	Vector2(242, 615),
	Vector2(245, 587),
	Vector2(300, 571),
	Vector2(320, 548),
	Vector2(330, 505),
	Vector2(330, 470),
	Vector2(335, 425),
	Vector2(335, 380),
	Vector2(340, 335),
	Vector2(345, 285),
]

# Entrada pela parte inferior esquerda.
const ENTRADA_ESTREITO := Vector2(295, 625)

# Saída pela porta superior direita.
const SAIDA_ESTREITO := Rect2(1000, 230, 50, 50)

# Moedas distribuídas ao longo do caminho.
const MOEDAS := [
	Vector2(340, 630),
	Vector2(410, 610),
	Vector2(388, 555),
	Vector2(385, 485),
	Vector2(395, 405),
	Vector2(420, 340),
	Vector2(530, 270),
	Vector2(700, 268),
	Vector2(875, 272),
]


# Sobrescreve as coordenadas do corredor provisório.
func area_tela() -> PackedVector2Array:
	return PackedVector2Array(AREA_ESTREITO)


func entrada_tela() -> Vector2:
	return ENTRADA_ESTREITO


func saida_tela() -> Rect2:
	return SAIDA_ESTREITO


func _ready() -> void:
	# Temporário: visualização das colisões.
	mostrar_colisao = true

	montar_corredor("corredor_estreito", PROXIMA_CENA)

	for i in MOEDAS.size():
		adicionar_moeda(
			"corredor_estreito_moeda_%d" % i,
			MOEDAS[i]
		)

	hud.objetivo("atravessar o corredor (moedas: passe por cima)")

	if not Progresso.tem("corredor_estreito_visto"):
		Progresso.marcar("corredor_estreito_visto")

		hud.titulo_fase(
			"FASE 1.2 — RIQUEZAS E ARMAMENTOS",
			"Masmorra 1 — Abismo de Cristais"
		)

		bloquear()
		await get_tree().create_timer(2.6).timeout
		liberar()

		await falar([
			["Gordot", "Olha só, moedas pelo chão! Os mercenários deixaram cair na pressa."],
			["Spike", "Vamos recolher. Dinheiro pode comprar armas melhores contra eles."],
		])