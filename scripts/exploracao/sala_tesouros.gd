extends SalaBase
## Fase 1.2, Tela 2 (GDD): sala de tesouros.
## Baús (moedas, poção, espada, amuleto), moedas pelo chão e uma couraça caída.
## Apresenta os equipamentos, que são vestidos no menu da equipe (tecla C).
##
## Cenário definitivo esperado: arte/cenarios/masmorra_1/sala_tesouros.png
## Coordenadas do cenário definitivo na tela lógica (1280 x 720).

const PROXIMA_CENA := "res://cenas/sala_comerciantes.tscn"

const AREA := [
	Vector2(300, 305), Vector2(346, 288), Vector2(420, 278), Vector2(455, 285),
	Vector2(505, 286), Vector2(570, 280), Vector2(700, 283), Vector2(785, 280),
	Vector2(840, 290), Vector2(920, 280), Vector2(963, 300), Vector2(970, 384),
	Vector2(985, 455), Vector2(981, 515), Vector2(950, 550), Vector2(902, 563),
	Vector2(850, 592), Vector2(725, 606), Vector2(704, 650), Vector2(590, 650),
	Vector2(567, 606), Vector2(440, 600), Vector2(401, 555), Vector2(350, 545),
	Vector2(322, 495), Vector2(329, 440), Vector2(315, 399), Vector2(297, 370),
]
const ENTRADA := Vector2(640, 575)
const MOEDAS := [
	Vector2(380, 385), Vector2(414, 455), Vector2(580, 455), Vector2(700, 480),
	Vector2(888, 455), Vector2(875, 530),
]


func _ready() -> void:
	montar("sala_tesouros", PackedVector2Array(AREA), ENTRADA, true)
	# Bases das duas colunas centrais; o resto da sala permanece livre.
	jogador.obstaculos = [Rect2(440, 450, 64, 66), Rect2(790, 450, 64, 66)]
	# Objetos do cenário apoiados no chão: barris à esquerda, suporte de armas ao lado da
	# coluna direita, sacos e caixote à direita.
	jogador.obstaculos.append_array([
		Rect2(296, 408, 66, 72), Rect2(762, 462, 124, 40), Rect2(944, 398, 46, 48),
		Rect2(858, 556, 74, 46),
	])
	# As colunas ficam na frente de quem passa por trás delas (pés acima da base)
	# A base das colunas fica em y ~ 508 (antes era 470: quem passava logo atrás aparecia na frente)
	adicionar_oclusor(Rect2(436, 300, 74, 210), 510)
	adicionar_oclusor(Rect2(786, 300, 74, 210), 510)
	for s: Seguidor in seguidores.values():
		s.reposicionar(jogador.position + Vector2(-36, 18))

	# Baús menores, apoiados no chão e afastados da passagem lateral.
	var bau1 := adicionar_bau("tesouro_bau_1", Vector2(402, 345), {"moedas": 25, "itens": ["pocao"]})
	var bau2 := adicionar_bau("tesouro_bau_2", Vector2(620, 325), {"moedas": 10, "itens": ["espada_enferrujada"]})
	var bau3 := adicionar_bau("tesouro_bau_3", Vector2(920, 365), {"itens": ["amuleto_cristal"]})
	for bau: Bau in [bau1, bau2, bau3]:
		# Escala em torno da base: preserva o apoio ao chão ao abrir.
		bau.scale = Vector2(0.8, 0.8)
		bau.modulate = Color(0.92, 0.91, 0.90)
		# Colisao somente na base do bau, com pequena margem para os pes.
		# Continua bloqueando depois de aberto; o ponto de interacao fica livre.
		jogador.obstaculos.append(Rect2(bau.position + Vector2(-30, -23), Vector2(60, 30)))
	adicionar_item_chao("tesouro_couraca", "couraca_couro", Vector2(555, 535), 34.0)
	for i in MOEDAS.size():
		adicionar_moeda("tesouro_moeda_%d" % i, MOEDAS[i])

	# Saída pela porta lateral esquerda, para a sala dos kobolds.
	adicionar_saida(Rect2(298, 305, 45, 52), PROXIMA_CENA, Callable(), "", true, Vector2(355, 345))
	# Volta pela escada de baixo, para o corredor estreito
	adicionar_volta(Rect2(592, 630, 110, 22), "res://cenas/corredor_estreito.tscn", ENTRADA)
	hud.objetivo("abrir os baús e seguir pela passagem à esquerda")

	if not Progresso.tem("tesouros_visto"):
		Progresso.marcar("tesouros_visto")
		await falar([
			["Gordot", "Um tesouro inteiro! Os invasores ainda não levaram tudo."],
			["Spike", "O tesouro do Imperador... Vamos usar o que der contra os mercenários."],
			["Gordot", "Equipamento novo cai bem. Quem achar uma arma, que a vista!"],
		])
