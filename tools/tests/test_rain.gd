extends "res://tools/tests/test_base.gd"
## A chuva (gotas e respingos): força por fase, mistura entre fases, nada no resgate e na cena final, para na pausa e na
## loja, volta certa depois de morrer, uma chamada de desenho por parte, área do tamanho da tela em volta do soldado,
## fim aos 20+10 s da fase 7 e sem MSAA na RX 400/500. Chão molhado junto com a força; os três áudios do dono (moderada,
## forte e parando) na camada certa, sincronizados com a força, em volume baixo-médio e parados com o jogo.
## Rodar com: --fixed-fps 60

const FORCE: Array[float] = [0.0, 0.0, 0.5, 0.5, 0.5, 0.8, 1.0]

var main: Node
var p: Player
var light: ArenaLighting
var rain: Node3D
const LAYERS: Array[String] = ["Moderate", "Heavy", "Stopping"]
const FILES := {"Moderate": "rain_moderate_1", "Heavy": "rain_heavy_1", "Stopping": "rain_stopping_1"}

var _msaa_seen := false # o MSAA ligou com a placa que não pode
var _sample := {} # nome da camada -> {"x", "top", "peak", "rms"} do arquivo, sem volume

func _frames(n: int) -> void:
	for i in n:
		p.health = p.max_health
		await process_frame
		if GraphicsSettings.msaa_broken and root.msaa_3d != Viewport.MSAA_DISABLED:
			_msaa_seen = true

func _seconds(s: float) -> void:
	await _frames(roundi(s * 60.0))

func _new_main() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	main.best_path = "user://teste_chuva.txt" # nunca o recorde de verdade
	root.add_child(main)
	p = main.player
	light = main.arena.lighting
	rain = light.get_node_or_null("Rain")
	await _frames(5)

func _clear() -> void:
	main.pending = 0
	for z in get_nodes_in_group("zombies"):
		z.remove_from_group("zombies")
		z.queue_free()

func _part(n: String) -> MultiMeshInstance3D:
	return rain.get_node(n) as MultiMeshInstance3D

func _shown(n: String) -> int:
	var m := _part(n)
	return m.multimesh.visible_instance_count if m.is_visible_in_tree() else 0

## Força e desenho batem: com 0, nada na tela.
func _check_force(v: float, when: String) -> void:
	check(absf(rain.strength - v) < 0.001, "%s: força %.2f (esperava %.2f)" % [when, rain.strength, v])
	if v == 0.0:
		check(not rain.visible and _shown("Drops") == 0 and _shown("Splashes") == 0, "%s: nada desenhado" % when)
	else:
		check(rain.visible and _shown("Drops") > 0 and _shown("Splashes") > 0, "%s: gotas e respingos na tela" % when)
	_check_ground(when)
	_check_sound(v, when)

## A camada certa para a força (fora do sumiço da fase 7): moderada até 0,5, forte de 0,8 em diante, as duas na
## passagem e nada sem chuva; o volume de cada uma é o da curva.
func _check_sound(v: float, when: String) -> void:
	if _player("Moderate") == null or _player("Heavy") == null or _player("Stopping") == null:
		check(false, "%s: a chuva tem um tocador para cada som" % when)
		return
	var want: Array[String] = []
	if v > 0.0 and v < 0.8:
		want.append("Moderate")
	if v > 0.5:
		want.append("Heavy")
	_check_layers(want, when)
	if v > 0.0:
		var g := RainSound.gains(rain.strength)
		for n in want:
			var db := linear_to_db(g.x if n == "Moderate" else g.y)
			check(absf(_player(n).volume_db - db) < 0.01, "%s: %s a %.1f dB (esperava %.1f)" % [when, n, _player(n).volume_db, db])

func _player(n: String) -> AudioStreamPlayer:
	return rain.get_node_or_null("Sound/" + n) as AudioStreamPlayer

## Tocando ou guardado pela pausa (na loja e no Esc o Godot diz que não está tocando).
func _on(s: AudioStreamPlayer) -> bool:
	return s.playing or s.stream_paused

## Toca quem está na lista, e só.
func _check_layers(want: Array[String], when: String) -> void:
	for n in LAYERS:
		var s := _player(n)
		if s != null:
			check(_on(s) == want.has(n), "%s: %s %s" % [when, n, "toca" if want.has(n) else "calada"])

