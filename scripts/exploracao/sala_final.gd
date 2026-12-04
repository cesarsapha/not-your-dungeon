# Fase 1.5 (Câmara principal, GDD): Spike, Gordot e Thyr contra o chefe, um básico e um atirador.
extends Node2D
## Câmara principal do Abismo de Cristais: apresentação do líder dos mercenários.
## Primeira entrada: o grupo entra, o líder ameaça e começa o combate "final".
## Depois da vitória (marca "camara_vencida"): encerramento narrativo com o Imperador Zork
## e a tela de conclusão da demonstração (cenas/fase_concluida.tscn, "masmorra_1").

const CENARIO := "res://arte/cenarios/masmorra_1/sala_final.png"
const COMBATE := "res://cenas/combate.tscn"
const CONCLUSAO := "res://cenas/fase_concluida.tscn"
const TRANSICAO = preload("res://scripts/exploracao/transicao_combate.gd")

## Folha, altura e posição final (na imagem 1024 x 765) de cada monstro ao entrar.
const EQUIPE := {
	"Spike": ["res://arte/personagens/monstros/spike_sprites", 110.0, Vector2(520, 610)],
	"Gordot": ["res://arte/personagens/monstros/gordot_sprites", 125.0, Vector2(410, 665)],
	"Thyr": ["res://arte/personagens/monstros/thyr_sprites", 118.0, Vector2(630, 665)],
}

const ENCERRAMENTO := [
	["Líder", "Malditos monstros... Isso não acaba aqui. Liones mandará mais de nós."],
	["Gordot", "Que mande. Kepis não viveu para ver isto... mas nós vivemos."],
	["Thyr", "Quantos outros ainda estão acorrentados lá fora, esperando?"],
	["Spike", "O Abismo está livre. Mas a inquisição não vai parar por aqui."],
	["Zork", "Hmph. Quanto barulho só para buscar alguns cristais."],
	["Zork", "...Ainda assim, defenderam o Abismo. Fizeram o que um imperador esperaria."],
	["Zork", "Spike. Leve seus novos companheiros. Encontrem os monstros que Liones persegue."],
	["Zork", "Que cada um deles possa escolher onde viver. Vão. E tragam meus cristais na volta."],
	["Spike", "Sim, meu imperador."],
]

var escala: float
var deslocamento: float
var mundo: Node2D
var aliados := {}
var dialogo: CaixaDialogo


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color(0.04, 0.05, 0.07))
	# Mantém o enquadramento das salas de exploração.
	var fundo := Sprite2D.new()
	fundo.texture = load(CENARIO)
	fundo.centered = false
	fundo.z_index = -1
	escala = 720.0 / fundo.texture.get_height()
	deslocamento = (1280.0 - fundo.texture.get_width() * escala) / 2.0
	fundo.scale = Vector2(escala, escala)
	fundo.position = Vector2(deslocamento, 0)
	add_child(fundo)
	mundo = Node2D.new()
	mundo.y_sort_enabled = true
	add_child(mundo)
	dialogo = CaixaDialogo.new()
	add_child(dialogo)

	if Progresso.tem("camara_vencida"):
		_encerramento()
	else:
		_apresentacao()


## Fase 1.5, antes do combate: os mercenários ocupam a câmara.
func _apresentacao() -> void:
	# Os subordinados ficam atrás do líder, perto do fundo da sala.
	TRANSICAO.criar_pose(mundo, "res://arte/inimigos/mercenario_sprites", 100.0, _coordenada(Vector2(350, 380)), true)
	TRANSICAO.criar_pose(mundo, "res://arte/inimigos/mercenario_arqueiro_sprites", 100.0, _coordenada(Vector2(675, 380)), true)
	TRANSICAO.criar_pose(mundo, "res://arte/inimigos/mercenario_chefe_sprites", 150.0, _coordenada(Vector2(512, 480)), true)

	# Spike, Gordot e Thyr entram juntos pelo acesso inferior.
	await _entrada_da_equipe()

	# Apresentação breve antes do impacto visual da batalha.
	var aviso := Label.new()
	aviso.position = Vector2(0, 40)
	aviso.size = Vector2(1280, 50)
	aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	aviso.add_theme_font_size_override("font_size", 24)
	aviso.add_theme_color_override("font_outline_color", Color.BLACK)
	aviso.add_theme_constant_override("outline_size", 6)
	aviso.z_index = 5
	aviso.text = "FASE 1.5 — CÂMARA PRINCIPAL"
	add_child(aviso)
	await get_tree().create_timer(1.2).timeout
	aviso.hide()
	await dialogo.falar([
		["Líder", "Então são vocês que andam soltando os prisioneiros."],
		["Líder", "Nenhum monstro sairá vivo daqui!"],
		["Thyr", "Veremos quem queima primeiro."],
	])

	get_tree().set_meta("encontro", "final")
	await TRANSICAO.executar(self, "CONFRONTO FINAL!")
	get_tree().change_scene_to_file(COMBATE)


