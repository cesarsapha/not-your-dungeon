extends Node
## Autoload "Salvamento": saves do jogo em ESPAÇOS (slots), um arquivo JSON para cada um:
##   "auto"         salvamento automático, feito ao entrar em cada sala de exploração;
##   "1", "2", "3"  espaços manuais: o jogador escolhe onde salvar (Esc > Salvar jogo).
## Em qualquer espaço dá para carregar (tela inicial ou Esc > Carregar jogo) e excluir.
## Telas: scripts/menu/tela_saves.gd.
##
## O que é gravado: tudo do Progresso (moedas, itens, equipe, equipamentos, magias, HP/SP/MP
## e marcas das salas), os metadados da SceneTree usados pela Fase 1.1 (picareta coletada,
## Gordot resgatado...) e a sala atual. Ao carregar, o jogo volta para a ENTRADA dessa sala
## com tudo o que já foi feito nela preservado (moedas pegas, baús abertos...).
## Não salva em combate, na tela inicial nem nas telas de conclusão.
## Ao concluir a demonstração, só o salvamento automático é apagado (os manuais ficam).
##
## Uso:  Salvamento.salvar("2") / Salvamento.carregar("2") / Salvamento.apagar("2")
##       Salvamento.existe()  (algum save?)  /  Salvamento.mais_recente()  (espaço do último)

signal salvou(slot: String)

const AUTOMATICO := "auto"
const MANUAIS: Array[String] = ["1", "2", "3"]
const TODOS: Array[String] = ["auto", "1", "2", "3"]
## Save de versões anteriores (um espaço só): vira o salvamento automático.
const ARQUIVO_ANTIGO := "user://save.json"
## Início do nome dos arquivos (os testes trocam por um próprio, para não apagar os saves do jogador).
var prefixo := "user://save"
const VERSAO := 2

## Cenas em que dá para salvar (as salas de exploração da primeira masmorra).
const SALAS := [
	"sala_do_trono", "corredor", "camara_cristais", "sala_resgate",
	"corredor_estreito", "sala_tesouros", "sala_comerciantes", "corredor_biblioteca",
	"biblioteca", "corredor_prisoes", "cela_thyr", "sala_final",
]
## Metadados da SceneTree que não fazem parte do progresso (testes e combate em andamento).
const METAS_IGNORADAS := ["teste_fluxo", "revisao_salas", "encontro", "fase_concluida", "sala_origem"]

## Desligado nos testes automáticos de combate/sala, para não sobrescrever o save do jogador.
var ativo := true
var _ultima_cena: Node


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	ativo = not "--autoteste" in OS.get_cmdline_user_args() and not "--sem-save" in OS.get_cmdline_user_args()
	if ativo and FileAccess.file_exists(ARQUIVO_ANTIGO) and not FileAccess.file_exists(caminho(AUTOMATICO)):
		DirAccess.rename_absolute(ProjectSettings.globalize_path(ARQUIVO_ANTIGO),
			ProjectSettings.globalize_path(caminho(AUTOMATICO)))


## Salvamento automático: ao entrar numa sala nova.
func _process(_delta: float) -> void:
	var cena := get_tree().current_scene
	if cena == _ultima_cena:
		return
	_ultima_cena = cena
	if cena != null and pode_salvar():
		# Espera a sala terminar de se montar (marcas de "visto" etc.)
		await get_tree().process_frame
		if is_instance_valid(cena) and cena == get_tree().current_scene:
			salvar(AUTOMATICO)


func caminho(slot: String) -> String:
	return "%s_%s.json" % [prefixo, slot]


func sala_atual() -> String:
	var cena := get_tree().current_scene
	if cena == null or cena.scene_file_path == "":
		return ""
	return cena.scene_file_path.get_file().get_basename()


func pode_salvar() -> bool:
	return ativo and not get_tree().has_meta("teste_fluxo") and sala_atual() in SALAS