## O chão molha e seca junto com a força.
func _check_ground(when: String) -> void:
	var wet = main.arena.ground.material.get_shader_parameter("wet")
	var want := ArenaGround.wetness(rain.strength)
	check(wet != null and absf(float(wet) - want) < 0.001, "%s: chão com %s de molhado (esperava %.2f)" % [when, str(wet), want])

func _initialize() -> void:
	await process_frame
	for i in DayCycle.HOURS.size():
		check(DayCycle.HOURS[i].get("rain", -1.0) == FORCE[i], "tabela, fase %d: chuva %s" % [i + 1, str(DayCycle.HOURS[i].get("rain"))])
	await _new_main()
	check(rain != null, "a arena cria a chuva")
	if rain == null:
		finish()
		return
	_test_parts()
	_test_wet()
	_test_sound()
	_test_volumes()
	_test_phases()
	_test_amounts()
	await _test_blend()
	await _test_crossfade()
	await _test_pause_and_shop()
	await _test_bosses()
	await _test_rescue()
	await _test_area()
	await _test_dawn()
	await _test_rx580()
	await _test_silences()
	await _test_drain_level()
	await _test_death()
	finish()

func _test_parts() -> void:
	var parts := rain.find_children("*", "GeometryInstance3D", true, false)
	check(parts.size() == 2, "duas partes desenhadas (%d)" % parts.size())
	for n in ["Drops", "Splashes"]:
		var m := _part(n)
		check(m.multimesh.mesh.get_surface_count() == 1, "%s: uma chamada de desenho" % n)
		check(m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "%s: sem sombra" % n)

## Seco sem chuva, molhado já na chuva moderada, sempre mais quanto mais forte; sem reflexo de tela.
func _test_wet() -> void:
	check(ArenaGround.wetness(0.0) == 0.0 and is_equal_approx(ArenaGround.wetness(1.0), 1.0), "seco com 0, encharcado com 1")
	check(ArenaGround.wetness(0.5) > 0.5, "na chuva moderada o chão já está molhado (%.2f)" % ArenaGround.wetness(0.5))
	var last := 0.0
	for i in range(1, 11):
		var w := ArenaGround.wetness(i / 10.0)
		check(w > last, "mais força, mais molhado (%.1f)" % (i / 10.0))
		last = w
	var code: String = main.arena.ground.material.shader.code
	for bad in ["SCREEN_TEXTURE", "DEPTH_TEXTURE", "hint_screen", "hint_depth"]:
		check(not code.contains(bad), "o chão não usa %s" % bad)

func _mix(path_or_stream, seconds := 0.0) -> PackedFloat32Array:
	var stream: AudioStream = load(path_or_stream) if path_or_stream is String else path_or_stream
	var pb := stream.instantiate_playback()
	pb.start()
	var long := seconds if seconds > 0.0 else stream.get_length()
	var out := PackedFloat32Array()
	for v in pb.mix_audio(1.0, int(long * AudioServer.get_mix_rate())):
		out.append(v.x)
	return out

## A força (RMS, em dB) da janela de 50 ms mais forte e a da mais fraca, e o pico.
func _levels(x: PackedFloat32Array) -> Dictionary:
	var w := int(0.05 * AudioServer.get_mix_rate())
	var top := 0.0
	var low := INF
	var peak := 0.0
	for start in range(0, x.size() - w + 1, w / 2):
		var sum := 0.0
		for i in range(start, start + w):
			sum += x[i] * x[i]
			peak = maxf(peak, absf(x[i]))
		top = maxf(top, sum / w)
		low = minf(low, sum / w)
	return {"top": linear_to_db(sqrt(top)), "low": linear_to_db(sqrt(low)), "peak": linear_to_db(peak)}

## O mais baixo (ou o mais alto) entre as variações de um som, já com o volume com que o jogo o toca.
func _game_sound(prefix: String, volume_db: float, loudest: bool) -> Dictionary:
	var out := {}
	for f in ResourceLoader.list_directory("res://assets/sounds"):
		if f.begins_with(prefix + "_") and f.ends_with(".ogg"):
			var l := _levels(_mix("res://assets/sounds/" + f))
			for k in ["top", "peak"]:
				var v: float = l[k] + volume_db
				if not out.has(k) or (v > out[k]) == loudest:
					out[k] = v
	return out

