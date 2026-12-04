extends Node
## Autoload "Configuracoes": opções do jogador, guardadas em user://configuracoes.cfg
## (separadas dos saves, valem para todas as partidas).
##   tela_cheia       janela ou tela cheia (F11 ou Alt+Enter alternam a qualquer momento)
##   volume_musica    0 a 10 (bus "Musica")
##   volume_efeitos   0 a 10 (bus "SFX": efeitos e sons de ambiente)
## A tela das opções é scripts/menu/tela_opcoes.gd (tela inicial e menu de pausa).

signal mudou

const ARQUIVO := "user://configuracoes.cfg"
const MAXIMO := 10

var tela_cheia := false
var volume_musica := 8
var volume_efeitos := 8
## Testes automáticos não mexem na janela nem gravam o arquivo do jogador.
var _teste := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_teste = "--autoteste" in OS.get_cmdline_user_args() or DisplayServer.get_name() == "headless"
	_carregar()
	aplicar()


func _input(evento: InputEvent) -> void:
	if not evento is InputEventKey or not evento.pressed or evento.echo:
		return
	var tecla := evento as InputEventKey
	if tecla.physical_keycode == KEY_F11 or (tecla.physical_keycode == KEY_ENTER and tecla.alt_pressed):
		get_viewport().set_input_as_handled()
		definir_tela_cheia(not tela_cheia)


func definir_tela_cheia(ligada: bool) -> void:
	tela_cheia = ligada
	_salvar_e_aplicar()


func definir_volume_musica(valor: int) -> void:
	volume_musica = clampi(valor, 0, MAXIMO)
	_salvar_e_aplicar()


func definir_volume_efeitos(valor: int) -> void:
	volume_efeitos = clampi(valor, 0, MAXIMO)
	_salvar_e_aplicar()


func aplicar() -> void:
	_volume_bus(&"Musica", volume_musica)
	_volume_bus(&"SFX", volume_efeitos)
	if _teste:
		return
	var modo := DisplayServer.WINDOW_MODE_FULLSCREEN if tela_cheia else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != modo:
		DisplayServer.window_set_mode(modo)


func _volume_bus(nome: StringName, valor: int) -> void:
	var bus := AudioServer.get_bus_index(nome)
	if bus < 0:
		return
	AudioServer.set_bus_mute(bus, valor <= 0)
	# Curva suave: o meio da barra já soa como "metade do volume"
	AudioServer.set_bus_volume_db(bus, linear_to_db(pow(valor / float(MAXIMO), 1.6)) if valor > 0 else -80.0)


func _salvar_e_aplicar() -> void:
	aplicar()
	mudou.emit()
	if _teste:
		return
	var cfg := ConfigFile.new()
	cfg.set_value("video", "tela_cheia", tela_cheia)
	cfg.set_value("audio", "volume_musica", volume_musica)
	cfg.set_value("audio", "volume_efeitos", volume_efeitos)
	cfg.save(ARQUIVO)


func _carregar() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(ARQUIVO) != OK:
		return
	tela_cheia = bool(cfg.get_value("video", "tela_cheia", tela_cheia))
	volume_musica = clampi(int(cfg.get_value("audio", "volume_musica", volume_musica)), 0, MAXIMO)
	volume_efeitos = clampi(int(cfg.get_value("audio", "volume_efeitos", volume_efeitos)), 0, MAXIMO)
