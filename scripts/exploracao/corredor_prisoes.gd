extends CorredorMasmorra
## Fase 1.4, Tela 1 (GDD): corredor das prisões.
## Correntes e sinais de invasão mostram que outros monstros foram capturados.
##
## Cenário definitivo esperado: arte/cenarios/masmorra_1/corredor_prisoes.png
## (correntes e livros abaixo são provisórios, desenhados por decoracao.gd)

const PROXIMA_CENA := "res://cenas/cela_thyr.tscn"


func _ready() -> void:
	montar_corredor("corredor_prisoes", PROXIMA_CENA)
	if not Cenarios.tem_definitivo("corredor_prisoes"):
		for pos in [Vector2(560, 250), Vector2(640, 300), Vector2(1000, 330)]:
			add_child(Decoracao.criar(Decoracao.Tipo.CORRENTES, pos, Vector2(26, 70)))
	adicionar_item_chao("corredor_prisoes_eter", "eter", Vector2(820, 600), 30.0)
	adicionar_moeda("corredor_prisoes_moeda_0", Vector2(450, 600))
	adicionar_moeda("corredor_prisoes_moeda_1", Vector2(980, 480))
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
