class_name Combatente
extends Node2D
## Uma unidade em combate (monstro ou inimigo).
## Enquanto não houver sprite, desenha um retângulo colorido no lugar.
## A posição do nó é o PÉ do personagem.

var dados: DadosUnidade
var hp := 0
var hp_max := 0
var sp := 0
## MP atual (magias). Os monstros começam com o MP guardado no Progresso.
var mp := 0
var mp_max := 0
var defendendo := false:
	set(valor):
		defendendo = valor
		queue_redraw()
var veneno_turnos := 0
var veneno_dano := 0
## Queimadura (Onda Infernal, Chama Fátua): dano no começo de cada turno.
var queimadura_turnos := 0
var queimadura_dano := 0
## Turnos restantes de provocação (atrai ataques e recebe 30% menos dano).
var provocando := 0:
	set(valor):
		provocando = valor
		queue_redraw()
var selecionado := false:
	set(valor):
		selecionado = valor
		queue_redraw()

var vivo: bool:
	get:
		return hp > 0

var _sprite: Sprite2D
var _anim: AnimatedSprite2D


func configurar(d: DadosUnidade) -> void:
	dados = d
	hp_max = roundi(d.hp_max * (1.0 + d.bonus_vida))
	hp = hp_max
	sp = d.sp_max
	mp_max = d.mp_max
	mp = mp_max
	if d.animacoes != "" and _carregar_animacoes(d.animacoes):
		pass
	elif d.textura:
		_sprite = Sprite2D.new()
		_sprite.texture = d.textura
		_sprite.flip_h = d.espelhar
		var escala := d.tamanho.y / d.textura.get_height()
		_sprite.scale = Vector2(escala, escala)
		# Reduzir pixel art em escala não inteira serrilha; nesse caso suaviza
		if escala < 1.0:
			_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		_sprite.position = Vector2(0, -d.tamanho.y / 2)
		_sprite.self_modulate = d.tinta
		add_child(_sprite)
	queue_redraw()


## Monta as animações a partir da folha de sprites (ver scripts/comum/folha_sprites.gd).
func _carregar_animacoes(caminho: String) -> bool:
	_anim = FolhaSprites.criar(caminho, dados.tamanho.y, dados.espelhar)
	if _anim == null:
		return false
	add_child(_anim)
	# Sprites provisórios tingidos (ex.: mago mercenário = lacaio em roxo)
	_anim.self_modulate = dados.tinta
	_anim.play("parado")
	return true


## Animações que terminam segurando o último quadro em vez de voltar para "parado".
const SEGURAM := ["derrota", "vitoria", "defesa"]


## Toca uma animação; as que não repetem voltam para "parado" no fim (exceto as de SEGURAM).
func tocar(nome: String) -> void:
	if _anim == null or not _anim.sprite_frames.has_animation(nome):
		return
	_anim.play(nome)
	if not _anim.sprite_frames.get_animation_loop(nome):
		await _anim.animation_finished
		if not nome in SEGURAM and _anim.animation == nome:
			_anim.play("parado")


func receber_dano(quantidade: int, ignorar_defesa := false) -> int:
	if defendendo and not ignorar_defesa:
		quantidade = ceili(quantidade / 2.0)
	if provocando > 0 and not ignorar_defesa:
		quantidade = ceili(quantidade * 0.7)
	hp = maxi(0, hp - quantidade)
	if _anim:
		tocar("dano" if vivo else "derrota")
	else:
		modulate = Color(1, 0.35, 0.35)
		var t := create_tween()
		t.tween_property(self, "modulate", Color.WHITE if vivo else Color(1, 1, 1, 0.35), 0.3)
	queue_redraw()
	return quantidade


func curar(quantidade: int) -> int:
	var antes := hp
	hp = mini(hp_max, hp + quantidade)
	queue_redraw()
	return hp - antes


func animar_ataque(destino: Vector2, animacao := "ataque") -> void:
	var origem := position
	var ida := 0.12
	var volta := 0.15
	if _anim and _anim.sprite_frames.has_animation(animacao):
		var duracao := _anim.sprite_frames.get_frame_count(animacao) / _anim.sprite_frames.get_animation_speed(animacao)
		ida = duracao * 0.4
		volta = duracao * 0.4
	var t := create_tween()
	t.tween_property(self, "position", origem + (destino - origem).normalized() * 60.0, ida)
	t.tween_property(self, "position", origem, volta)
	if _anim and _anim.sprite_frames.has_animation(animacao):
		await tocar(animacao)
		if t.is_running():
			await t.finished
	else:
		await t.finished


func _draw() -> void:
	var t := dados.tamanho
	if _sprite == null and _anim == null:
		var cor := dados.cor if vivo else Color(0.3, 0.3, 0.3)
		draw_rect(Rect2(-t.x / 2, -t.y, t.x, t.y), cor)
		draw_rect(Rect2(-t.x / 2, -t.y, t.x, t.y), Color.BLACK, false, 2.0)

	var fonte := ThemeDB.fallback_font
	draw_string(fonte, Vector2(-80, 22), dados.nome.to_upper(), HORIZONTAL_ALIGNMENT_CENTER, 160, 16)

	# Barra de vida acima da cabeça
	var largura := 80.0
	var topo := -t.y - 16
	draw_rect(Rect2(-largura / 2, topo, largura, 8), Color(0.15, 0.05, 0.05))
	draw_rect(Rect2(-largura / 2, topo, largura * hp / float(hp_max), 8), Color(0.85, 0.15, 0.15))
	if veneno_turnos > 0:
		draw_string(fonte, Vector2(largura / 2 + 4, topo + 9), "VEN", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.GREEN_YELLOW)
	elif queimadura_turnos > 0:
		draw_string(fonte, Vector2(largura / 2 + 4, topo + 9), "QUEI", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1.0, 0.55, 0.3))
	# Barra de MP (só de quem usa magia)
	if mp_max > 0:
		draw_rect(Rect2(-largura / 2, topo + 9, largura, 4), Color(0.05, 0.05, 0.15))
		draw_rect(Rect2(-largura / 2, topo + 9, largura * mp / float(mp_max), 4), Color(0.35, 0.55, 1.0))
	if defendendo:
		draw_string(fonte, Vector2(-largura / 2 - 32, topo + 9), "DEF", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.SKY_BLUE)
	elif provocando > 0:
		draw_string(fonte, Vector2(-largura / 2 - 38, topo + 9), "PROV", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.ORANGE)

	if selecionado:
		var y := topo - 8
		draw_colored_polygon(PackedVector2Array([Vector2(-10, y - 14), Vector2(10, y - 14), Vector2(0, y)]), Color.YELLOW)