## Os três arquivos: tamanho, laço sem emenda nas amostras (moderada e forte) e a "parando" sem laço.
func _test_sound() -> void:
	var rate := AudioServer.get_mix_rate()
	var bytes := 0
	for n in LAYERS:
		var path := "res://assets/sounds/%s.ogg" % FILES[n]
		check(ResourceLoader.exists(path), "existe %s" % path)
		if not ResourceLoader.exists(path):
			continue
		bytes += FileAccess.get_file_as_bytes(path).size()
		var player := _player(n)
		var stream := load(path) as AudioStreamOggVorbis
		check(player != null and player.stream == stream, "%s toca o áudio do dono" % n)
		var loops: bool = n != "Stopping"
		check(stream.loop == loops, "%s: laço %s" % [n, "ligado" if loops else "desligado"])
		var secs := stream.get_length()
		check(secs >= (25.0 if loops else 16.0), "%s: %.1f s de som" % [n, secs])
		var x := _mix(stream, secs * (2.0 if loops else 1.0))
		var levels := _levels(x)
		var sum := 0.0
		for v in x:
			sum += v * v
		levels["rms"] = linear_to_db(sqrt(sum / x.size()))
		levels["x"] = x
		_sample[n] = levels
		var mean := 0.0
		for v in x:
			mean += v
		check(absf(mean / x.size()) < 0.001, "%s: sem deslocamento fixo (%.5f)" % [n, mean / x.size()])
		check(levels["peak"] < -0.5, "%s: sem estouro (pico %.1f dB)" % [n, levels["peak"]])
		check(_rms(x, 0, int(0.3 * rate)) > levels["rms"] - 8.0, "%s: sem silêncio no começo" % n)
		if not loops:
			continue
		# a emenda: o salto do fim para o começo é como os outros, a força não muda e a segunda volta é igual
		var lap := roundi(secs * rate)
		var steps: Array[float] = []
		for i in range(0, lap - 1):
			steps.append(absf(x[i + 1] - x[i]))
		steps.sort()
		var usual: float = steps[int(steps.size() * 0.99)]
		var seam := 0.0
		for i in range(lap - 4, lap + 4):
			seam = maxf(seam, absf(x[i + 1] - x[i]))
		check(seam <= usual * 1.5, "%s: a emenda não estala (salto %.4f; 99%% dos saltos até %.4f)" % [n, seam, usual])
		var w := int(0.25 * rate)
		var apart_db := _rms(x, lap, w) - _rms(x, lap - w, w)
		check(absf(apart_db) < 3.0, "%s: mesma força dos dois lados da emenda (%.1f dB)" % [n, apart_db])
		var apart := 0.0
		for i in range(int(rate), mini(x.size() - lap, lap) - 1, 7):
			apart = maxf(apart, absf(x[i + lap] - x[i]))
		check(apart < 0.02, "%s: a segunda volta é igual à primeira (diferença %.4f)" % [n, apart])
		print("%s: %.1f s, emenda %.4f (99%% %.4f), %.1f dB nos dois lados" % [n, secs, seam, usual, apart_db])
	check(bytes < 2 * 1024 * 1024, "os três juntos até 2 MB (%d KB)" % (bytes / 1024))

func _rms(x: PackedFloat32Array, from: int, count: int) -> float:
	var sum := 0.0
	for i in range(from, from + count):
		sum += x[i] * x[i]
	return linear_to_db(sqrt(sum / count))

## A força (dB) de cada terço de oitava, de 125 Hz a 10 kHz, em janelas de 50 ms: a mais forte (`loudest`) ou a do
## meio. É assim que o ouvido separa um som do outro.
func _thirds(x: PackedFloat32Array, loudest: bool) -> PackedFloat32Array:
	var rate := AudioServer.get_mix_rate()
	var w := int(0.05 * rate)
	var out := PackedFloat32Array()
	for band in 20:
		var f := 125.0 * pow(2.0, band / 3.0)
		var a := sin(TAU * f / rate) / (2.0 * 4.32) # passa-faixa de um terço de oitava
		var c := -2.0 * cos(TAU * f / rate)
		var x1 := 0.0
		var x2 := 0.0
		var y1 := 0.0
		var y2 := 0.0
		var sum := 0.0
		var quarters: Array[float] = [] # a janela anda de um quarto em um quarto: pega o estalo do passo
		for i in maxi(x.size(), w):
			var v := x[i] if i < x.size() else 0.0
			var y := (a * (v - x2) - c * y1 - (1.0 - a) * y2) / (1.0 + a)
			x2 = x1
			x1 = v
			y2 = y1
			y1 = y
			sum += y * y
			if i % (w / 4) == w / 4 - 1:
				quarters.append(sum)
				sum = 0.0
		var windows: Array[float] = []
		for i in quarters.size() - 3:
			windows.append((quarters[i] + quarters[i + 1] + quarters[i + 2] + quarters[i + 3]) / w)
		windows.sort()
		out.append(10.0 * log(windows[-1 if loudest else windows.size() / 2] + 1e-20) / log(10.0))
	return out

