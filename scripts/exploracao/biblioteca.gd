extends SalaBase
## Fase 1.3, Tela 2 (GDD): biblioteca saqueada.
## Três magos mercenários saqueiam os pergaminhos. Ao entrar, começa o combate "biblioteca".
## Depois da vitória, os pergaminhos ficam no chão: cada um ensina uma magia à equipe
## (Estilhaço de Cristal, Luz Restauradora e Tempestade Arcana).
## Elemento extra do GDD (Fase 1.3): examinar a estante várias vezes revela um cristal escondido.
##
## Cenário definitivo esperado: arte/cenarios/masmorra_1/biblioteca.png
## Provisório: sala genérica (provisorios/sala_provisoria.png) + estantes de decoracao.gd.
## Sprite definitivo do mago: arte/inimigos/mercenario_mago_sprites.png/.json

const PROXIMA_CENA := "res://cenas/corredor_prisoes.tscn"
const FOLHA_MAGO := "res://arte/inimigos/mercenario_sprites"
const TINTA_MAGO := Color(0.72, 0.55, 1.0)

# Chão do cenário definitivo (tela lógica 1280 x 720).
const AREA := [
	Vector2(520, 288), Vector2(560, 273), Vector2(630, 270), Vector2(685, 292),
	Vector2(735, 310), Vector2(788, 340), Vector2(866, 354), Vector2(910, 326),
	Vector2(970, 307), Vector2(1010, 332), Vector2(1015, 376), Vector2(979, 408),
	Vector2(947, 452), Vector2(920, 473), Vector2(865, 472), Vector2(815, 494),
	Vector2(792, 523), Vector2(765, 547), Vector2(748, 595), Vector2(710, 605),
	Vector2(708, 675), Vector2(565, 675), Vector2(565, 607), Vector2(530, 590),
	Vector2(505, 548), Vector2(473, 515), Vector2(435, 489), Vector2(377, 470),
	Vector2(315, 447), Vector2(315, 425), Vector2(377, 424), Vector2(430, 395),
	Vector2(461, 356), Vector2(490, 330),
]
const POS_MAGOS := [
	Vector2(570, 390), Vector2(710, 350), Vector2(805, 455),
]
const PERGAMINHOS := ["pergaminho_cristal", "pergaminho_cura", "pergaminho_arcano"]
const CLIQUES_ESTANTE := 5

var estante_secreta := 0


func _ready() -> void:
	var vencida := Progresso.tem("biblioteca_vencida")
	montar("biblioteca", PackedVector2Array(AREA), Vector2(640, 555) if vencida else Vector2(640, 626), true)
	_decorar()

	if vencida:
		for i in PERGAMINHOS.size():
			adicionar_item_chao("biblioteca_" + PERGAMINHOS[i], PERGAMINHOS[i], POS_MAGOS[i], 26.0)
		hud.objetivo("recolher os pergaminhos e seguir para as prisões")
	else:
		for pos: Vector2 in POS_MAGOS:
			var definitiva := ResourceLoader.exists("res://arte/inimigos/mercenario_mago_sprites.png")
			var folha := "res://arte/inimigos/mercenario_mago_sprites" if definitiva else FOLHA_MAGO
			var mago := pose(folha, 100.0, pos, "parado", true)
			if mago and not definitiva:
				mago.self_modulate = TINTA_MAGO
		hud.objetivo("deter os magos mercenários")

	# Elemento extra (GDD): estante que esconde um cristal
	adicionar_interacao(Vector2(445, 390), _texto_estante, _examinar_estante, 70.0)

	adicionar_saida(Rect2(956, 316, 62, 55), PROXIMA_CENA, _pergaminhos_recolhidos,
		"Ainda há pergaminhos no chão.", true, Vector2(935, 395))
	# Volta pela escada de baixo, para o corredor da biblioteca
	adicionar_volta(Rect2(567, 652, 140, 23), "res://cenas/corredor_biblioteca.tscn", Vector2(640, 600))

	if not vencida and not get_tree().has_meta("revisao_salas"):
		await _emboscada()


func _decorar() -> void:
	if Cenarios.tem_definitivo("biblioteca"):
		return
	# Estantes encostadas na parede do fundo, entre os arcos e as tochas (algumas saqueadas)
	for dados in [[300, 110, false, 3], [610, 150, true, 5], [880, 80, true, 7]]:
		mundo.add_child(Decoracao.criar(Decoracao.Tipo.ESTANTE, p(dados[0], 318), Vector2(dados[1], 150), dados[2], dados[3]))
	for dados in [[Vector2(300, 520), 11], [Vector2(900, 760), 12], [Vector2(520, 800), 13], [Vector2(1000, 480), 14]]:
		mundo.add_child(Decoracao.criar(Decoracao.Tipo.LIVROS, p(dados[0].x, dados[0].y), Vector2(110, 50), false, dados[1]))


func _emboscada() -> void:
	await falar([
		["Mago 1", "Monstros?! Peguem os pergaminhos e acabem com eles!"],
		["Mago 2", "Esses grimórios valem uma fortuna em Liones."],
		["Spike", "Esses pergaminhos pertencem ao Abismo. Larguem tudo!"],
	])
	await iniciar_combate("biblioteca", "MAGOS!")


func _pergaminhos_recolhidos() -> bool:
	for id in PERGAMINHOS:
		if not Progresso.tem("biblioteca_" + id):
			return false
	return true


func _texto_estante() -> String:
	if Progresso.tem("cristal_oculto_achado") or not Progresso.tem("biblioteca_vencida"):
		return ""
	return "Examinar a estante"


func _examinar_estante() -> void:
	estante_secreta += 1
	var falas := ["Livros de receitas de cogumelos...", "Um tratado sobre cristais do Abismo.",
		"Atrás dos livros... algo brilha?", "Quase alcançando..."]
	if estante_secreta < CLIQUES_ESTANTE:
		await mensagem(falas[mini(estante_secreta - 1, falas.size() - 1)], 1.3)
		return
	Progresso.marcar("cristal_oculto_achado")
	await mensagem("Um cristal escondido entre os livros!", 1.5)
	await receber_item("cristal_oculto")