func _entrada_da_equipe() -> void:
	var entrada := create_tween().set_parallel(true)
	var atraso := 0.0
	for nome in EQUIPE:
		if not Progresso.na_equipe(nome) and Progresso.equipe.size() > 1:
			continue
		var dados: Array = EQUIPE[nome]
		var destino: Vector2 = dados[2]
		var no: Node2D = TRANSICAO.criar_pose(mundo, dados[0], dados[1], _coordenada(destino + Vector2(0, 130)))
		if no.get_child_count() > 0:
			FolhaSprites.posar(no.get_child(0) as AnimatedSprite2D, "costas")
		aliados[nome] = no
		entrada.tween_property(no, "position", _coordenada(destino), 0.7).set_delay(atraso)
		atraso += 0.1
	await entrada.finished


## Depois da vitória: o líder caído, a conversa final e o Imperador Zork.
func _encerramento() -> void:
	var lider := TRANSICAO.criar_pose(mundo, "res://arte/inimigos/mercenario_chefe_sprites", 150.0, _coordenada(Vector2(512, 470)), true)
	if lider.get_child_count() > 0:
		FolhaSprites.posar(lider.get_child(0) as AnimatedSprite2D, "derrota", 1)
	for nome in EQUIPE:
		if not Progresso.na_equipe(nome):
			continue
		var dados: Array = EQUIPE[nome]
		var no := TRANSICAO.criar_pose(mundo, dados[0], dados[1], _coordenada(dados[2]))
		if no.get_child_count() > 0:
			FolhaSprites.posar(no.get_child(0) as AnimatedSprite2D, "costas")
		aliados[nome] = no
	await get_tree().create_timer(0.6).timeout
	await dialogo.falar(ENCERRAMENTO.slice(0, 4))

	# O líder foge mancando; o Imperador desce até a câmara
	var t := create_tween()
	t.tween_property(lider, "modulate:a", 0.0, 0.8)
	await t.finished
	var zork := TRANSICAO.criar_pose(mundo, "res://arte/personagens/monstros/zork_sprites", 150.0, _coordenada(Vector2(512, 800)))
	var anim_zork: AnimatedSprite2D = zork.get_child(0) if zork.get_child_count() > 0 else null
	if anim_zork:
		FolhaSprites.posar(anim_zork, "costas")
	Sons.tocar_musica("sala_do_trono", 1.5)
	var chegada := create_tween()
	chegada.tween_property(zork, "position", _coordenada(Vector2(512, 690)), 1.2)
	await chegada.finished
	for no: Node2D in aliados.values():
		if no.get_child_count() > 0:
			FolhaSprites.posar(no.get_child(0) as AnimatedSprite2D, "andar_frente", 0)
	await dialogo.falar(ENCERRAMENTO.slice(4))
	for no: Node2D in aliados.values():
		if no.get_child_count() > 0:
			FolhaSprites.posar(no.get_child(0) as AnimatedSprite2D, "vitoria")

	await get_tree().create_timer(0.8).timeout
	get_tree().set_meta("fase_concluida", "masmorra_1")
	var cortina := ColorRect.new()
	cortina.color = Color(0, 0, 0, 0)
	cortina.size = Vector2(1280, 720)
	var camada := CanvasLayer.new()
	camada.layer = 40
	camada.add_child(cortina)
	add_child(camada)
	var f := create_tween()
	f.tween_property(cortina, "color:a", 1.0, 1.0)
	await f.finished
	get_tree().change_scene_to_file(CONCLUSAO)


# Converte posições da imagem original (1024 x 765) para a tela.
func _coordenada(ponto: Vector2) -> Vector2:
	return ponto * escala + Vector2(deslocamento, 0)
