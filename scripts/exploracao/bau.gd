class_name Bau
extends Node2D
## Baú de tesouro (Fase 1.2). Fechado até o jogador abrir com Z.
## Artes: arte/objetos/bau_fechado.png e bau_aberto.png (recortadas da folha de assets
## da equipe por ferramentas/gerar_itens_masmorra1.py). Sem a arte, desenha um retângulo.
## A posição do nó é a base do baú no chão.

const FECHADO := "res://arte/objetos/bau_fechado.png"
const ABERTO := "res://arte/objetos/bau_aberto.png"

var altura := 62.0
var aberto := false
var sprite: Sprite2D


static func criar(pos: Vector2, ja_aberto := false, altura_bau := 62.0) -> Bau:
	var b := Bau.new()
	b.position = pos
	b.aberto = ja_aberto
	b.altura = altura_bau
	return b


func _ready() -> void:
	sprite = Sprite2D.new()
	sprite.centered = true
	add_child(sprite)
	_atualizar()


func _atualizar() -> void:
	var caminho := ABERTO if aberto else FECHADO
	if not ResourceLoader.exists(caminho):
		sprite.texture = null
		queue_redraw()
		return
	sprite.texture = load(caminho)
	var esc := altura / sprite.texture.get_height()
	sprite.scale = Vector2(esc, esc)
	sprite.position = Vector2(0, -altura / 2.0)


func abrir() -> void:
	if aberto:
		return
	aberto = true
	_atualizar()
	EfeitosCombate.explosao(self, Vector2(0, -altura * 0.6), Color(1.0, 0.85, 0.35), 24, 160.0)


func _draw() -> void:
	if sprite and sprite.texture:
		return
	# Placeholder: caixa marrom
	draw_rect(Rect2(-30, -altura, 60, altura), Color(0.45, 0.28, 0.14))
	draw_rect(Rect2(-30, -altura, 60, altura), Color.BLACK, false, 2.0)
