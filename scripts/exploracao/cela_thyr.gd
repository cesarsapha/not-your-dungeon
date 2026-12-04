extends SalaBase
## Fase 1.4, Tela 2 (GDD): cela de Thyr.
## Thyr, o golem de armadura vazia, está acorrentado numa cela com a chama quase apagada.
## Romper o selo abre a cela; falar com Thyr o recruta para a equipe.
## Depois disso Thyr acende o braseiro: ponto de descanso (MP de toda a equipe restaurado).
##
## Sprite: arte/personagens/monstros/thyr_sprites (linha "especial" = preso e enfraquecido,
## "interacao" = acendendo o braseiro, como na folha da equipe).
## Cenário definitivo esperado: arte/cenarios/masmorra_1/cela_thyr.png
## O selo está desenhado no cenário; o braseiro continua sendo um objeto separado.

const PROXIMA_CENA := "res://cenas/sala_final.tscn"
const FOLHA_THYR := "res://arte/personagens/monstros/thyr_sprites"

# Área caminhável com o selo fechado, em coordenadas da tela lógica.
const AREA := [
	Vector2(250, 410), Vector2(300, 392), Vector2(350, 375), Vector2(410, 375),
	Vector2(470, 365), Vector2(520, 346), Vector2(560, 340), Vector2(720, 340),
	Vector2(758, 350), Vector2(800, 376), Vector2(860, 387), Vector2(930, 395),
	Vector2(977, 390), Vector2(1015, 411), Vector2(1019, 465), Vector2(987, 499),
	Vector2(951, 537), Vector2(910, 554), Vector2(855, 557), Vector2(807, 562),
	Vector2(758, 570), Vector2(705, 578), Vector2(650, 586), Vector2(600, 592),
	Vector2(548, 582), Vector2(490, 575), Vector2(438, 559), Vector2(385, 535),
	Vector2(349, 554), Vector2(327, 598), Vector2(286, 592), Vector2(282, 557),
	Vector2(300, 523), Vector2(318, 490), Vector2(300, 453), Vector2(265, 444),
]
const POS_THYR := Vector2(640, 299)
const POS_SELO := Vector2(640, 352)
const POS_BRASEIRO := Vector2(405, 455)
## Um dos kobolds comerciantes seguiu a equipe: última loja antes do chefe, para as moedas
## ganhas na biblioteca e nas prisões terem uso.
const POS_KOBOLD := Vector2(870, 478)
const VENDEDOR := "res://arte/personagens/npcs/vendedor.png"

var thyr_preso: AnimatedSprite2D
var braseiro: Decoracao


func _ready() -> void:
	montar("cela_thyr", PackedVector2Array(AREA), Vector2(335, 520), true)
	var aberta := Progresso.tem("cela_aberta")
	var recrutado := Progresso.na_equipe("Thyr")

	if not recrutado:
		thyr_preso = pose(FOLHA_THYR, 118.0, POS_THYR, "especial")
	else:
		Sons.tocar_musica("descanso", 1.5)     # um respiro antes do confronto final
	if aberta:
		_atualizar_selo()
	braseiro = Decoracao.criar(Decoracao.Tipo.BRASEIRO, POS_BRASEIRO, Vector2(56, 70), Progresso.tem("braseiro_aceso"))
	mundo.add_child(braseiro)
	# Colisão na base do braseiro (antes dava para atravessá-lo)
	jogador.obstaculos.append(Rect2(POS_BRASEIRO + Vector2(-22, -18), Vector2(44, 20)))
	var kobold := imagem(VENDEDOR, 92.0, POS_KOBOLD, true)
	if kobold:
		kobold.modulate = Color(0.9, 0.88, 0.88)
		jogador.obstaculos.append(Rect2(POS_KOBOLD + Vector2(-28, -22), Vector2(56, 28)))
		adicionar_interacao(POS_KOBOLD + Vector2(0, 32), "Negociar com o kobold", _negociar, 80.0)

	adicionar_interacao(Vector2(640, 378), _texto_thyr, _falar_thyr, 95.0)
	adicionar_interacao(POS_SELO, func() -> String:
		return "" if Progresso.tem("cela_aberta") else "Romper o selo mágico", _romper_selo, 60.0)
	adicionar_interacao(POS_BRASEIRO + Vector2(0, 30), _texto_braseiro, _descansar, 80.0)

	# Volta pelo arco oeste, para o corredor das prisões
	adicionar_volta(Rect2(284, 572, 46, 26), "res://cenas/corredor_prisoes.tscn", Vector2(335, 520))
	adicionar_saida(Rect2(978, 397, 48, 56), PROXIMA_CENA,
		func() -> bool: return Progresso.na_equipe("Thyr"), "Não posso deixar o prisioneiro para trás.")
	_atualizar_objetivo()

	if not Progresso.tem("cela_visto"):
		Progresso.marcar("cela_visto")
		await falar([
			["Thyr", "...Mais humanos? Venham, então. Minha chama ainda não se apagou."],
			["Spike", "Não somos humanos. Sou Spike, do Abismo de Cristais. Este é Gordot."],
			["Thyr", "Monstros... Sou Thyr. Os mercenários me acorrentaram e drenaram meu fogo para as tochas deles."],
			["Gordot", "Esse selo mágico está prendendo Thyr. Precisamos rompê-lo."],
		])


