class_name Encontros
extends RefCounted
## Encontros de combate da primeira masmorra. A exploração escolhe o encontro com
## get_tree().set_meta("encontro", "<id>") antes de abrir cenas/combate.tscn.
##
## Campos:
##   inimigos         Array[DadosUnidade]
##   posicoes         posição (pé) de cada inimigo na tela de combate
##   cenario          id do cenário de fundo (ver scripts/comum/cenarios.gd)
##   inicio           mensagem do começo da batalha
##   vitoria / info_vitoria   textos da tela de vitória
##   retorno          cena aberta depois da vitória
##   marca            marca de vitória gravada (tree meta na Fase 1.1, Progresso nas demais)
##   recompensa       moedas ganhas na vitória
##   chefe            não permite fugir e usa o texto de chefe
##   equipe_padrao    equipe usada quando o combate é aberto direto (testes)

const POS_PADRAO := [Vector2(850, 390), Vector2(980, 470), Vector2(790, 500)]
## No confronto final, o líder ocupa a primeira linha, mais perto dos monstros.
## A ordem corresponde a lacaio, líder e arqueiro.
const POS_FINAL := [Vector2(970, 345), Vector2(755, 430), Vector2(1000, 485)]


static func dados(id: String) -> Dictionary:
	match id:
		"resgate":
			# GDD, Fase 1.1 Tela 4: primeiro combate contra um lacaio e um arqueiro
			var inimigos: Array[DadosUnidade] = [BancoDados.mercenario_lacaio(1), BancoDados.mercenario_arqueiro()]
			return {
				"inimigos": inimigos, "posicoes": POS_PADRAO, "cenario": "sala_resgate",
				"inicio": "Os mercenários impedem o resgate de Gordot!",
				"vitoria": "VITÓRIA! Os mercenários deixaram uma chave.",
				"info_vitoria": "Pressione Z para retornar à sala de resgate.",
				"retorno": "res://cenas/sala_resgate.tscn", "marca": "resgate_vencido",
				"recompensa": 15, "chefe": false, "equipe_padrao": ["Spike"],
			}
		"biblioteca":
			# GDD, Fase 1.3 Tela 2: três magos mercenários saqueando pergaminhos
			var magos: Array[DadosUnidade] = [
				BancoDados.mercenario_mago(1), BancoDados.mercenario_mago(2), BancoDados.mercenario_mago(3)]
			return {
				"inimigos": magos, "posicoes": POS_PADRAO, "cenario": "biblioteca",
				"inicio": "Três magos mercenários saqueiam a biblioteca!",
				"vitoria": "VITÓRIA! Os magos largaram os pergaminhos.",
				"info_vitoria": "Pressione Z para recolher os pergaminhos.",
				"retorno": "res://cenas/biblioteca.tscn", "marca": "biblioteca_vencida",
				"recompensa": 45, "chefe": false, "equipe_padrao": ["Spike", "Gordot"],
			}
	# "final" — GDD, Fase 1.5: chefe, um básico e um atirador contra Spike, Gordot e Thyr
	var grupo: Array[DadosUnidade] = [
		BancoDados.mercenario_lacaio(1), BancoDados.mercenario_lider(), BancoDados.mercenario_arqueiro()]
	# Balanceamento para três aliados (Spike, Gordot e Thyr com magias e equipamentos):
	# vida, resistência mágica e ataque deste grupo aumentam só neste encontro.
	# Abaixo da metade da vida o Líder entra em fúria (combate.gd, _furia_do_lider).
	_reforcar(grupo[0], 95, 6, 4)
	_reforcar(grupo[1], 345, 9, 0)     # era 380: chefe estava forte demais nos testes manuais
	_reforcar(grupo[2], 75, 5, 3)
	return {
		"inimigos": grupo, "posicoes": POS_FINAL, "cenario": "sala_final",
		"inicio": "Os mercenários avançam, liderados pelo Mercenário Líder!",
		"vitoria": "VITÓRIA! O Mercenário Líder caiu.",
		"info_vitoria": "Pressione Z para continuar.",
		"retorno": "res://cenas/sala_final.tscn", "marca": "camara_vencida",
		"recompensa": 60, "chefe": true, "equipe_padrao": ["Spike", "Gordot", "Thyr"],
	}


## Ajusta vida e resistência mágica de um inimigo só neste encontro.
static func _reforcar(d: DadosUnidade, hp: int, resistencia: int, ataque_extra := 0) -> void:
	d.hp_max = hp
	d.resistencia_magica = resistencia
	d.ataque += ataque_extra


## Fundo da batalha: a sala de resgate e a sala final usam a arte definitiva já existente.
static func caminho_cenario(id_cenario: String) -> String:
	if id_cenario == "sala_resgate":
		return "res://arte/cenarios/masmorra_1/sala_resgate.png"
	return Cenarios.caminho(id_cenario)
