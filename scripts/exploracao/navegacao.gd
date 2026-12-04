class_name Navegacao
extends RefCounted
## Continuidade entre as salas: lembra de qual sala o grupo saiu, para a sala seguinte
## colocá-lo junto da porta certa (ao voltar para a sala anterior, ele aparece na porta
## por onde tinha saído, e não na entrada original).
##
## Quem troca de sala chama Navegacao.saindo_de(self) antes de change_scene_to_file;
## a sala nova chama Navegacao.origem(get_tree()) no _ready (o valor é consumido).

const META := "sala_origem"


## Guarda a cena atual como origem da próxima sala.
static func saindo_de(no: Node) -> void:
	var cena := no.scene_file_path
	if cena == "" and no.owner:
		cena = no.owner.scene_file_path
	no.get_tree().set_meta(META, cena)


## Cena de onde o grupo veio ("" se não veio de outra sala). Consome o valor.
static func origem(arvore: SceneTree) -> String:
	var cena := str(arvore.get_meta(META, ""))
	if arvore.has_meta(META):
		arvore.remove_meta(META)
	return cena
