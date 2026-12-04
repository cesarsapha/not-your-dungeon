extends Node
## Autoload "Sons": toca os efeitos sonoros (audio/sfx/) e a trilha sonora (audio/musica/)
## de qualquer cena. Fica fora das cenas, então a música não corta quando a cena troca.
##
## Uso:  Sons.tocar("impacto")
##       Sons.tocar("passo")             -> sorteia entre passo_1.wav, passo_2.wav...
##       Sons.tocar_musica("combate")    -> troca de faixa com transição suave
##       Sons.parar_musica()
##       Sons.tocar_ambiente("ambiente_caverna")  -> som de fundo da sala (vento, gotas, tochas)
##
## Para trocar um som ou música, substitua o arquivo mantendo o nome.
## Os atuais são provisórios, gerados por ferramentas/gerar_sfx.py e gerar_musica.py.

const PASTA := "res://audio/sfx/"
const BUS := &"SFX"
## Quantos sons podem tocar ao mesmo tempo (o combo acerta vários inimigos de uma vez).
const CANAIS := 12

const PASTA_MUSICA := "res://audio/musica/"
const BUS_MUSICA := &"Musica"
## Volume normal da música: mais baixa que os efeitos, para não cobri-los.
const VOLUME_MUSICA := -8.0
const MUDO := -60.0

var _canais: Array[AudioStreamPlayer] = []
var _cache := {}   # nome -> Array[AudioStream] (variações)
## Sem placa de som (Godot --headless): não toca, para o jogo fechar limpo nos testes.
var _sem_som := DisplayServer.get_name() == "headless"

## Dois tocadores de música: um sai enquanto o outro entra (transição cruzada).
var _musica: Array[AudioStreamPlayer] = []
var _musica_atual := ""
var _transicao: Tween

## Som de fundo da sala (vento, gotas, tochas), em loop no bus de efeitos.
const VOLUME_AMBIENTE := -9.0
var _ambiente: Array[AudioStreamPlayer] = []
var _ambiente_atual := ""
var _transicao_ambiente: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in CANAIS:
		var p := AudioStreamPlayer.new()
		p.bus = BUS if AudioServer.get_bus_index(BUS) >= 0 else &"Master"
		add_child(p)
		_canais.append(p)
	for i in 2:
		var m := AudioStreamPlayer.new()
		m.bus = BUS_MUSICA if AudioServer.get_bus_index(BUS_MUSICA) >= 0 else &"Master"
		add_child(m)
		_musica.append(m)
		var a := AudioStreamPlayer.new()
		a.bus = BUS if AudioServer.get_bus_index(BUS) >= 0 else &"Master"
		add_child(a)
		_ambiente.append(a)


## Toca um efeito. `volume_db` negativo deixa mais baixo; `variacao` muda levemente o
## tom a cada vez (0.05 = ±5%), para golpes repetidos não soarem iguais.
## `tom` multiplica a altura (a "voz" dos diálogos usa um tom por personagem).
func tocar(nome: String, volume_db := 0.0, variacao := 0.05, tom := 1.0) -> void:
	if nome == "":
		return
	var opcoes := _carregar(nome)
	if opcoes.is_empty():
		push_warning("Sons: não achei %s%s.wav" % [PASTA, nome])
		return
	if _sem_som:
		return   # modo headless (testes automáticos): só confere se o arquivo existe
	var p := _canal_livre()
	p.stream = opcoes.pick_random()
	p.volume_db = volume_db
	p.pitch_scale = tom * randf_range(1.0 - variacao, 1.0 + variacao)
	p.play()


## Começa uma faixa de audio/musica/ (em loop). Se ela já está tocando, não reinicia.
## `transicao`: segundos de fade entre a faixa anterior e a nova.
func tocar_musica(nome: String, transicao := 1.0) -> void:
	if nome == _musica_atual:
		return
	var stream := _carregar_musica(nome)
	if stream == null:
		push_warning("Sons: não achei a música %s%s(.ogg/.wav)" % [PASTA_MUSICA, nome])
		return
	_musica_atual = nome
	if _sem_som:
		return
	var sai := _musica[0]
	var entra := _musica[1]
	_musica.reverse()
	entra.stream = stream
	entra.volume_db = MUDO
	entra.play()
	_fade(sai, entra, transicao)


