extends SalaBase
## Fase 1.2, Tela 3 (GDD): sala dos comerciantes kobolds.
## O vendedor (três kobolds em um casaco) e o animal de carga. Falar com o vendedor abre a
## loja: comprar com as moedas da exploração e vender equipamentos que sobrarem.
##
## Sprites usados: arte/personagens/npcs/vendedor*.png e animal_de_carga.png (da equipe).
## Cenário definitivo esperado: arte/cenarios/masmorra_1/sala_comerciantes.png
## Provisório: camara_cristais.png tingida (mesma área caminhável da câmara dos cristais).

const PROXIMA_CENA := "res://cenas/corredor_biblioteca.tscn"
const VENDEDOR := "res://arte/personagens/npcs/vendedor.png"
const VENDEDOR_OFERTA := "res://arte/personagens/npcs/vendedor_oferta.png"
const ANIMAL := "res://arte/personagens/npcs/animal_de_carga.png"

# Área do cenário definitivo, coordenadas da tela lógica.
const AREA := [
	Vector2(350, 270), Vector2(420, 270), Vector2(465, 303), Vector2(520, 320),
	Vector2(565, 340), Vector2(640, 366), Vector2(730, 374), Vector2(800, 381),
	Vector2(865, 375), Vector2(900, 399), Vector2(940, 450), Vector2(1005, 476),
	Vector2(1040, 490), Vector2(1035, 542), Vector2(980, 583), Vector2(895, 592),
	Vector2(850, 546), Vector2(790, 546), Vector2(700, 570), Vector2(625, 565),
	Vector2(540, 556), Vector2(455, 541), Vector2(390, 519), Vector2(335, 493),
	Vector2(320, 445), Vector2(355, 400), Vector2(365, 356), Vector2(350, 318),
]

var vendedor: Sprite2D
var animal: Sprite2D


func _ready() -> void:
	# Continuidade: quem sai da sala de tesouros pela porta oeste chega pela passagem leste;
	# a saída é a caverna a noroeste, que dá no arco leste do corredor da biblioteca.
	montar("sala_comerciantes", PackedVector2Array(AREA), Vector2(995, 520), true)

	# Vendedor junto à bancada e animal acomodado sobre o tapete.
	vendedor = imagem(VENDEDOR, 105.0, Vector2(746, 390))
	if vendedor:
		vendedor.modulate = Color(0.92, 0.91, 0.90)
		# Bloqueia apenas a base do vendedor; deixa a frente livre para conversar.
		jogador.obstaculos.append(Rect2(714, 366, 64, 34))
	animal = imagem(ANIMAL, 100.0, Vector2(430, 450))
	if animal:
		animal.modulate = Color(0.94, 0.93, 0.92)
		# A bagagem nao ocupa o chao inteiro: colisao na base do animal.
		jogador.obstaculos.append(Rect2(377, 422, 106, 38))
		# Respiração do animal de carga (a folha "andar" fica para quando ele se mover)
		var t := create_tween().set_loops()
		t.tween_property(animal, "scale:y", animal.scale.y * 1.03, 1.1)
		t.tween_property(animal, "scale:y", animal.scale.y, 1.1)

	adicionar_interacao(Vector2(746, 425), "Falar com os kobolds", _falar_vendedor, 95.0)
	adicionar_interacao(Vector2(430, 475), func() -> String:
		return "Afagar o animal de carga", _afagar_animal, 80.0)

	adicionar_saida(Rect2(345, 266, 62, 46), PROXIMA_CENA, Callable(), "", true, Vector2(420, 322))
	# Volta pela passagem leste, para a sala de tesouros
	adicionar_volta(Rect2(1015, 482, 28, 58), "res://cenas/sala_tesouros.tscn", Vector2(990, 520))
	hud.objetivo("negociar com os kobolds e seguir para a biblioteca")

	if not Progresso.tem("comerciantes_visto"):
		Progresso.marcar("comerciantes_visto")
		await falar([
			["Kobold", "Sss! Monstros! Ufa... pensamos que eram os mercenários de novo."],
			["Gordot", "Vocês estão vendendo coisas no meio de uma invasão?"],
			["Kobold", "Negócios são negócios! Venham, venham, temos de tudo."],
		])


func _falar_vendedor() -> void:
	Sons.tocar("kobold", -3.0, 0.08)
	_trocar_vendedor(VENDEDOR_OFERTA)
	if not Progresso.tem("comerciantes_conversa"):
		Progresso.marcar("comerciantes_conversa")
		await falar([
			["Kobold", "Somos três irmãos kobolds e um único casaco. Compramos e vendemos de tudo."],
			["Kobold", "Os magos humanos foram para a biblioteca, logo adiante. Pagam bem... mas não gostamos deles."],
			["Spike", "Então vamos precisar de equipamento melhor."],
			["Kobold", "Sss, música para os nossos ouvidos! Vejam a mercadoria."],
		])
	var loja := Loja.new()
	add_child(loja)
	if autoteste:
		# Teste automático: compra uma poção (se der) e fecha a loja
		loja.comprar("pocao")
		loja.queue_free()
	else:
		await loja.fechou
	_trocar_vendedor(VENDEDOR)


func _trocar_vendedor(caminho: String) -> void:
	if vendedor and ResourceLoader.exists(caminho):
		var altura := vendedor.texture.get_height() * vendedor.scale.y
		vendedor.texture = load(caminho)
		var esc := altura / vendedor.texture.get_height()
		vendedor.scale = Vector2(esc, esc)


func _afagar_animal() -> void:
	Sons.tocar("saida_bloqueada", 2.0, 0.2, 0.6)      # bufada grave do animal
	if not Progresso.tem("animal_moeda"):
		Progresso.marcar("animal_moeda")
		Progresso.ganhar_dinheiro(5)
		Sons.tocar("moeda", 0.0, 0.0)
		await mensagem("O animal bufa... e uma moeda cai da bagagem! +5", 1.8)
	else:
		await mensagem("O animal de carga bufa, satisfeito.", 1.4)
