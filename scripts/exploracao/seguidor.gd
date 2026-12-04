class_name Seguidor
extends Node2D
## Aliado que acompanha o Spike na exploração (Gordot, Thyr...).
## Percorre os pontos por onde o "lider" passou, em vez de cortar caminho até ele:
## assim acompanha as curvas e contorna os obstáculos (mesma lógica do Gordot na sala de resgate).
## A posição do nó é o PÉ do personagem (para a ordenação por Y).

const VELOCIDADE := 185.0
const PASSO_RASTRO := 12.0

## Nó seguido (o jogador ou outro seguidor).
var lider: Node2D
var distancia := 78.0
var anim: AnimatedSprite2D
var rastro: Array[Vector2] = []
var ultima_animacao := "andar_frente"
## Pausa o seguidor (cenas de diálogo, animações especiais).
var parado := false


static func criar(folha: String, altura: float, lider_seguido: Node2D, distancia_seguir := 78.0) -> Seguidor:
	var s := Seguidor.new()
	s.lider = lider_seguido
	s.distancia = distancia_seguir
	s.anim = FolhaSprites.criar(folha, altura)
	if s.anim:
		s.add_child(s.anim)
		FolhaSprites.posar(s.anim, "andar_frente", 0)
	return s


func _process(delta: float) -> void:
	if anim == null or lider == null or parado:
		return
	if rastro.is_empty():
		rastro.append(lider.position)
	if rastro.back().distance_to(lider.position) >= PASSO_RASTRO:
		rastro.append(lider.position)

	# Conserva uma distância aproximada do líder.
	var distancia_rastro := position.distance_to(rastro[0])
	for i in range(1, rastro.size()):
		distancia_rastro += rastro[i - 1].distance_to(rastro[i])
	if distancia_rastro < distancia:
		FolhaSprites.posar(anim, ultima_animacao, 0)
		return

	var alvo: Vector2 = rastro[0]
	var anterior := position
	position = anterior.move_toward(alvo, VELOCIDADE * delta)
	var movimento := position - anterior
	if position.distance_to(alvo) < 0.5 and rastro.size() > 1:
		rastro.pop_front()

	if movimento.length_squared() < 0.01:
		FolhaSprites.posar(anim, ultima_animacao, 0)
		return
	if absf(movimento.x) >= absf(movimento.y):
		ultima_animacao = "andar_lado"
		FolhaSprites.virar(anim, movimento.x < 0)
	elif movimento.y > 0:
		ultima_animacao = "andar_frente"
		FolhaSprites.virar(anim, false)
	else:
		ultima_animacao = "costas"
		FolhaSprites.virar(anim, false)
		FolhaSprites.posar(anim, "costas")
		return
	if anim.animation != ultima_animacao or not anim.is_playing():
		anim.play(ultima_animacao)


## Reinicia o rastro (ex.: depois de teleportar o grupo).
func reposicionar(pos: Vector2) -> void:
	position = pos
	rastro.clear()


## Toca uma animação da folha de combate (ex.: "interacao", "vitoria") e volta a seguir.
func encenar(nome: String) -> void:
	if anim == null or not anim.sprite_frames.has_animation(nome):
		return
	parado = true
	FolhaSprites.virar(anim, false)
	anim.play(nome)
	if not anim.sprite_frames.get_animation_loop(nome):
		await anim.animation_finished
	parado = false
