class_name Cenarios
extends RefCounted
## Cenários das salas das Fases 1.2 a 1.5, com troca automática para a arte provisória.
##
## Cada sala tem um caminho DEFINITIVO (arte/cenarios/masmorra_1/<sala>.png). Enquanto a
## equipe não desenhar esse arquivo, o jogo usa um cenário PROVISÓRIO (outro cenário
## existente tingido, ou a sala genérica de ferramentas/gerar_cenario_provisorio.py).
## Para trocar pela arte final: salve o PNG no caminho definitivo e, se o chão for
## diferente, ajuste o polígono AREA da sala (coordenadas da imagem).

const PASTA := "res://arte/cenarios/masmorra_1/"
const SALA_PROVISORIA := PASTA + "provisorios/sala_provisoria.png"

## id -> [provisório, tinta do provisório]
const LISTA := {
	"corredor_estreito": [PASTA + "corredor.png", Color(0.72, 0.78, 0.9)],
	"sala_tesouros": [PASTA + "sala_final.png", Color(1.0, 0.88, 0.62)],
	"sala_comerciantes": [PASTA + "camara_cristais.png", Color(1.0, 0.82, 0.66)],
	"corredor_biblioteca": [PASTA + "corredor.png", Color(0.78, 0.68, 1.0)],
	"biblioteca": [SALA_PROVISORIA, Color(0.62, 0.56, 0.78)],
	"corredor_prisoes": [PASTA + "corredor.png", Color(0.9, 0.6, 0.6)],
	"cela_thyr": [SALA_PROVISORIA, Color(0.7, 0.45, 0.45)],
	"sala_final": [PASTA + "sala_final.png", Color.WHITE],
}


## Música de cada sala (audio/musica/, geradas por ferramentas/gerar_musica.py).
const MUSICAS := {
	"sala_do_trono": "sala_do_trono",
	"corredor": "masmorra", "camara_cristais": "masmorra", "sala_resgate": "masmorra",
	"corredor_estreito": "masmorra", "sala_tesouros": "masmorra", "sala_comerciantes": "kobolds",
	"corredor_biblioteca": "misterio", "biblioteca": "misterio",
	"corredor_prisoes": "misterio", "cela_thyr": "misterio", "sala_final": "tensao",
}


## Som de fundo de cada sala (audio/sfx/): vento e gotas nas cavernas, fogo nas salas com tochas.
const AMBIENTES := {
	"sala_do_trono": "ambiente_tochas", "sala_comerciantes": "ambiente_tochas", "biblioteca": "ambiente_tochas",
	"cela_thyr": "ambiente_tochas", "sala_tesouros": "ambiente_tochas",
}


static func ambiente(id: String) -> String:
	return str(AMBIENTES.get(id, "ambiente_caverna"))


static func musica(id: String) -> String:
	return str(MUSICAS.get(id, "masmorra"))


static func caminho_definitivo(id: String) -> String:
	return PASTA + id + ".png"


static func tem_definitivo(id: String) -> bool:
	return ResourceLoader.exists(caminho_definitivo(id))


## Caminho do cenário que será usado (o definitivo, se existir).
static func caminho(id: String) -> String:
	if tem_definitivo(id):
		return caminho_definitivo(id)
	return str(LISTA.get(id, [SALA_PROVISORIA])[0])


## Tinta aplicada ao cenário: branco no definitivo, cor do provisório caso contrário.
static func tinta(id: String) -> Color:
	if tem_definitivo(id) or not LISTA.has(id):
		return Color.WHITE
	return LISTA[id][1]


## Cria o fundo ajustado à altura da tela (720) e centralizado, como nas salas da Fase 1.1.
## Devolve o Sprite2D; escala e deslocamento ficam nos metadados "escala" e "deslocamento".
static func montar(pai: Node, id: String) -> Sprite2D:
	var fundo := Sprite2D.new()
	var arquivo := caminho(id)
	if ResourceLoader.exists(arquivo):
		fundo.texture = load(arquivo)
	else:
		# Sem nenhum arquivo: um retângulo escuro do tamanho padrão evita erros
		var img := Image.create(1200, 896, false, Image.FORMAT_RGB8)
		img.fill(Color(0.08, 0.07, 0.1))
		fundo.texture = ImageTexture.create_from_image(img)
	fundo.centered = false
	fundo.z_index = -1
	fundo.modulate = tinta(id)
	var escala := 720.0 / fundo.texture.get_height()
	var deslocamento := (1280.0 - fundo.texture.get_width() * escala) / 2.0
	fundo.scale = Vector2(escala, escala)
	fundo.position = Vector2(deslocamento, 0)
	fundo.set_meta("escala", escala)
	fundo.set_meta("deslocamento", deslocamento)
	pai.add_child(fundo)
	return fundo
