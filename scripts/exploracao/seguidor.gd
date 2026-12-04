class_name Seguidor
extends Node2D
## Aliado que acompanha o Spike na exploração (Gordot, Thyr...).
## Percorre os pontos por onde o "lider" passou, em vez de cortar caminho até ele:
## assim acompanha as curvas e contorna os obstáculos (mesma lógica do Gordot na sala de resgate).
## A posição do nó é o PÉ do personagem (para a ordenação por Y).

const VELOCIDADE := 185.0
## Registra pontos próximos para evitar cortar curvas e quinas.
const PASSO_RASTRO := 0.5

## Nó seguido (o jogador ou outro seguidor).
var lider: Node2D
var distancia := 78.0
var anim: AnimatedSprite2D
var rastro: Array[Vector2] = []
var ultima_animacao := "andar_frente"
var _tempo_passos := 0.0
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
	if anim == null or not is_instance_valid(lider):
		return
	if parado:
		return # Preserva as animações de encenação e diálogo.
	var anterior := position
	position = avancar_rastro(position, rastro, lider.position, distancia, VELOCIDADE * delta)
	var movimento := position - anterior
	if movimento.length_squared() < 0.000001:
		_tempo_passos = 0.0
	else:
		_tempo_passos += delta
	ultima_animacao = animar_caminhada(anim, movimento, ultima_animacao, _tempo_passos)


## Compartilhado com a sala de resgate. Avança ao longo do caminho percorrido,
## sem parar a cada ponto nem ultrapassar a distância desejada do líder.
static func avancar_rastro(pos: Vector2, caminho: Array[Vector2], pos_lider: Vector2, distancia_desejada: float, passo: float) -> Vector2:
	if caminho.is_empty():
		caminho.append(pos_lider)
	elif caminho.back().distance_to(pos_lider) >= PASSO_RASTRO:
		caminho.append(pos_lider)

	var comprimento := pos.distance_to(caminho[0])
	for i in range(1, caminho.size()):
		comprimento += caminho[i - 1].distance_to(caminho[i])
	var restante := minf(maxf(0.0, comprimento - distancia_desejada), passo)
	while not caminho.is_empty():
		var alvo: Vector2 = caminho[0]
		var trecho := pos.distance_to(alvo)
		if trecho <= 0.001 and caminho.size() > 1:
			caminho.pop_front()
			continue
		if restante <= 0.0 or trecho <= 0.001:
			break
		var avancar := minf(trecho, restante)
		pos = pos.move_toward(alvo, avancar)
		restante -= avancar
		if avancar >= trecho and caminho.size() > 1:
			caminho.pop_front()
		else:
			break
	return pos


## A direção acompanha o movimento real. Costas tem somente um quadro;
## o balanço visual simula passos sem deslocar o nó de colisão.
static func animar_caminhada(sprite: AnimatedSprite2D, movimento: Vector2, ultima: String, tempo: float) -> String:
	if movimento.length_squared() < 0.000001:
		FolhaSprites.virar(sprite, sprite.flip_h if ultima == "andar_lado" else false)
		FolhaSprites.posar(sprite, ultima, 0)
		return ultima
	if absf(movimento.x) + 0.001 >= absf(movimento.y):
		ultima = "andar_lado"
		FolhaSprites.virar(sprite, movimento.x < 0)
	elif movimento.y > 0:
		ultima = "andar_frente"
		FolhaSprites.virar(sprite, false)
	else:
		ultima = "costas"
		FolhaSprites.virar(sprite, false)
		FolhaSprites.posar(sprite, ultima)
		sprite.position.y -= absf(sin(tempo * 14.0)) * 2.5
		return ultima
	if sprite.animation != ultima or not sprite.is_playing():
		sprite.play(ultima)
	return ultima


## Reinicia o rastro (ex.: depois de teleportar o grupo).
func reposicionar(pos: Vector2) -> void:
	position = pos
	rastro.clear()
	_tempo_passos = 0.0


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