## Troca o som de fundo da sala (audio/sfx/<nome>.wav, em loop). "" para silenciar.
func tocar_ambiente(nome: String, transicao := 1.5) -> void:
	if nome == _ambiente_atual:
		return
	_ambiente_atual = nome
	if _sem_som:
		if nome != "" and _carregar(nome).is_empty():
			push_warning("Sons: não achei o ambiente %s%s.wav" % [PASTA, nome])
		return
	var sai := _ambiente[0]
	var entra := _ambiente[1]
	_ambiente.reverse()
	if _transicao_ambiente and _transicao_ambiente.is_valid():
		_transicao_ambiente.kill()
	_transicao_ambiente = create_tween().set_parallel()
	if sai.playing:
		_transicao_ambiente.tween_property(sai, "volume_db", MUDO, transicao)
	var opcoes := _carregar(nome) if nome != "" else []
	if not opcoes.is_empty():
		var stream: AudioStream = opcoes[0]
		if stream is AudioStreamWAV and stream.loop_mode == AudioStreamWAV.LOOP_DISABLED:
			stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
			stream.loop_begin = 0
			stream.loop_end = int(stream.get_length() * stream.mix_rate)
		entra.stream = stream
		entra.volume_db = MUDO
		entra.play()
		_transicao_ambiente.tween_property(entra, "volume_db", VOLUME_AMBIENTE, transicao)
	_transicao_ambiente.chain().tween_callback(sai.stop)


## Nome da faixa tocando agora ("" se nenhuma). A loja usa para voltar à música da sala.
func musica_atual() -> String:
	return _musica_atual


## Para a música com um fade (0 = corta na hora).
func parar_musica(transicao := 1.0) -> void:
	_musica_atual = ""
	if _sem_som:
		return
	_fade(_musica[1], null, transicao)


func _fade(sai: AudioStreamPlayer, entra: AudioStreamPlayer, duracao: float) -> void:
	if _transicao and _transicao.is_valid():
		_transicao.kill()
	duracao = maxf(duracao, 0.01)
	_transicao = create_tween().set_parallel()
	if sai.playing:
		_transicao.tween_property(sai, "volume_db", MUDO, duracao).set_ease(Tween.EASE_IN)
	if entra:
		_transicao.tween_property(entra, "volume_db", VOLUME_MUSICA, duracao).set_ease(Tween.EASE_OUT)
	_transicao.chain().tween_callback(sai.stop)


func _carregar_musica(nome: String) -> AudioStream:
	for ext: String in [".ogg", ".wav"]:
		var caminho := PASTA_MUSICA + nome + ext
		if ResourceLoader.exists(caminho):
			var stream: AudioStream = load(caminho)
			# garante o loop mesmo se a importação não marcou
			if stream is AudioStreamWAV and stream.loop_mode == AudioStreamWAV.LOOP_DISABLED:
				stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
				stream.loop_begin = 0
				stream.loop_end = int(stream.get_length() * stream.mix_rate)
			elif stream is AudioStreamOggVorbis:
				stream.loop = true
			return stream
	return null


## Ao fechar o jogo, solta os sons que ainda tocam (evita aviso de recurso vazado).
func _exit_tree() -> void:
	for p in _canais + _musica + _ambiente:
		p.stop()
		p.stream = null
	_cache.clear()


func _carregar(nome: String) -> Array:
	if _cache.has(nome):
		return _cache[nome]
	var lista := []
	var caminho := PASTA + nome + ".wav"
	if ResourceLoader.exists(caminho):
		lista.append(load(caminho))
	else:
		var i := 1
		while ResourceLoader.exists("%s%s_%d.wav" % [PASTA, nome, i]):
			lista.append(load("%s%s_%d.wav" % [PASTA, nome, i]))
			i += 1
	_cache[nome] = lista
	return lista


## Um canal parado; se todos estiverem ocupados, reaproveita o que tocou há mais tempo.
func _canal_livre() -> AudioStreamPlayer:
	for p in _canais:
		if not p.playing:
			_canais.erase(p)
			_canais.append(p)
			return p
	var p: AudioStreamPlayer = _canais.pop_front()
	_canais.append(p)
	return p
