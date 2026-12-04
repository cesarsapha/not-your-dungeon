extends CorredorMasmorra
## Fase 1.3, Tela 1 (GDD): corredor da biblioteca.
## Livros e pergaminhos rasgados pelo caminho mostram que a biblioteca está sendo saqueada.
##
## Cenário definitivo esperado: arte/cenarios/masmorra_1/corredor_biblioteca.png
## (os livros espalhados abaixo são provisórios, desenhados por decoracao.gd)

const PROXIMA_CENA := "res://cenas/biblioteca.tscn"


func _ready() -> void:
	montar_corredor("corredor_biblioteca", PROXIMA_CENA)
	if not Cenarios.tem_definitivo("corredor_biblioteca"):
		for dados in [[Vector2(470, 380), 1], [Vector2(560, 610), 2], [Vector2(820, 600), 3], [Vector2(930, 470), 4]]:
			mundo.add_child(Decoracao.criar(Decoracao.Tipo.LIVROS, dados[0], Vector2(90, 40), false, dados[1]))
	adicionar_moeda("corredor_biblioteca_moeda_0", Vector2(700, 500))
	adicionar_moeda("corredor_biblioteca_moeda_1", Vector2(420, 560))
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
