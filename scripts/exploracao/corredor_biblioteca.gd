extends CorredorMasmorra
## Fase 1.3, Tela 1 (GDD): corredor da biblioteca.
## Livros e pergaminhos rasgados pelo caminho mostram que a biblioteca está sendo saqueada.
##
## Cenário definitivo esperado: arte/cenarios/masmorra_1/corredor_biblioteca.png
## (os livros espalhados abaixo são provisórios, desenhados por decoracao.gd)

const PROXIMA_CENA := "res://cenas/biblioteca.tscn"


# Coordenadas definitivas na tela lógica (1280 x 720).
const AREA_DEFINITIVA := [
	Vector2(572, 238), Vector2(694, 238), Vector2(707, 278), Vector2(700, 315),
	Vector2(675, 361), Vector2(659, 412), Vector2(680, 451), Vector2(731, 470),
	Vector2(810, 490), Vector2(870, 500), Vector2(930, 493), Vector2(970, 490),
	Vector2(992, 525), Vector2(990, 562), Vector2(947, 595), Vector2(835, 610),
	Vector2(735, 607), Vector2(655, 598), Vector2(575, 592), Vector2(495, 607),
	Vector2(407, 607), Vector2(355, 576), Vector2(328, 525), Vector2(322, 472),
	Vector2(339, 416), Vector2(373, 377), Vector2(425, 354), Vector2(475, 325),
	Vector2(540, 320),
]


func area_tela() -> PackedVector2Array:
	return PackedVector2Array(AREA_DEFINITIVA)


func entrada_tela() -> Vector2:
	return Vector2(958, 547)


func saida_tela() -> Rect2:
	return Rect2(592, 240, 85, 45)


func chegada_tela() -> Vector2:
	return Vector2(640, 305)


func _ready() -> void:
	montar_corredor("corredor_biblioteca", PROXIMA_CENA)
	# Volta pelo arco leste, para a sala dos kobolds
	adicionar_volta(Rect2(972, 505, 25, 50), "res://cenas/sala_comerciantes.tscn", entrada_tela())
	if not Cenarios.tem_definitivo("corredor_biblioteca"):
		for dados in [[Vector2(470, 380), 1], [Vector2(560, 610), 2], [Vector2(820, 600), 3], [Vector2(930, 470), 4]]:
			mundo.add_child(Decoracao.criar(Decoracao.Tipo.LIVROS, dados[0], Vector2(90, 40), false, dados[1]))
	adicionar_moeda("corredor_biblioteca_moeda_0", Vector2(810, 560))
	adicionar_moeda("corredor_biblioteca_moeda_1", Vector2(470, 462))
	hud.objetivo("seguir até a biblioteca")
	if not Progresso.tem("corredor_biblioteca_visto"):
		Progresso.marcar("corredor_biblioteca_visto")
		hud.titulo_fase("FASE 1.3 — BIBLIOTECA SAQUEADA", "Masmorra 1 — Abismo de Cristais")
		bloquear()
		await get_tree().create_timer(2.6).timeout
		liberar()
		await falar([
			["Gordot", "Livros rasgados por todo lado... e cheiro de magia queimada."],
			["Spike", "A biblioteca do Abismo. Estão saqueando os pergaminhos!"],
		])
