class_name DadosUnidade
extends Resource
## Atributos fixos de um personagem (monstro ou inimigo), conforme o GDD:
## pontos de vida, defesa, ataque e nível.

@export var nome := ""
@export var eh_monstro := true
@export var nivel := 1
@export var hp_max := 100
@export var sp_max := 30
@export var ataque := 10
@export var defesa := 5
@export var velocidade := 10
## Gordot: sempre age primeiro no combate.
@export var sempre_primeiro := false
## Spike: vida adicional (0.2 = +20% de HP).
@export var bonus_vida := 0.0
@export var habilidades: Array[Habilidade] = []

@export_group("Magia")
## MP: reserva de mana para as magias (GDD, página 07).
@export var mp_max := 0
## Poder mágico: aumenta o dano e a cura das magias.
@export var poder_magico := 5
## Resistência mágica: reduz o dano das magias recebidas.
@export var resistencia_magica := 3
## Magias equipadas (até 4). Nos monstros, vêm do Progresso (pergaminhos + inatas).
@export var magias: Array[Magia] = []

@export_group("Visual")
## Cor do retângulo usado enquanto não existe sprite.
@export var cor := Color.WHITE
## Tamanho em tela (largura x altura) do personagem.
@export var tamanho := Vector2(60, 100)
@export var textura: Texture2D
## Caminho da folha de animações sem extensão (usa <caminho>.png e <caminho>.json).
## Se existir, substitui a textura parada.
@export var animacoes := ""
@export var espelhar := false
## Cor multiplicada no sprite. Usada pelos sprites provisórios (ex.: mago = lacaio tingido de roxo).
@export var tinta := Color.WHITE

@export_group("Som")
## Som do ataque básico (nome do .wav em audio/sfx/, sem extensão).
@export var som_ataque := "ataque_espada"