## Existe save neste espaço? Sem espaço: existe save em algum deles?
func existe(slot := "") -> bool:
	if slot != "":
		return FileAccess.file_exists(caminho(slot))
	for s in TODOS:
		if FileAccess.file_exists(caminho(s)):
			return true
	return false


## Espaço do save mais recente ("" se não houver nenhum).
func mais_recente() -> String:
	var melhor := ""
	var tempo := -1.0
	for s in TODOS:
		var dados := ler(s)
		if not dados.is_empty() and float(dados.get("tempo", 0)) > tempo:
			tempo = float(dados.get("tempo", 0))
			melhor = s
	return melhor


func salvar(slot := AUTOMATICO) -> bool:
	if not pode_salvar() or not slot in TODOS:
		return false
	var metas := {}
	for chave: StringName in get_tree().get_meta_list():
		var v: Variant = get_tree().get_meta(chave)
		if str(chave) in METAS_IGNORADAS:
			continue
		if v is bool or v is int or v is float or v is String:
			metas[str(chave)] = v
	var dados := {
		"versao": VERSAO,
		"slot": slot,
		"cena": get_tree().current_scene.scene_file_path,
		"sala": sala_atual(),
		"data": Time.get_datetime_string_from_system(false, true),
		"tempo": Time.get_unix_time_from_system(),
		"progresso": Progresso.exportar(),
		"metas": metas,
	}
	var f := FileAccess.open(caminho(slot), FileAccess.WRITE)
	if f == null:
		push_warning("Salvamento: não consegui gravar %s" % caminho(slot))
		return false
	f.store_string(JSON.stringify(dados, "\t"))
	f.close()
	salvou.emit(slot)
	return true


## Lê o save de um espaço sem aplicar (para as telas mostrarem sala, data e equipe).
## {} se o espaço estiver vazio ou o arquivo estiver corrompido.
func ler(slot := AUTOMATICO) -> Dictionary:
	if not existe(slot):
		return {}
	var dados: Variant = JSON.parse_string(FileAccess.get_file_as_string(caminho(slot)))
	if not dados is Dictionary or not (dados as Dictionary).has("progresso"):
		return {}
	return dados


## Aplica o save do espaço e troca para a sala gravada. Devolve false se estiver vazio/corrompido.
func carregar(slot := "") -> bool:
	if slot == "":
		slot = mais_recente()
	var dados := ler(slot)
	if dados.is_empty():
		return false
	var cena := str(dados.get("cena", ""))
	if not ResourceLoader.exists(cena):
		return false
	for chave in get_tree().get_meta_list():
		get_tree().remove_meta(chave)
	var metas: Dictionary = dados.get("metas", {})
	for chave: String in metas:
		get_tree().set_meta(chave, metas[chave])
	Progresso.importar(dados.progresso)
	Engine.time_scale = 1.0
	get_tree().paused = false
	_ultima_cena = null
	get_tree().change_scene_to_file(cena)
	return true


func apagar(slot := AUTOMATICO) -> void:
	if existe(slot):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(caminho(slot)))


## Nome do espaço para as telas.
static func nome_slot(slot: String) -> String:
	return "Automático" if slot == AUTOMATICO else "Espaço %s" % slot


## Nome legível da sala gravada (tela inicial).
static func nome_sala(sala: String) -> String:
	var nomes := {
		"sala_do_trono": "Sala do trono", "corredor": "Corredor", "camara_cristais": "Câmara dos cristais",
		"sala_resgate": "Sala de resgate", "corredor_estreito": "Corredor estreito",
		"sala_tesouros": "Sala de tesouros", "sala_comerciantes": "Kobolds comerciantes",
		"corredor_biblioteca": "Corredor da biblioteca", "biblioteca": "Biblioteca",
		"corredor_prisoes": "Corredor das prisões", "cela_thyr": "Cela de Thyr", "sala_final": "Câmara principal",
	}
	return str(nomes.get(sala, sala))
