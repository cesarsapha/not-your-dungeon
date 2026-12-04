extends CorredorMasmorra
## Fase 1.2, Tela 1 (GDD): corredor estreito.
## Spike e Gordot encontram moedas espalhadas: apresenta a coleta de dinheiro.
## As moedas são pegas só de passar por cima e ficam guardadas no Progresso.
##
## Cenário definitivo esperado: arte/cenarios/masmorra_1/corredor_estreito.png

const PROXIMA_CENA := "res://cenas/sala_tesouros.tscn"

# Moedas espalhadas (coordenadas da tela, dentro da área caminhável do corredor)
const MOEDAS := [
	Vector2(455, 330), Vector2(430, 470), Vector2(520, 565), Vector2(640, 600),
	Vector2(600, 420), Vector2(760, 560), Vector2(860, 480), Vector2(955, 420), Vector2(960, 560),
]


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
