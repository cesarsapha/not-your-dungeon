class_name Magia
extends Resource
## Magia (GDD, página 07): aprendida com pergaminhos, gasta MP e usa o PODER MÁGICO
## de quem lança contra a RESISTÊNCIA MÁGICA do alvo (a defesa física não conta).
## Cada monstro equipa até 4 magias fora do combate (menu da equipe, tecla C).
##
## Dano = base + poder mágico x multiplicador - resistência mágica do alvo x 0,5
## Cura = base + poder mágico x multiplicador

enum Alvo { INIMIGO, TODOS_INIMIGOS, ALIADO }

@export var nome := ""
@export_multiline var descricao := ""
@export var custo_mp := 6
@export var base := 10
@export var multiplicador := 1.0
@export var alvo := Alvo.INIMIGO
## Verdadeiro = recupera HP do alvo em vez de causar dano.
@export var cura := false
## Chance (0 a 1) de deixar o alvo queimando.
@export var chance_queimadura := 0.0
@export var queimadura_turnos := 0
@export var queimadura_dano := 0

@export_group("Visual e som")
## Cor das partículas do efeito (ver scripts/combate/efeitos_combate.gd).
@export var cor := Color(0.6, 0.4, 1.0)
## Animação de quem lança (linha "magia" das folhas de sprites).
@export var animacao := "magia"
@export var som := "investida_esmeralda"
@export var som_impacto := "impacto"