## Volume baixo-médio, com as mesmas medidas do jogo: moderada perto de -44 dB, forte perto de -40 dB, abaixo da M4
## (15 dB) e dos gemidos (8 dB), e o passo mais fraco ainda aparece na chuva forte.
func _test_volumes() -> void:
	if _sample.size() < 3:
		return
	var moderate: float = _sample["Moderate"]["top"] + linear_to_db(RainSound.gains(0.5).x)
	var strong: float = _sample["Heavy"]["top"] + linear_to_db(RainSound.gains(0.8).y)
	var full: float = _sample["Heavy"]["top"] + linear_to_db(RainSound.gains(1.0).y)
	var peak: float = maxf(_sample["Moderate"]["peak"] + RainSound.MODERATE_DB, _sample["Heavy"]["peak"] + RainSound.HEAVY_FULL_DB)
	var m4 := _game_sound("rifle", Weapons.TABLE["rifle"]["volume"], false)
	var groan := _game_sound("groan", -14.0, false) # o volume do gemido em zombie.gd
	print("chuva: moderada %.1f dB, forte %.1f (fase 6) e %.1f (7), pico %.1f | M4 %.1f (pico %.1f) | gemido %.1f"
			% [moderate, strong, full, peak, m4["top"], m4["peak"], groan["top"]])
	check(absf(moderate + 44.0) <= 1.5, "moderada perto de -44 dB (%.1f)" % moderate)
	check(absf(strong + 40.5) <= 1.5 and absf(full + 40.0) <= 1.5, "forte perto de -40 dB (%.1f e %.1f)" % [strong, full])
	check(full <= m4["top"] - 15.0 and peak <= m4["peak"] - 15.0, "pelo menos 15 dB abaixo do tiro da M4")
	check(full <= groan["top"] - 8.0, "pelo menos 8 dB abaixo do gemido mais fraco")
	# o passo mais fraco, na faixa em que ele mais aparece, contra a chuva forte na mesma faixa
	var noise := _thirds((_sample["Heavy"]["x"] as PackedFloat32Array).slice(0, int(4.0 * AudioServer.get_mix_rate())), false)
	var worst := INF
	for f in ResourceLoader.list_directory("res://assets/sounds"):
		if f.begins_with("step_") and f.ends_with(".ogg"):
			var step := _thirds(_mix("res://assets/sounds/" + f), true)
			var best := -INF
			for i in step.size():
				best = maxf(best, step[i] + Player.STEP_WALK_DB - noise[i] - RainSound.HEAVY_FULL_DB)
			worst = minf(worst, best)
	print("passo mais fraco sobre a chuva forte, na melhor faixa: %.1f dB" % worst)
	check(worst >= 2.0, "o passo mais fraco continua a ser ouvido na chuva forte (%.1f dB por cima)" % worst)

## A força somada das camadas que estão tocando (fontes independentes: somam em potência). `at` é o instante do sumiço:
## a "parando" não tem laço e cai ao longo do arquivo, então vale o trecho que está tocando, não a média dele.
func _heard_db(at := -1.0) -> float:
	var sum := 0.0
	for n in LAYERS:
		var s := _player(n)
		if s != null and _on(s) and _sample.has(n):
			var db: float = _sample[n]["rms"]
			if n == "Stopping" and at >= 0.0:
				db = _rms(_sample[n]["x"], _window(at), int(AudioServer.get_mix_rate()))
			sum += pow(10.0, (db + s.volume_db) / 10.0)
	return 10.0 * log(sum) / log(10.0) if sum > 0.0 else -200.0

## Começo da janela de 1 s em volta do instante `at` da "parando".
func _window(at: float) -> int:
	var rate := int(AudioServer.get_mix_rate())
	return clampi(int((at - 0.5) * rate), 0, (_sample["Stopping"]["x"] as PackedFloat32Array).size() - rate)

