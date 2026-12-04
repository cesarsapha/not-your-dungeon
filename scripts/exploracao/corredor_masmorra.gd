class_name CorredorMasmorra
extends SalaBase
## Base dos corredores das Fases 1.2, 1.3 e 1.4 (corredor estreito, da biblioteca e das prisões).
## Enquanto não existem cenários próprios, os três usam o cenário do corredor da Fase 1.1
## (arte/cenarios/masmorra_1/corredor.png) tingido com outra cor (ver cenarios.gd).
## Por isso a área caminhável e a saída são as mesmas de scripts/exploracao/corredor.gd.
##
## Quando chegar o cenário definitivo de um corredor, sobrescreva area_tela(),
## entrada_tela() e saida_tela() na sala correspondente.

# Mesmos pontos de corredor.gd, em coordenadas da TELA.
const AREA := [
	Vector2(400, 175), Vector2(495, 175), Vector2(510, 240), Vector2(620, 270),
	Vector2(700, 370), Vector2(815, 390), Vector2(905, 290), Vector2(995, 290),
	Vector2(1010, 430), Vector2(1010, 540), Vector2(960, 630), Vector2(750, 640),
	Vector2(380, 640), Vector2(350, 530), Vector2(390, 400), Vector2(420, 270),
]
const ENTRADA := Vector2(445, 220)
const SAIDA := Rect2(915, 285, 80, 50)


## Monta o corredor e liga a saída para a próxima cena.
func montar_corredor(id: String, proxima_cena: String) -> void:
	montar(id, area_tela(), entrada_tela(), true)
	adicionar_saida(saida_tela(), proxima_cena, Callable(), "", true, chegada_tela())
	# Os aliados entram depois do Spike, pela escada
	for s: Seguidor in seguidores.values():
		var pos := jogador.position + Vector2(0, 25)
		if not Geometry2D.is_point_in_polygon(pos, jogador.area_caminhavel):
			pos = jogador.position + Vector2(0, -25)
		if not Geometry2D.is_point_in_polygon(pos, jogador.area_caminhavel):
			pos = jogador.position
		s.reposicionar(pos)


## Sobrescreva estas três funções na sala quando o cenário definitivo for diferente.
func area_tela() -> PackedVector2Array:
	return PackedVector2Array(AREA)


func entrada_tela() -> Vector2:
	return ENTRADA


func saida_tela() -> Rect2:
	return SAIDA


## Onde o grupo aparece ao voltar da próxima sala (junto da saída, do lado de dentro).
func chegada_tela() -> Vector2:
	return Vector2.INF
