class_name Decoracao
extends Node2D
## Objetos de cenário PROVISÓRIOS desenhados pela própria Godot (sem arquivo de imagem):
## estantes, livros espalhados, correntes, grade de cela, alavanca e braseiro.
## Servem para as salas que ainda não têm cenário definitivo (biblioteca, prisões).
## Quando a arte final da sala chegar com esses objetos pintados, basta não criá-los.
##
## A posição do nó é a base do objeto no chão (para a ordenação por Y).

enum Tipo { ESTANTE, LIVROS, CORRENTES, GRADE, ALAVANCA, BRASEIRO }

const MADEIRA := Color(0.28, 0.17, 0.1)
const MADEIRA_CLARA := Color(0.42, 0.27, 0.15)
const FERRO := Color(0.32, 0.34, 0.4)
const FERRO_CLARO := Color(0.55, 0.58, 0.66)
const CONTORNO := Color(0.07, 0.05, 0.04)
const CORES_LIVROS := [Color(0.55, 0.15, 0.18), Color(0.2, 0.32, 0.55), Color(0.25, 0.45, 0.25),
	Color(0.5, 0.38, 0.15), Color(0.4, 0.22, 0.45), Color(0.65, 0.58, 0.42)]

var tipo := Tipo.ESTANTE
var tamanho := Vector2(100, 120)
## Estante: derrubada/saqueada. Alavanca: puxada. Braseiro: aceso. Grade: aberta.
var ativo := false
var semente := 1
var _fogo: CPUParticles2D


static func criar(tipo_objeto: Tipo, pos: Vector2, tam := Vector2(100, 120), estado := false, seed_ := 1) -> Decoracao:
	var d := Decoracao.new()
	d.tipo = tipo_objeto
	d.position = pos
	d.tamanho = tam
	d.ativo = estado
	d.semente = seed_
	return d


func _ready() -> void:
	if tipo == Tipo.BRASEIRO:
		_fogo = CPUParticles2D.new()
		_fogo.position = Vector2(0, -tamanho.y + 6)
		_fogo.amount = 26
		_fogo.lifetime = 0.8
		_fogo.direction = Vector2.UP
		_fogo.spread = 20.0
		_fogo.initial_velocity_min = 30.0
		_fogo.initial_velocity_max = 70.0
		_fogo.gravity = Vector2(0, -40)
		_fogo.scale_amount_min = 3.0
		_fogo.scale_amount_max = 7.0
		_fogo.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		_fogo.emission_rect_extents = Vector2(tamanho.x * 0.3, 3)
		var rampa := Gradient.new()
		rampa.set_color(0, Color(1.0, 0.85, 0.5))
		rampa.add_point(0.4, Color(1.0, 0.4, 0.6))
		rampa.set_color(rampa.get_point_count() - 1, Color(0.6, 0.1, 0.5, 0.0))
		_fogo.color_ramp = rampa
		_fogo.emitting = ativo
		add_child(_fogo)


func definir(estado: bool) -> void:
	ativo = estado
	if _fogo:
		_fogo.emitting = estado
	queue_redraw()


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	match tipo:
		Tipo.ESTANTE:
			_estante(rng)
		Tipo.LIVROS:
			_livros(rng)
		Tipo.CORRENTES:
			_correntes()
		Tipo.GRADE:
			_grade()
		Tipo.ALAVANCA:
			_alavanca()
		Tipo.BRASEIRO:
			_braseiro()


func _estante(rng: RandomNumberGenerator) -> void:
	var w := tamanho.x
	var h := tamanho.y
	var r := Rect2(-w / 2, -h, w, h)
	draw_rect(r, MADEIRA)
	draw_rect(r, CONTORNO, false, 3.0)
	var prateleiras := 4
	for i in prateleiras:
		var y := -h + 8 + i * (h - 12) / prateleiras
		var alto := (h - 12) / prateleiras - 8
		draw_rect(Rect2(-w / 2 + 6, y, w - 12, alto), Color(0.12, 0.08, 0.06))
		var x := -w / 2 + 8
		while x < w / 2 - 12:
			var lw := rng.randf_range(5, 9)
			# Saqueada: muitas falhas nas prateleiras
			if not ativo or rng.randf() > 0.55:
				var lh := alto * rng.randf_range(0.7, 1.0)
				draw_rect(Rect2(x, y + alto - lh, lw, lh), CORES_LIVROS[rng.randi() % CORES_LIVROS.size()])
			x += lw + 1
		draw_rect(Rect2(-w / 2 + 4, y + alto, w - 8, 4), MADEIRA_CLARA)