## O sumiço inteiro, segundo a segundo, com o que de fato toca: o trecho do arquivo daquele instante no volume daquele
## instante. O som enfraquece junto com as gotas (desce o tempo todo), e o gotejar da "parando" é o que sobra.
func _test_drain_level() -> void:
	if _sample.size() < 3:
		return
	main.start_phase(7)
	_clear()
	await _frames(5)
	var full := _heard_db()
	var sound := rain.get_node("Sound") as RainSound
	var stopping := _player("Stopping")
	main._rain_t = main.RAIN_HOLD_TIME - 0.01
	var rate := int(AudioServer.get_mix_rate())
	var heard: Array[float] = []
	var top := -200.0 # só a "parando", janela de 50 ms mais forte
	var peak := -200.0 # e o estalo de pingo mais alto, no volume daquele instante
	var line := "sumiço (cheia %.1f):" % full
	for second in range(1, 16):
		await _seconds(1.0)
		var at: float = sound._drain_t
		heard.append(_heard_db(at))
		line += " %d=%.1f" % [second, heard[-1]]
		if _on(stopping):
			var part := (_sample["Stopping"]["x"] as PackedFloat32Array).slice(_window(at), _window(at) + rate)
			var levels := _levels(part)
			top = maxf(top, levels["top"] + stopping.volume_db)
			peak = maxf(peak, levels["peak"] + stopping.volume_db)
	print(line)
	print("parando no jogo: janela de 50 ms até %.1f dB, pico %.1f dB" % [top, peak])
	var rise := 0.0
	var before := full
	for i in 10: # enquanto há gotas
		rise = maxf(rise, heard[i] - before)
		before = heard[i]
	check(rise <= 0.5, "parando de cair, o som só desce (maior subida %.1f dB)" % rise)
	var shot := _game_sound("rifle", Weapons.TABLE["rifle"]["volume"], false)
	var m4: float = shot["top"]
	check(peak <= shot["peak"] - 15.0, "nenhum pingo estala perto do tiro (pico %.1f dB)" % peak)
	var groan: float = _game_sound("groan", -14.0, false)["top"]
	check(top <= m4 - 15.0 and top <= groan - 8.0, "os pingos ficam bem abaixo do tiro e do gemido (%.1f dB)" % top)
	var moderate: float = _sample["Moderate"]["rms"] + linear_to_db(RainSound.gains(0.5).x)
	# com as gotas sumindo da tela, o som já está abaixo da moderada das fases 3 a 5
	check(heard[3] <= full - 2.0 and heard[6] <= moderate - 1.5 and heard[9] <= moderate - 4.0,
			"enfraquece junto com as gotas (4 s %.1f, 7 s %.1f, 10 s %.1f; moderada %.1f dB)" % [heard[3], heard[6], heard[9], moderate])
	check(heard[9] >= full - 10.0, "sem gotas, o gotejar ainda se ouve (%.1f dB)" % heard[9])
	check(heard[12] >= full - 18.0 and heard[14] <= heard[9] - 10.0,
			"e se apaga aos poucos (13 s %.1f, 15 s %.1f dB)" % [heard[12], heard[14]])
	await _seconds(2.0)
	_check_layers([], "depois do gotejar")
	var done: float = sound._drain_t
	await _seconds(2.0)
	check(sound._drain_t == done, "acabado o gotejar, o som não faz mais conta (%.2f para %.2f s)" % [done, sound._drain_t])

## Da fase 5 para a 6, na mesma transição das gotas: a forte entra enquanto a moderada sai, sem buraco nem pulo.
func _test_crossfade() -> void:
	main.start_at_shop(6)
	for i in 600:
		if main.shop_open:
			break
		await _frames(1)
	var from := _heard_db()
	main.close_shop()
	var low := INF
	var jump := 0.0
	var before := from
	var both := 0
	for i in roundi(Campaign.BREAK_TIME * 60.0) + 30:
		await _frames(1)
		var now := _heard_db()
		low = minf(low, now)
		jump = maxf(jump, absf(now - before))
		before = now
		if _player("Moderate") != null and _on(_player("Moderate")) and _on(_player("Heavy")):
			both += 1
	print("virada 5 -> 6: de %.1f a %.1f dB, fundo %.1f, maior passo %.3f dB, %d quadros com as duas" % [from, before, low, jump, both])
	check(both > 60, "as duas tocam juntas na passagem (%d quadros)" % both)
	check(low >= minf(from, before) - 2.0, "sem buraco maior que 2 dB (fundo %.1f)" % low)
	check(jump < 0.3, "sem pulo de volume (%.3f dB num quadro)" % jump)
	_check_force(0.8, "depois da virada")
	_clear()

## Esc e loja calam a chuva; ao voltar ela segue.
func _check_quiet(when: String, quiet: bool) -> void:
	var playing := 0
	for n in LAYERS:
		var s := _player(n)
		if s != null and _on(s):
			playing += 1
			check(s.stream_paused == quiet, "%s: %s %s" % [when, n, "parado" if quiet else "tocando"])
	check(playing > 0 or quiet, "%s: sem perder o som" % when)

