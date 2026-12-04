extends SalaBase
## Fase 1.4, Tela 2 (GDD): cela de Thyr.
## Thyr, o golem de armadura vazia, está acorrentado numa cela com a chama quase apagada.
## Puxar a alavanca abre a cela; falar com Thyr o recruta para a equipe.
## Depois disso Thyr acende o braseiro: ponto de descanso (MP de toda a equipe restaurado).
##
## Sprite: arte/personagens/monstros/thyr_sprites (linha "especial" = preso e enfraquecido,
## "interacao" = acendendo o braseiro, como na folha da equipe).
## Cenário definitivo esperado: arte/cenarios/masmorra_1/cela_thyr.png
## Provisório: sala genérica tingida de vermelho + grade, alavanca e braseiro de decoracao.gd.

const PROXIMA_CENA := "res://cenas/sala_final.tscn"
const FOLHA_THYR := "res://arte/personagens/monstros/thyr_sprites"

# Chão da sala provisória (imagem 1200 x 896) com o recuo da cela no meio da parede do fundo.
const AREA := [
	Vector2(70, 330), Vector2(450, 330), Vector2(450, 490), Vector2(750, 490),
	Vector2(750, 330), Vector2(1130, 330), Vector2(1130, 845), Vector2(70, 845),
]
const POS_THYR := Vector2(600, 440)
const POS_ALAVANCA := Vector2(880, 300)
const POS_BRASEIRO := Vector2(300, 470)

var thyr_preso: AnimatedSprite2D
var grade: Decoracao
var alavanca: Decoracao
var braseiro: Decoracao


func _ready() -> void:
	montar("cela_thyr", PackedVector2Array(AREA), Vector2(190, 360))
	var aberta := Progresso.tem("cela_aberta")
	var recrutado := Progresso.na_equipe("Thyr")

	if not recrutado:
		thyr_preso = pose(FOLHA_THYR, 118.0, p(POS_THYR.x, POS_THYR.y), "especial")
	grade = Decoracao.criar(Decoracao.Tipo.GRADE, p(POS_THYR.x, POS_THYR.y + 40), Vector2(240 * escala, 170 * escala), aberta)
	mundo.add_child(grade)
	alavanca = Decoracao.criar(Decoracao.Tipo.ALAVANCA, p(POS_ALAVANCA.x, POS_ALAVANCA.y), Vector2.ZERO, aberta)
	add_child(alavanca)
	braseiro = Decoracao.criar(Decoracao.Tipo.BRASEIRO, p(POS_BRASEIRO.x, POS_BRASEIRO.y), Vector2(56, 70), Progresso.tem("braseiro_aceso"))
	mundo.add_child(braseiro)

	adicionar_interacao(p(600, 520), _texto_thyr, _falar_thyr, 95.0)
	adicionar_interacao(p(POS_ALAVANCA.x, 350), func() -> String:
		return "" if Progresso.tem("cela_aberta") else "Puxar a alavanca", _puxar_alavanca, 75.0)
	adicionar_interacao(p(POS_BRASEIRO.x, POS_BRASEIRO.y + 30), _texto_braseiro, _descansar, 80.0)

	var saida := p(1010, 340)
	adicionar_saida(Rect2(saida - Vector2(45, 25), Vector2(90, 50)), PROXIMA_CENA,
		func() -> bool: return Progresso.na_equipe("Thyr"), "Não posso deixar o prisioneiro para trás.")
	_atualizar_objetivo()

	if not Progresso.tem("cela_visto"):
		Progresso.marcar("cela_visto")
		await falar([
			["Thyr", "...Mais humanos? Venham, então. Minha chama ainda não se apagou."],
			["Spike", "Não somos humanos. Sou Spike, do Abismo de Cristais. Este é Gordot."],
			["Thyr", "Monstros... Sou Thyr. Os mercenários me acorrentaram e drenaram meu fogo para as tochas deles."],
			["Gordot", "Tem uma alavanca ali na parede! Deve abrir a cela."],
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
		await falar([["Thyr", "As correntes estão presas à grade. Procure um mecanismo... rápido."]])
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
		EfeitosCombate.explosao(self, p(POS_THYR.x, POS_THYR.y - 90), Color(1.0, 0.45, 0.7), 40, 200.0)
		await get_tree().create_timer(0.9).timeout
		var pos: Vector2 = (thyr_preso.get_parent() as Node2D).position
		thyr_preso.get_parent().queue_free()
		thyr_preso = null
		Progresso.recrutar("Thyr")
		var ultimo: Node2D = seguidores.get("Gordot", jogador)
		var thyr := adicionar_seguidor("Thyr", ultimo, pos)
		thyr.reposicionar(pos + Vector2(0, 50))
	Sons.tocar("vitoria", 0.0, 0.0)
	await mensagem("Thyr entrou para a equipe!", 1.8)
	await mensagem("Thyr: Especial Onda Infernal e a magia Chama Fátua.", 2.0)
	_atualizar_objetivo()


func _puxar_alavanca() -> void:
	Progresso.marcar("cela_aberta")
	Sons.tocar("alavanca", 0.0, 0.0)
	alavanca.definir(true)
	await get_tree().create_timer(0.3).timeout
	grade.definir(true)
	await mensagem("A grade da cela se ergue!", 1.4)
	_atualizar_objetivo()


func _texto_braseiro() -> String:
	if not Progresso.na_equipe("Thyr"):
		return ""
	return "Descansar no braseiro" if Progresso.tem("braseiro_aceso") else "Pedir a Thyr que acenda o braseiro"


## Ponto de descanso (GDD): recupera completamente o MP (o HP já começa cheio a cada combate).
func _descansar() -> void:
	if not Progresso.tem("braseiro_aceso"):
		Progresso.marcar("braseiro_aceso")
		var thyr: Seguidor = seguidores.get("Thyr")
		if thyr:
			await thyr.encenar("interacao")
		braseiro.definir(true)
	Progresso.descansar()
	Sons.tocar("descanso", 0.0, 0.0)
	await mensagem("Descanso junto ao fogo: MP de toda a equipe restaurado.", 2.0)
