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

# Mesma área da câmara dos cristais (camara_cristais.gd), coordenadas da imagem 1200 x 896.
const AREA := [
	Vector2(265, 270), Vector2(365, 270), Vector2(420, 325), Vector2(475, 325),
	Vector2(475, 410), Vector2(485, 515), Vector2(590, 550), Vector2(700, 525),
	Vector2(785, 475), Vector2(920, 435), Vector2(950, 365), Vector2(1015, 290),
	Vector2(1080, 330), Vector2(1050, 420), Vector2(1080, 490), Vector2(1090, 570),
	Vector2(1050, 675), Vector2(1010, 745), Vector2(925, 760), Vector2(895, 695),
	Vector2(785, 710), Vector2(705, 690), Vector2(570, 700), Vector2(435, 710),
	Vector2(310, 665), Vector2(220, 610), Vector2(180, 490), Vector2(250, 460),
	Vector2(275, 380),
]

var vendedor: Sprite2D
var animal: Sprite2D


func _ready() -> void:
	montar("sala_comerciantes", PackedVector2Array(AREA), Vector2(320, 330))

	vendedor = imagem(VENDEDOR, 135.0, p(700, 640))
	animal = imagem(ANIMAL, 120.0, p(880, 655))
	if animal:
		# Respiração do animal de carga (a folha "andar" fica para quando ele se mover)
		var t := create_tween().set_loops()
		t.tween_property(animal, "scale:y", animal.scale.y * 1.03, 1.1)
		t.tween_property(animal, "scale:y", animal.scale.y, 1.1)

	adicionar_interacao(p(700, 660), "Falar com os kobolds", _falar_vendedor, 95.0)
	adicionar_interacao(p(880, 670), func() -> String:
		return "Afagar o animal de carga", _afagar_animal, 80.0)

	var saida := p(1045, 335)
	adicionar_saida(Rect2(saida - Vector2(40, 30), Vector2(80, 60)), PROXIMA_CENA)
	hud.objetivo("negociar com os kobolds e seguir para a biblioteca")

	if not Progresso.tem("comerciantes_visto"):
		Progresso.marcar("comerciantes_visto")
		await falar([
			["Kobold", "Sss! Monstros! Ufa... pensamos que eram os mercenários de novo."],
			["Gordot", "Vocês estão vendendo coisas no meio de uma invasão?"],
			["Kobold", "Negócios são negócios! Venham, venham, temos de tudo."],
		])


func _falar_vendedor() -> void:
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
	if not Progresso.tem("animal_moeda"):
		Progresso.marcar("animal_moeda")
		Progresso.ganhar_dinheiro(5)
		Sons.tocar("moeda", 0.0, 0.0)
		await mensagem("O animal bufa... e uma moeda cai da bagagem! +5", 1.8)
	else:
		await mensagem("O animal de carga bufa, satisfeito.", 1.4)