func _atualizar_objetivo() -> void:
	if Progresso.na_equipe("Thyr"):
		hud.objetivo("descansar no braseiro e seguir para a câmara principal")
	elif Progresso.tem("cela_aberta"):
		hud.objetivo("falar com Thyr")
	else:
		hud.objetivo("abrir a cela de Thyr")


func _texto_thyr() -> String:
	if Progresso.na_equipe("Thyr"):
		return ""
	return "Libertar Thyr" if Progresso.tem("cela_aberta") else "Falar com o prisioneiro"


func _falar_thyr() -> void:
	if not Progresso.tem("cela_aberta"):
		await falar([["Thyr", "Esse selo está drenando a minha chama. Desfaça a magia... rápido."]])
		return
	await falar([
		["Thyr", "Livre... depois de tanto tempo."],
		["Thyr", "O líder dos mercenários tomou a câmara principal. É de lá que comanda a invasão."],
		["Spike", "Estamos indo enfrentá-lo. Venha com a gente."],
		["Thyr", "Será uma honra queimar cada um deles. Minha chama é sua, Spike."],
	])
	# A chama volta: Thyr se levanta (pose de vitória) e entra na equipe
	if thyr_preso:
		thyr_preso.play("vitoria")
		Sons.tocar("magia_fogo", 0.0, 0.0)
		EfeitosCombate.explosao(self, POS_THYR - Vector2(0, 90), Color(1.0, 0.45, 0.7), 40, 200.0)
		await get_tree().create_timer(0.9).timeout
		var pos: Vector2 = (thyr_preso.get_parent() as Node2D).position
		thyr_preso.get_parent().queue_free()
		thyr_preso = null
		Progresso.recrutar("Thyr")
		Sons.tocar_musica("descanso", 2.5)
		var ultimo: Node2D = seguidores.get("Gordot", jogador)
		var thyr := adicionar_seguidor("Thyr", ultimo, pos)
		thyr.reposicionar(pos + Vector2(0, 50))
	Sons.tocar("vitoria", 0.0, 0.0)
	await mensagem("Thyr entrou para a equipe!", 1.8)
	await mensagem("Thyr: Especial Onda Infernal e a magia Chama Fátua.", 2.0)
	_atualizar_objetivo()


func _romper_selo() -> void:
	Progresso.marcar("cela_aberta")
	Sons.tocar("selo_quebra", 0.0, 0.0)
	await get_tree().create_timer(0.3).timeout
	_atualizar_selo()
	await mensagem("O selo mágico se desfez!", 1.4)
	_atualizar_objetivo()


## Troca apenas a textura: o cenário liberado deve manter a mesma composição e dimensões.
func _atualizar_selo() -> void:
	var caminho := "res://arte/cenarios/masmorra_1/cela_thyr_liberada.png"
	if ResourceLoader.exists(caminho):
		var textura := load(caminho) as Texture2D
		if textura and fundo_cenario:
			fundo_cenario.texture = textura
			var esc := 720.0 / textura.get_height()
			fundo_cenario.scale = Vector2(esc, esc)
			fundo_cenario.position = Vector2((1280.0 - textura.get_width() * esc) / 2.0, 0)
	else:
		push_warning("Cenário da cela liberada não encontrado: " + caminho)
	# Permite entrar no recuo da cela depois de romper o selo.
	var area_aberta := PackedVector2Array(AREA)
	var idx := area_aberta.find(Vector2(560, 340))
	area_aberta.insert(idx + 1, Vector2(560, 275))
	area_aberta.insert(idx + 2, Vector2(720, 275))
	jogador.area_caminhavel = area_aberta
	queue_redraw()


func _texto_braseiro() -> String:
	if not Progresso.na_equipe("Thyr") or Progresso.tem("braseiro_usado"):
		return ""     # o descanso só pode ser usado uma vez
	return "Descansar no braseiro" if Progresso.tem("braseiro_aceso") else "Pedir a Thyr que acenda o braseiro"


## Ponto de descanso (GDD), uma única vez: recupera completamente o MP (o HP já começa cheio a cada combate).
func _descansar() -> void:
	if not Progresso.tem("braseiro_aceso"):
		Progresso.marcar("braseiro_aceso")
		var thyr: Seguidor = seguidores.get("Thyr")
		if thyr:
			await thyr.encenar("interacao")
		braseiro.definir(true)
	Progresso.marcar("braseiro_usado")
	Progresso.descansar()
	Sons.tocar("descanso", 0.0, 0.0)
	await mensagem("Descanso junto ao fogo: MP de toda a equipe restaurado.", 2.0)


func _negociar() -> void:
	Sons.tocar("kobold", -3.0, 0.08)
	if not Progresso.tem("cela_kobold_conversa"):
		Progresso.marcar("cela_kobold_conversa")
		await falar([
			["Kobold", "Sss! Achou que só tinha um de nós? Meus irmãos ficaram com a banca."],
			["Kobold", "O líder dos mercenários está logo ali. Quem vai enfrentá-lo precisa de poções..."],
		])
	var loja := Loja.new()
	add_child(loja)
	if autoteste:
		loja.queue_free()
	else:
		await loja.fechou
