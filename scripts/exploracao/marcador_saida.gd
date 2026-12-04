class_name MarcadorSaida
extends Node2D
## Indicador de saída: duas setas suaves no chão apontando para fora da sala. Ficam quase
## apagadas e acendem quando o jogador se aproxima. Usado por todas as salas
## (SalaBase e as salas da Fase 1.1).

## Distância em que as setas acendem.
const ALCANCE := 220.0

## Nó do jogador (as setas acendem com ele por perto).
var alvo: Node2D


## Cria o marcador na borda da área de saída, apontando para fora da tela.
## direcao: Vector2.ZERO = calcula pela posição na tela.
static func criar(pai: Node, area: Rect2, jogador: Node2D, direcao := Vector2.ZERO) -> MarcadorSaida:
	var centro := area.get_center()
	if direcao == Vector2.ZERO:
		var fora := centro - Vector2(640, 400)
		direcao = Vector2(signf(fora.x), 0) if absf(fora.x) / 640.0 > absf(fora.y) / 360.0 else Vector2(0, signf(fora.y))
		if direcao == Vector2.ZERO:
			direcao = Vector2.DOWN
	var m := MarcadorSaida.new()
	m.alvo = jogador
	m.position = centro - direcao * 26.0
	m.rotation = direcao.angle()
	m.z_index = 1
	for i in 2:
		var seta := Line2D.new()
		seta.points = PackedVector2Array([Vector2(-7, -11), Vector2(4, 0), Vector2(-7, 11)])
		seta.width = 4.0
		seta.default_color = Color(EstiloUI.CRISTAL, 0.9 - i * 0.3)
		seta.joint_mode = Line2D.LINE_JOINT_ROUND
		seta.begin_cap_mode = Line2D.LINE_CAP_ROUND
		seta.end_cap_mode = Line2D.LINE_CAP_ROUND
		seta.position = Vector2(i * 14, 0)
		m.add_child(seta)
	m.modulate.a = 0.25
	pai.add_child(m)
	var t := m.create_tween().set_loops()
	t.tween_property(m, "position", m.position + direcao * 10.0, 0.8).set_trans(Tween.TRANS_SINE)
	t.tween_property(m, "position", m.position, 0.8).set_trans(Tween.TRANS_SINE)
	return m


func _process(delta: float) -> void:
	if not is_instance_valid(alvo):
		return
	var perto := alvo.position.distance_to(position) < ALCANCE
	modulate.a = move_toward(modulate.a, 0.95 if perto else 0.3, delta * 2.5)
