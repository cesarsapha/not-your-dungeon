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

# Chão da sala provisória (imagem 1200 x 896)
const AREA := [Vector2(70, 330), Vector2(1130, 330), Vector2(1130, 845), Vector2(70, 845)]
const POS_MAGOS := [Vector2(560, 560), Vector2(720, 470), Vector2(780, 650)]
const PERGAMINHOS := ["pergaminho_cristal", "pergaminho_cura", "pergaminho_arcano"]
const CLIQUES_ESTANTE := 5

var estante_secreta := 0


func _ready() -> void:
	var vencida := Progresso.tem("biblioteca_vencida")
	montar("biblioteca", PackedVector2Array(AREA), Vector2(640, 600) if vencida else Vector2(190, 360))
	_decorar()

	if vencida:
		for i in PERGAMINHOS.size():
			adicionar_item_chao("biblioteca_" + PERGAMINHOS[i], PERGAMINHOS[i], p(POS_MAGOS[i].x, POS_MAGOS[i].y), 26.0)
		hud.objetivo("recolher os pergaminhos e seguir para as prisões")
	else:
		for pos: Vector2 in POS_MAGOS:
			var mago := pose(FOLHA_MAGO, 100.0, p(pos.x, pos.y), "parado", true)
			if mago:
				mago.self_modulate = TINTA_MAGO
		hud.objetivo("deter os magos mercenários")

	# Elemento extra (GDD): estante que esconde um cristal
	adicionar_interacao(p(340, 345), _texto_estante, _examinar_estante, 70.0)

	var saida := p(1010, 340)
	adicionar_saida(Rect2(saida - Vector2(45, 25), Vector2(90, 50)), PROXIMA_CENA, _pergaminhos_recolhidos,
		"Ainda há pergaminhos no chão.")

	if not vencida:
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