func _test_phases() -> void:
	for n in range(1, 8):
		main.start_phase(n)
		_check_force(FORCE[n - 1], "fase %d" % n)

func _test_amounts() -> void:
	main.start_phase(3)
	var moderate := _shown("Drops")
	main.start_phase(6)
	var strong := _shown("Drops")
	main.start_phase(7)
	var top := _shown("Drops")
	check(moderate < strong and strong < top, "mais gotas quanto mais forte (%d, %d, %d)" % [moderate, strong, top])
	GraphicsSettings.apply(GraphicsSettings.Quality.BAIXA, root, light, p.flashlight)
	check(_shown("Drops") < top and _shown("Drops") > 0, "o DESEMPENHO usa menos gotas (%d de %d)" % [_shown("Drops"), top])
	GraphicsSettings.apply(GraphicsSettings.Quality.ALTA, root, light, p.flashlight)
	check(_shown("Drops") == top, "de volta à ALTA, todas")

## Na contagem entre fases a chuva entra aos poucos, sem salto.
func _test_blend() -> void:
	main.start_at_shop(3)
	_check_force(0.0, "loja antes da fase 3")
	for i in 600:
		if main.shop_open:
			break
		await _frames(1)
	main.close_shop()
	await _frames(180)
	check(rain.strength > 0.05 and rain.strength < 0.45, "no meio da contagem, chuva entrando (%.2f)" % rain.strength)
	var before: float = rain.strength
	var jump := 0.0
	for i in 200:
		await _frames(1)
		jump = maxf(jump, absf(rain.strength - before))
		before = rain.strength
	check(jump < 0.01, "sem salto (%.4f por quadro)" % jump)
	_check_force(0.5, "fim da contagem")
	_clear()

func _test_pause_and_shop() -> void:
	main.start_phase(3)
	await _frames(10)
	var t: float = rain.clock
	await _frames(10)
	check(rain.clock > t, "o relógio das gotas anda")
	paused = true
	t = rain.clock
	await _frames(30)
	check(rain.clock == t, "o Esc para as gotas")
	_check_quiet("no Esc", true)
	paused = false
	await _frames(2)
	_check_quiet("depois do Esc", false)
	_clear()
	main.open_shop()
	t = rain.clock
	await _frames(30)
	check(rain.clock == t, "a loja para as gotas")
	_check_quiet("na loja", true)
	main.close_shop()
	await _frames(5)
	_check_quiet("depois da loja", false)
	# trocar de fase com o jogo parado não solta o som
	paused = true
	main.start_phase(1)
	main.start_phase(6)
	await _frames(3)
	_check_quiet("fase trocada com o jogo parado", true)
	paused = false
	await _frames(2)
	_check_quiet("e toca quando o jogo volta", false)
	_clear()

func _test_bosses() -> void:
	for n in [3, 6]:
		main.start_boss_test(n)
		await _frames(30)
		_check_force(FORCE[n - 1], "chefe da fase %d" % n)
		_clear()

func _test_rescue() -> void:
	main.start_phase(7)
	_check_force(1.0, "fase 7")
	main.start_rescue_test(0)
	_check_force(0.0, "atalho direto no resgate")
	_clear()
	await _frames(200)
	_check_force(0.0, "resgate")
	check(DayCycle.hour(7)["rain"] == 1.0, "a tabela do DayCycle não foi mexida")
	main.start_ending()
	await _frames(120)
	_check_force(0.0, "cena final")
	main.start_phase(6)
	_check_force(0.8, "recomeçar depois do resgate")

## O chão que a tela mostra (os quatro cantos levados até o chão).
func _seen_ground() -> Rect2:
	var cam: Camera3D = main.cam
	var size := Vector2(root.size)
	var area := Rect2()
	var first := true
	for c in [Vector2.ZERO, Vector2(size.x, 0), Vector2(0, size.y), size]:
		var o := cam.project_ray_origin(c)
		var d := cam.project_ray_normal(c)
		var g := o - d * (o.y / d.y)
		var at := Vector2(g.x, g.z)
		area = Rect2(at, Vector2.ZERO) if first else area.expand(at)
		first = false
	return area

func _rain_area() -> Rect2:
	var mat := (_part("Drops").multimesh.mesh as PrimitiveMesh).material as ShaderMaterial
	var center: Vector2 = mat.get_shader_parameter("center")
	var box: Vector3 = mat.get_shader_parameter("box")
	return Rect2(center - Vector2(box.x, box.z) / 2.0, Vector2(box.x, box.z))

