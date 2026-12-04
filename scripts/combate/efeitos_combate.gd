class_name EfeitosCombate
extends RefCounted
## Efeitos visuais das magias e habilidades mágicas: folhas de sprites e
## partículas da Godot. Não mudam regras do combate.
##
## Uso:  await EfeitosCombate.projetil(self, origem, destino, cor)
##       EfeitosCombate.explosao(self, posicao, cor)
##       await EfeitosCombate.onda(self, 600.0, 1100.0, 440.0, cor)
##       EfeitosCombate.cura(self, posicao)


## Explosão de partículas que some sozinha.
static func explosao(pai: Node, pos: Vector2, cor: Color, quantidade := 28, forca := 220.0) -> void:
	var p := _particulas(pos, cor, quantidade)
	p.direction = Vector2.UP
	p.spread = 180.0
	p.initial_velocity_min = forca * 0.4
	p.initial_velocity_max = forca
	p.gravity = Vector2(0, 260)
	pai.add_child(p)
	_liberar(pai, p, 1.2)


## Bola de energia indo de "de" até "para" (com rastro), seguida de explosão.
static func projetil(pai: Node, de: Vector2, para: Vector2, cor: Color, duracao := 0.35) -> void:
	var bola := Node2D.new()
	bola.position = de
	bola.z_index = 20
	var nucleo := Polygon2D.new()
	nucleo.polygon = _circulo(11.0)
	nucleo.color = cor.lightened(0.5)
	var halo := Polygon2D.new()
	halo.polygon = _circulo(19.0)
	halo.color = Color(cor, 0.45)
	bola.add_child(halo)
	bola.add_child(nucleo)
	var rastro := _particulas(Vector2.ZERO, cor, 30)
	rastro.one_shot = false
	rastro.emitting = true
	rastro.lifetime = 0.35
	rastro.initial_velocity_max = 30.0
	bola.add_child(rastro)
	pai.add_child(bola)
	var t := pai.create_tween()
	t.tween_property(bola, "position", para, duracao).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await t.finished
	bola.queue_free()
	explosao(pai, para, cor, 34, 260.0)


## Onda de fogo pelo chão, da esquerda para a direita (Onda Infernal do Thyr).
static func onda(pai: Node, de_x: float, ate_x: float, y: float, cor: Color, duracao := 0.6) -> void:
	var passos := 9
	for i in passos + 1:
		var x := lerpf(de_x, ate_x, float(i) / passos)
		var chama := _particulas(Vector2(x, y + randf_range(-40, 60)), cor if i % 2 == 0 else Color(1.0, 0.6, 0.2), 22)
		chama.direction = Vector2.UP
		chama.spread = 25.0
		chama.initial_velocity_min = 120.0
		chama.initial_velocity_max = 260.0
		chama.gravity = Vector2(0, -60)
		chama.scale_amount_max = 9.0
		pai.add_child(chama)
		_liberar(pai, chama, 1.2)
		await pai.get_tree().create_timer(duracao / passos).timeout


## Brilhos verdes subindo em volta do alvo.
static func cura(pai: Node, pos: Vector2, cor := Color(0.55, 1.0, 0.55)) -> void:
	var p := _particulas(pos, cor, 30)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(40, 50)
	p.direction = Vector2.UP
	p.spread = 15.0
	p.initial_velocity_min = 40.0
	p.initial_velocity_max = 110.0
	p.gravity = Vector2.ZERO
	p.lifetime = 1.0
	pai.add_child(p)
	_liberar(pai, p, 1.4)


## Clarão rápido na tela inteira.
static func clarao(pai: Node, cor: Color, intensidade := 0.35) -> void:
	var camada := CanvasLayer.new()
	camada.layer = 20
	var r := ColorRect.new()
	r.size = Vector2(1280, 720)
	r.color = Color(cor, intensidade)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	camada.add_child(r)
	pai.add_child(camada)
	var t := pai.create_tween()
	t.tween_property(r, "color:a", 0.0, 0.35)
	t.tween_callback(camada.queue_free)


# ---------------------------------------------------------------- Sprites importados

const FOLHA_MAGO := "res://arte/efeitos/magia_mago_sprites"
const FOLHA_INVESTIDA := "res://arte/efeitos/investida_dupla_sprites"


