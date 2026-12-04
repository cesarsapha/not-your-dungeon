extends CorredorMasmorra
## Fase 1.4, Tela 1 (GDD): corredor das prisões.
## Correntes e sinais de invasão mostram que outros monstros foram capturados.
##
## Cenário definitivo esperado: arte/cenarios/masmorra_1/corredor_prisoes.png
## (correntes e livros abaixo são provisórios, desenhados por decoracao.gd)

const PROXIMA_CENA := "res://cenas/cela_thyr.tscn"


# Coordenadas definitivas na tela lógica (1280 x 720).
const AREA_DEFINITIVA := [
	Vector2(240, 351), Vector2(285, 346), Vector2(320, 367), Vector2(380, 354),
	Vector2(445, 353), Vector2(510, 353), Vector2(575, 342), Vector2(660, 340),
	Vector2(740, 342), Vector2(815, 352), Vector2(884, 346), Vector2(960, 340),
	# Arco da parede direita: é a passagem para a cela de Thyr
	Vector2(1030, 336), Vector2(1068, 344), Vector2(1068, 414), Vector2(1036, 428),
	Vector2(1012, 480),
	Vector2(984, 519), Vector2(918, 539), Vector2(851, 551), Vector2(790, 546),
	Vector2(724, 561), Vector2(650, 562), Vector2(560, 566), Vector2(490, 570),
	Vector2(420, 560), Vector2(350, 549), Vector2(302, 510), Vector2(260, 470),
	Vector2(253, 420),
]


func area_tela() -> PackedVector2Array:
	return PackedVector2Array(AREA_DEFINITIVA)


func entrada_tela() -> Vector2:
	return Vector2(285, 387)


func saida_tela() -> Rect2:
	return Rect2(1040, 344, 30, 70)


func chegada_tela() -> Vector2:
	return Vector2(1010, 390)


func _ready() -> void:
	montar_corredor("corredor_prisoes", PROXIMA_CENA)
	# Volta pelo arco oeste, para a biblioteca
	adicionar_volta(Rect2(240, 350, 28, 60), "res://cenas/biblioteca.tscn", entrada_tela())
	if not Cenarios.tem_definitivo("corredor_prisoes"):
		for pos in [Vector2(560, 250), Vector2(640, 300), Vector2(1000, 330)]:
			add_child(Decoracao.criar(Decoracao.Tipo.CORRENTES, pos, Vector2(26, 70)))
	adicionar_item_chao("corredor_prisoes_eter", "eter", Vector2(765, 480), 30.0)
	adicionar_moeda("corredor_prisoes_moeda_0", Vector2(450, 515))
	adicionar_moeda("corredor_prisoes_moeda_1", Vector2(905, 419))
	hud.objetivo("investigar as prisões")
	if not Progresso.tem("corredor_prisoes_visto"):
		Progresso.marcar("corredor_prisoes_visto")
		hud.titulo_fase("FASE 1.4 — PRISÕES DO ABISMO", "Masmorra 1 — Abismo de Cristais")
		bloquear()
		await get_tree().create_timer(2.6).timeout
		liberar()
		await falar([
			["Gordot", "Correntes... é para cá que eles trazem os monstros capturados."],
			["Spike", "Kepis não teve essa chance. Mas talvez alguém ainda esteja vivo."],
			["Gordot", "Escute! Tem alguma coisa crepitando lá na frente."],
		])