## Só há chuva no pedaço que a câmera mostra, com folga pequena, andando com o soldado.
func _check_area(when: String) -> void:
	var seen := _seen_ground()
	var area := _rain_area()
	check(area.encloses(seen.grow(0.5)), "%s: a chuva cobre a tela com folga (tela %s, chuva %s)" % [when, seen, area])
	check(area.size.x <= seen.size.x + 4.0 and area.size.y <= seen.size.y + 4.0,
			"%s: a folga é pequena (tela %s, chuva %s)" % [when, seen.size, area.size])

func _test_area() -> void:
	var before := root.size
	root.size = Vector2i(1600, 900)
	main.start_phase(7)
	_clear()
	check(_part("Drops").multimesh.instance_count <= 2000, "limite de gotas (%d)" % _part("Drops").multimesh.instance_count)
	check(_part("Splashes").multimesh.instance_count <= 800, "limite de respingos (%d)" % _part("Splashes").multimesh.instance_count)
	p.global_position = Vector3(0, 0, 6)
	await _seconds(2.0)
	_check_area("parado")
	var at := _rain_area().get_center()
	p.global_position = Vector3(-18, 0, -12)
	await _frames(3) # a câmera ainda está a caminho
	_check_area("a câmera correndo atrás")
	await _seconds(2.0)
	_check_area("em outro canto")
	var moved := _rain_area().get_center() - at
	check(moved.distance_to(Vector2(-18, -18)) < 2.0, "a chuva acompanha o soldado (andou %s)" % moved)
	p.global_position = Vector3(26, 0, 26)
	await _seconds(2.0)
	_check_area("no canto da arena")
	root.size = Vector2i(2100, 900) # tela mais larga que 16:9
	await _seconds(1.0)
	_check_area("tela larga")
	root.size = before
	p.global_position = Vector3(0, 0, 6)

## Fase 7: forte por 20 s de luta, some em mais 10 s.
func _test_dawn() -> void:
	main.start_at_shop(7)
	for i in 600:
		if main.shop_open:
			break
		await _frames(1)
	main.close_shop()
	_clear()
	await _seconds(Campaign.BREAK_TIME + 19.0) # a contagem não entra nos 20 s
	_check_force(1.0, "fase 7, 19 s de luta")
	await _seconds(6.0)
	check(rain.strength > 0.1 and rain.strength < 0.9, "aos 25 s, enfraquecendo (%.2f)" % rain.strength)
	await _seconds(5.5)
	_check_drops_gone("aos 30 s")
	_check_layers(["Stopping"], "aos 30 s só o gotejar")
	await _seconds(6.5)
	_check_force(0.0, "aos 37 s, silêncio")
	await _seconds(2.0)
	_check_force(0.0, "o resto da fase 7")
	main.start_rescue_test(0)
	_clear()
	await _seconds(3.0)
	_check_force(0.0, "resgate depois de parar")
	main.start_ending()
	await _seconds(2.0)
	_check_force(0.0, "cena final depois de parar")
	# a pausa não conta
	main.start_phase(7)
	_clear()
	await _seconds(10.0)
	paused = true
	await _seconds(25.0)
	paused = false
	await _seconds(9.0)
	_check_force(1.0, "19 s de jogo, com 25 s de pausa no meio")
	await _seconds(12.0)
	_check_drops_gone("31 s de jogo")
	# recomeçar a fase conta de novo, mesmo no meio do sumiço
	main.start_phase(7)
	_clear()
	await _seconds(25.0)
	main.start_phase(7)
	_clear()
	_check_force(1.0, "fase 7 de novo")
	await _seconds(19.0)
	_check_force(1.0, "e conta os 20 s outra vez")
	await _seconds(6.0)
	main.start_phase(6)
	_clear()
	await _seconds(12.0)
	_check_force(0.8, "trocar de fase no meio do sumiço")
	# morto, a conta para
	main.start_phase(7)
	_clear()
	await _seconds(10.0)
	p.dead = true
	await _seconds(25.0)
	_check_force(1.0, "morto, a conta para")
	p.dead = false

## A chuva já parou de cair (o gotejar ainda pode estar soando).
func _check_drops_gone(when: String) -> void:
	check(rain.strength == 0.0 and not rain.visible and _shown("Drops") == 0, "%s: sem gotas" % when)

