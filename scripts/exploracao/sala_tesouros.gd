extends SalaBase
## Fase 1.2, Tela 2 (GDD): sala de tesouros.
## Baús (moedas, poção, espada, amuleto), moedas pelo chão e uma couraça caída.
## Apresenta os equipamentos, que são vestidos no menu da equipe (tecla C).
##
## Cenário definitivo esperado: arte/cenarios/masmorra_1/sala_tesouros.png
## Provisório: sala_final.png tingida de dourado (imagem 1024 x 765). As coordenadas abaixo
## são dessa imagem; ajuste AREA e as posições quando o cenário definitivo chegar.

const PROXIMA_CENA := "res://cenas/sala_comerciantes.tscn"

const AREA := [
	Vector2(90, 330), Vector2(940, 330), Vector2(975, 520), Vector2(930, 640),
	Vector2(820, 720), Vector2(610, 745), Vector2(420, 745), Vector2(200, 720),
	Vector2(80, 620), Vector2(60, 470),
]
const ENTRADA := Vector2(512, 705)
const MOEDAS := [Vector2(180, 560), Vector2(300, 500), Vector2(650, 520), Vector2(720, 650), Vector2(860, 560), Vector2(470, 640)]


func _ready() -> void:
	montar("sala_tesouros", PackedVector2Array(AREA), ENTRADA)
	for s: Seguidor in seguidores.values():
		s.reposicionar(jogador.position + Vector2(0, 30))

	adicionar_bau("tesouro_bau_1", p(230, 420), {"moedas": 25, "itens": ["pocao"]})
	adicionar_bau("tesouro_bau_2", p(512, 370), {"moedas": 10, "itens": ["espada_enferrujada"]})
	adicionar_bau("tesouro_bau_3", p(800, 430), {"itens": ["amuleto_cristal"]})
	adicionar_item_chao("tesouro_couraca", "couraca_couro", p(350, 610), 34.0)
	for i in MOEDAS.size():
		adicionar_moeda("tesouro_moeda_%d" % i, p(MOEDAS[i].x, MOEDAS[i].y))

	# Saída lateral direita, para a sala dos kobolds
	var saida := p(965, 450)
	adicionar_saida(Rect2(saida - Vector2(30, 45), Vector2(60, 90)), PROXIMA_CENA)
	hud.objetivo("abrir os baús e seguir pela passagem à direita")

	if not Progresso.tem("tesouros_visto"):
		Progresso.marcar("tesouros_visto")
		await falar([
			["Gordot", "Um tesouro inteiro! Os invasores ainda não levaram tudo."],
			["Spike", "O tesouro do Imperador... Vamos usar o que der contra os mercenários."],
			["Gordot", "Equipamento novo cai bem. Quem achar uma arma, que a vista!"],
		])