func _livros(rng: RandomNumberGenerator) -> void:
	for i in int(tamanho.x / 12):
		var p := Vector2(rng.randf_range(-tamanho.x / 2, tamanho.x / 2), rng.randf_range(-tamanho.y, 0))
		var c: Color = CORES_LIVROS[rng.randi() % CORES_LIVROS.size()]
		draw_set_transform(p, rng.randf_range(-0.8, 0.8))
		draw_rect(Rect2(-9, -6, 18, 12), c)
		draw_rect(Rect2(-9, -6, 18, 12), CONTORNO, false, 1.5)
		draw_rect(Rect2(-7, -4, 14, 2), c.lightened(0.35))
		if rng.randf() < 0.35:
			# página solta
			draw_rect(Rect2(10, -3, 9, 11), Color(0.85, 0.8, 0.65))
	draw_set_transform(Vector2.ZERO)


func _correntes() -> void:
	for lado in [-1, 1]:
		var x: float = lado * tamanho.x / 2
		for i in int(tamanho.y / 10):
			var y := -tamanho.y + i * 10
			draw_arc(Vector2(x, y), 4.0, 0, TAU, 8, FERRO_CLARO if i % 2 == 0 else FERRO, 2.0)
		draw_arc(Vector2(x, -4), 7.0, 0, TAU, 10, FERRO, 3.0)


func _grade() -> void:
	# Cela: barras verticais. Aberta = barras recolhidas para cima (só a parte de cima aparece)
	var w := tamanho.x
	var h := tamanho.y
	var visivel := h * (0.12 if ativo else 1.0)
	draw_rect(Rect2(-w / 2 - 6, -h - 10, w + 12, 12), FERRO)
	draw_rect(Rect2(-w / 2 - 6, -h - 10, w + 12, 12), CONTORNO, false, 2.0)
	var barras := int(w / 22)
	for i in barras + 1:
		var x := -w / 2 + i * w / barras
		draw_rect(Rect2(x - 3, -h, 6, visivel), FERRO)
		draw_line(Vector2(x - 1, -h), Vector2(x - 1, -h + visivel), FERRO_CLARO, 1.5)
	if not ativo:
		draw_rect(Rect2(-w / 2, -h * 0.55, w, 6), FERRO)


func _alavanca() -> void:
	draw_rect(Rect2(-14, -40, 28, 40), FERRO)
	draw_rect(Rect2(-14, -40, 28, 40), CONTORNO, false, 2.0)
	var ponta := Vector2(18, -52) if ativo else Vector2(-18, -52)
	draw_line(Vector2(0, -20), ponta, MADEIRA_CLARA, 5.0)
	draw_circle(ponta, 6.0, Color(0.6, 0.15, 0.15))


func _braseiro() -> void:
	var w := tamanho.x
	var h := tamanho.y
	draw_line(Vector2(-w * 0.3, 0), Vector2(0, -h * 0.55), FERRO, 4.0)
	draw_line(Vector2(w * 0.3, 0), Vector2(0, -h * 0.55), FERRO, 4.0)
	draw_line(Vector2(0, 0), Vector2(0, -h * 0.55), FERRO, 4.0)
	var bacia := PackedVector2Array([Vector2(-w / 2, -h), Vector2(w / 2, -h), Vector2(w * 0.3, -h * 0.55), Vector2(-w * 0.3, -h * 0.55)])
	draw_colored_polygon(bacia, FERRO)
	draw_polyline(bacia + PackedVector2Array([bacia[0]]), CONTORNO, 2.0)
	draw_rect(Rect2(-w / 2 + 4, -h - 4, w - 8, 6), Color(1.0, 0.45, 0.2) if ativo else Color(0.2, 0.18, 0.18))
