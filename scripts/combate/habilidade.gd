class_name Habilidade
extends Resource
## Habilidade especial: custa SP e causa dano multiplicado.

@export var nome := ""
@export_multiline var descricao := ""
@export var custo_sp := 5
@export var multiplicador := 1.5
@export var alvo_todos := false
@export var veneno_turnos := 0
@export var veneno_dano := 0
## Turnos em que o usuário atrai os ataques inimigos e recebe 30% menos dano.
@export var provocar_turnos := 0
## Verdadeiro = usa o poder mágico de quem usa contra a resistência mágica do alvo
## (ex.: Onda Infernal do Thyr). Falso = ataque físico, como antes.
@export var magica := false
## Chance (0 a 1) de queimadura em cada alvo atingido, com dano por turno.
@export var chance_queimadura := 0.0
@export var queimadura_turnos := 0
@export var queimadura_dano := 0
## Cor do efeito de partículas (Color(0,0,0,0) = sem efeito extra).
@export var cor_efeito := Color(0, 0, 0, 0)
## Animação tocada ao usar (linha da folha de sprites: "habilidade", "ataque"...).
@export var animacao := "habilidade"
## Efeito sonoro ao usar (nome do .wav em audio/sfx/, sem extensão).
@export var som := ""
## Efeito sonoro quando o golpe acerta.
@export var som_impacto := "impacto_forte"