## No sumiço: a forte cai com as gotas, a "parando" cresce por baixo; pausa, morte, cena final e fase nova calam.
func _test_silences() -> void:
	main.start_phase(7)
	_clear()
	main._rain_t = main.RAIN_HOLD_TIME - 0.5
	await _seconds(1.0)
	var heavy := _player("Heavy")
	var stopping := _player("Stopping")
	if heavy == null or stopping == null:
		return
	var loud: float = heavy.volume_db
	await _seconds(4.0)
	_check_layers(["Heavy", "Stopping"], "no meio do sumiço")
	check(heavy.volume_db < loud - 2.0, "a forte cai (%.1f para %.1f dB)" % [loud, heavy.volume_db])
	var soft: float = stopping.volume_db
	await _seconds(3.0)
	check(stopping.volume_db > soft, "a parando cresce (%.1f para %.1f dB)" % [soft, stopping.volume_db])
	paused = true
	await _frames(20)
	_check_quiet("Esc no sumiço", true)
	paused = false
	await _frames(2)
	_check_quiet("volta do Esc no sumiço", false)
	await _seconds(4.0) # ~11,5 s de sumiço: só o gotejar, já se apagando
	_check_layers(["Stopping"], "só o gotejar")
	soft = stopping.volume_db
	await _seconds(2.0)
	check(stopping.volume_db < soft - 2.0, "o gotejar se apaga (%.1f para %.1f dB)" % [soft, stopping.volume_db])
	main.start_rescue_test(0)
	_clear()
	await _frames(2)
	_check_layers([], "resgate no meio do gotejar")
	main.start_ending()
	await _frames(30)
	_check_layers([], "cena final")
	# morte cala
	main.start_phase(6)
	_clear()
	await _frames(5)
	main._on_player_died()
	await _seconds(1.5)
	_check_layers([], "morto")
	main.start_phase(6)
	_clear()
	await _frames(2)
	_check_force(0.8, "fase nova depois de morto")

## RX 400/500: com chuva, nunca MSAA.
func _test_rx580() -> void:
	GraphicsSettings.msaa_broken = true
	for q in [GraphicsSettings.Quality.ALTA, GraphicsSettings.Quality.BAIXA]:
		GraphicsSettings.apply(q, root, light, p.flashlight)
		for n in range(3, 8):
			main.start_phase(n)
			_clear()
			await _frames(5)
		main.start_at_shop(6)
		for i in 600:
			if main.shop_open:
				break
			await _frames(1)
		main.close_shop()
		_clear()
		await _seconds(Campaign.BREAK_TIME + 1.0)
		main.start_phase(7)
		_clear()
		await _seconds(31.0)
		paused = true
		await _frames(10)
		paused = false
		main.start_phase(5)
		_clear()
		p.dead = true
		await _frames(30)
		p.dead = false
		check(not _msaa_seen and root.msaa_3d == Viewport.MSAA_DISABLED, "RX 580, qualidade %d: MSAA nunca ligou" % q)
	GraphicsSettings.msaa_broken = false
	GraphicsSettings.apply(GraphicsSettings.Quality.ALTA, root, light, p.flashlight)

## Morrer e apertar Enter: a cena nova está na loja com a hora da fase anterior; ao fechar, a chuva da fase certa.
func _test_death() -> void:
	main.start_phase(6)
	Checkpoint.save(6, main)
	current_scene = main
	var old := main
	var redirect := func(n: Node) -> void:
		if n.scene_file_path == "res://scenes/main.tscn":
			n.best_path = "user://teste_chuva.txt"
	node_added.connect(redirect)
	p.take_damage(1.0e9)
	for i in 90: # a chuva se cala em 1 s
		await process_frame
	_check_layers([], "morto de verdade")
	for i in 3:
		await process_frame
	Input.action_press("restart")
	await process_frame
	await process_frame
	Input.action_release("restart")
	for i in 20:
		await process_frame
	node_added.disconnect(redirect)
	check(not is_instance_valid(old) and current_scene != null, "Enter recomeça")
	if current_scene == null:
		return
	main = current_scene
	p = main.player
	light = main.arena.lighting
	rain = light.get_node("Rain")
	var phase: int = main.campaign.phase
	_check_force(FORCE[phase - 2], "depois de morrer, na loja antes da fase %d" % phase)
	for i in 600:
		if main.shop_open:
			break
		await _frames(1)
	main.close_shop()
	await _frames(372)
	_check_force(FORCE[phase - 1], "e na fase %d" % phase)
	main.queue_free()
	await process_frame