## Efeito ancorado pelo chão. Retorna null quando a arte ainda não foi importada.
## A animação não repete e se remove sozinha, sem bloquear o fluxo da batalha.
static func iniciar_sprite(pai: Node, caminho: String, animacao: String, pos: Vector2, altura: float, fps := 0.0) -> AnimatedSprite2D:
	var sprite := FolhaSprites.criar(caminho, altura)
	if sprite == null:
		return null
	if not sprite.sprite_frames.has_animation(animacao):
		sprite.free()
		return null
	sprite.sprite_frames.set_animation_loop(animacao, false)
	if fps > 0.0:
		sprite.sprite_frames.set_animation_speed(animacao, fps)
	sprite.position += pos
	sprite.z_index = 20
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pai.add_child(sprite)
	sprite.animation_finished.connect(sprite.queue_free, CONNECT_ONE_SHOT)
	sprite.play(animacao)
	return sprite


## O projétil original aponta para a direita. Giramos o nó para que viaje
## do cajado do mago até o alvo, inclusive da direita para a esquerda.
static func projetil_mago(pai: Node, de: Vector2, para: Vector2, cor: Color, duracao := 0.35) -> void:
	var sprite := FolhaSprites.criar(FOLHA_MAGO, 125.0)
	if sprite == null:
		await projetil(pai, de, para, cor, duracao)
		return
	if not sprite.sprite_frames.has_animation("projetil"):
		sprite.free()
		await projetil(pai, de, para, cor, duracao)
		return
	var bola := Node2D.new()
	bola.position = de
	bola.rotation = (para - de).angle()
	bola.z_index = 20
	pai.add_child(bola)
	bola.add_child(sprite)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Os três quadros crescem durante o voo, sem voltar ao primeiro.
	sprite.sprite_frames.set_animation_loop("projetil", false)
	sprite.sprite_frames.set_animation_speed("projetil", float(sprite.sprite_frames.get_frame_count("projetil")) / duracao)
	sprite.frame_changed.connect(func() -> void: _ancorar_projetil(sprite))
	sprite.play("projetil")
	_ancorar_projetil(sprite)
	var t := pai.create_tween()
	t.tween_property(bola, "position", para, duracao)
	await t.finished
	bola.queue_free()
	# O dano é aplicado pelo combate no instante em que o projétil chega.
	# A base do sprite de impacto fica um pouco abaixo desse ponto.
	if iniciar_sprite(pai, FOLHA_MAGO, "impacto", para + Vector2(0, 48), 118.0) == null:
		explosao(pai, para, cor, 34, 260.0)


## A textura original da flecha aponta para a esquerda. A ponta segue o alvo.
static func flecha(pai: Node2D, de: Vector2, para: Vector2, especial: bool) -> void:
	var seta := Sprite2D.new()
	seta.texture = load("res://arte/objetos/flecha.png")
	var largura := 54.0 if especial else 38.0
	var escala := largura / seta.texture.get_width()
	seta.scale = Vector2(escala, escala)
	seta.offset = Vector2(seta.texture.get_width() * 0.5, 0)
	seta.position = de
	seta.rotation = (para - de).angle() + PI
	seta.z_index = 20
	if especial:
		seta.modulate = Color(0.65, 0.95, 1.0)
	pai.add_child(seta)
	var t := pai.create_tween()
	t.tween_property(seta, "position", para, 0.45)
	await t.finished
	seta.queue_free()


## Centraliza a parte dianteira desenhada, não a célula vazia da folha.
## Assim o núcleo não pula verticalmente quando o projétil cresce.
static func _ancorar_projetil(sprite: AnimatedSprite2D) -> void:
	var textura := sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	var area := textura.get_image().get_used_rect()
	var ponta := Vector2(area.end.x - area.size.x * 0.15, area.position.y + area.size.y * 0.5)
	sprite.position = -ponta * sprite.scale


# ---------------------------------------------------------------- Auxiliares

static func _particulas(pos: Vector2, cor: Color, quantidade: int) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.position = pos
	p.z_index = 15
	p.amount = quantidade
	p.one_shot = true
	p.explosiveness = 0.85
	p.lifetime = 0.7
	p.emitting = true
	p.scale_amount_min = 3.0
	p.scale_amount_max = 7.0
	var rampa := Gradient.new()
	rampa.set_color(0, cor.lightened(0.35))
	rampa.set_color(1, Color(cor, 0.0))
	p.color_ramp = rampa
	return p


static func _liberar(pai: Node, no: Node, depois: float) -> void:
	pai.get_tree().create_timer(depois).timeout.connect(func() -> void:
		if is_instance_valid(no):
			no.queue_free())


static func _circulo(raio: float, lados := 12) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in lados:
		pts.append(Vector2.from_angle(TAU * i / lados) * raio)
	return pts
