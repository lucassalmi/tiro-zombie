class_name Main
extends Node3D
## Cena principal: monta o mapa, câmera, jogador, HUD e as ondas de infectados.
## A horda vem em ondas (scripts/waves.gd): os infectados entram pelas brechas do muro.

@export var highway_mode := false

const CAM_OFFSET := Vector3(0, 14.5, 8.0)
const BEST_PATH := "user://recorde.txt"
const HIGHWAY_BEST_PATH := "user://recorde_rodovia.txt"
## Chance de cair alguma coisa quando um infectado morre.
const DROP_CHANCE := 0.26
## Itens garantidos no fim de cada onda (caem perto do soldado).
const WAVE_DROPS := ["caixa_municao", "granada"]

## Fica verdadeiro depois da primeira abertura; sobrevive ao reload_current_scene.
static var intro_done := false
## Mapa escolhido na tela inicial; sobrevive ao reload_current_scene.
static var chosen_map := "base"
## Verdadeiro depois que o mapa foi escolhido: ao recomeçar não pergunta de novo.
static var map_chosen := false

var fx: Fx
var sfx: Sfx
var hud: Hud
var player: Player
var cam: Camera3D
var listener: AudioListener3D
var world: Node3D
var arena: Arena
var zombies_node: Node3D

var kills := 0
var best := 0
var waves := Waves.new()
var _lost_t := 0.0 ## quanto tempo a onda está sem ninguém vivo no pátio
var _trauma := 0.0
var _cam_pos := Vector3.ZERO
var auto_aim: Variant = null # usado só pelo teste automático (tools/playtest.gd)
var in_intro := false
var max_infected := 0 # maior número de infectados vivos da partida (tela de morte)
var _intro: Intro
var _release_lock := false # soldado continua travado até soltar as teclas de ação
var _intro_end_frame := -1
var _last_gate := -1
var _built := false
var _menu: MapMenu

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameInput.setup()
	randomize()
	_load_best()
	if needs_menu():
		_show_menu()
	else:
		build_world()

# ---------------- tela de escolha do mapa ----------------

## Só a cena que o jogo abriu mostra a escolha do mapa (testes e ferramentas não), e só uma vez.
func needs_menu() -> bool:
	return not highway_mode and get_tree().current_scene == self and not map_chosen

func _show_menu() -> void:
	var layer := CanvasLayer.new()
	layer.name = "MenuLayer"
	add_child(layer)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_menu = MapMenu.new()
	_menu.name = "MapMenu"
	_menu.chosen.connect(_on_map_chosen)
	layer.add_child(_menu)

func _on_map_chosen(id: String) -> void:
	if _built or _menu == null:
		return # uma confirmação só: o mundo não pode ser montado duas vezes
	chosen_map = id
	map_chosen = true
	_menu.get_parent().queue_free()
	_menu = null
	build_world()

# ---------------- mundo ----------------

## Monta o mapa, o soldado, a câmera e o HUD. Separado do _ready por causa da tela de escolha.
func build_world() -> void:
	_built = true
	if not highway_mode:
		ArenaLayout.use(chosen_map)
	world = Node3D.new()
	world.name = "World"
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(world)
	arena = HighwayArena.new() if highway_mode else Arena.new()
	arena.name = "Arena"
	world.add_child(arena)
	arena.build()

	fx = Fx.new()
	fx.terrain = highway_mode
	fx.name = "Fx"
	world.add_child(fx)
	sfx = Sfx.new()
	sfx.name = "Sfx"
	add_child(sfx)

	zombies_node = Node3D.new()
	zombies_node.name = "Zombies"
	world.add_child(zombies_node)

	player = Player.new()
	player.name = "Player"
	player.main = self
	player.position = HighwayArena.START if highway_mode else ArenaLayout.spawn_point()
	if highway_mode:
		player.shoulder = ShoulderCamera.new()
	world.add_child(player)
	player.hurt.connect(func(_a): hud.flash_hurt())
	player.hit_enemy.connect(func(): hud.flash_hit())
	player.died.connect(_on_player_died)

	if highway_mode:
		cam = player.shoulder
		world.add_child(cam)
		player.rotation.y = player.shoulder.yaw
		player.shoulder.follow(player, 0.0, 0.0)
	else:
		cam = Camera3D.new()
		cam.fov = 40.0
		cam.far = 200.0
		world.add_child(cam)
		_cam_pos = player.global_position
		cam.global_position = _cam_pos + CAM_OFFSET
		cam.look_at(_cam_pos)
	cam.current = true

	# Ouvinte do som 3D: na cabeça do soldado, mas virado como a câmera (esquerda da tela = esquerda do som)
	listener = AudioListener3D.new()
	listener.name = "Listener"
	world.add_child(listener)
	listener.make_current()
	_update_listener()

	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Hud.new()
	hud.main = self
	hud.player = player
	layer.add_child(hud)

	Input.mouse_mode = _play_mouse_mode()
	hud.notify("RODOVIA 209" if highway_mode else ArenaLayout.map_name(), HudStyle.YELLOW, 3.0)
	if should_play_intro():
		start_intro()

# ---------------- abertura ----------------

## Só a cena que o jogo abriu toca a abertura (testes e ferramentas não), e só uma vez.
func should_play_intro() -> bool:
	return not highway_mode and get_tree().current_scene == self and not intro_done

func start_intro() -> void:
	in_intro = true
	hud.visible = false
	player.controls_locked = true
	_intro = Intro.new()
	_intro.name = "Intro"
	_intro.main = self
	_intro.finished.connect(end_intro)
	add_child(_intro)

func end_intro() -> void:
	if not in_intro:
		return
	in_intro = false
	intro_done = true
	_intro_end_frame = Engine.get_process_frames()
	_cam_pos = player.global_position
	cam.global_position = _cam_pos + CAM_OFFSET
	cam.look_at(_cam_pos)
	hud.visible = true
	hud.show_controls()
	_release_lock = true # o soldado é solto no _process, quando as ações estiverem soltas

func _actions_held() -> bool:
	for a in ["shoot", "grenade", "slide", "reload"]:
		if Input.is_action_pressed(a):
			return true
	return false

# ---------------- loop ----------------

## Quantos infectados ainda faltam nesta onda (vivos + os que não nasceram).
func infected_count() -> int:
	return waves.remaining()

func _play_mouse_mode() -> Input.MouseMode:
	return Input.MOUSE_MODE_CAPTURED if highway_mode else Input.MOUSE_MODE_HIDDEN

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT and highway_mode and _built and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		get_tree().paused = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _process(delta: float) -> void:
	if not _built:
		return # ainda na tela de escolha do mapa
	max_infected = maxi(max_infected, alive_count())
	if _release_lock and not in_intro and not _actions_held():
		player.controls_locked = false
		_release_lock = false
	# Esc que pulou a abertura neste mesmo quadro não pausa
	if Input.is_action_just_pressed("pause") and not player.dead and not in_intro and Engine.get_process_frames() != _intro_end_frame:
		get_tree().paused = not get_tree().paused
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if get_tree().paused else _play_mouse_mode()
	if player.dead and Input.is_action_just_pressed("restart"):
		get_tree().paused = false
		get_tree().reload_current_scene()
		return
	if get_tree().paused:
		return
	if in_intro:
		return # a abertura cuida da câmera; nada nasce e a mira fica parada

	_trauma = maxf(0.0, _trauma - delta * 1.8)
	if not highway_mode:
		_top_down_camera(delta)
	_update_listener()
	if not player.dead:
		_tick_waves(delta)

func _top_down_camera(delta: float) -> void:
	# mira: projeta o mouse num plano na altura da arma (muda quando o soldado agacha)
	if auto_aim != null:
		player.aim_point = auto_aim
	else:
		var mouse := get_viewport().get_mouse_position()
		var o := cam.project_ray_origin(mouse)
		var n := cam.project_ray_normal(mouse)
		if absf(n.y) > 0.001:
			var tt := (player.gun_world_y() - o.y) / n.y
			if tt > 0.0:
				player.aim_point = o + n * tt

	# câmera seguindo com um pouco de antecipação na direção da mira
	var lead := player.aim_point - player.global_position
	lead.y = 0.0
	lead = lead.limit_length(4.0) * 0.3
	var target := player.global_position + lead
	_cam_pos = _cam_pos.lerp(target, 1.0 - exp(-delta * 6.0))
	var s := _trauma * _trauma
	var off := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * s * 0.6
	cam.global_position = _cam_pos + CAM_OFFSET + off
	cam.look_at(_cam_pos + off * 0.5)

func _update_listener() -> void:
	listener.global_position = player.global_position + Vector3(0, 1.6, 0)
	listener.global_basis = cam.global_basis

func shake(amount: float) -> void:
	_trauma = min(1.0, _trauma + amount)

func notify(t: String) -> void:
	hud.notify(t)

func alive_count() -> int:
	return get_tree().get_node_count_in_group("zombies")

# ---------------- ondas ----------------

const LOST_GRACE := 2.0 ## segundos sem ninguém vivo antes de dar a onda por limpa

func _tick_waves(delta: float) -> void:
	var vivos := alive_count()
	# se a onda está esperando os últimos morrerem e não sobrou ninguém no pátio,
	# alguém se perdeu: fecha a onda em vez de travar o jogo
	if waves.state == Waves.State.CLEARING and vivos == 0 and waves.remaining() > 0:
		_lost_t += delta
		if _lost_t >= LOST_GRACE and waves.force_clear():
			_lost_t = 0.0
			_on_wave_cleared()
			return
	else:
		_lost_t = 0.0
	match waves.tick(delta, vivos):
		"comecar":
			_start_wave()
		"nascer":
			var pos := _pick_spawn_point()
			if pos.is_finite():
				_spawn_zombie(waves.take(), pos)

func _start_wave() -> void:
	var n := waves.start_next()
	hud.on_wave_start(Waves.round_name(n), n)
	var dica: String = Waves.round_data(n)["dica"]
	if highway_mode and n <= 2:
		dica = "FIQUE DE OLHO NOS ACESSOS DA RODOVIA" if n == 1 else "MIRE BAIXO PARA ACERTAR OS CACHORROS"
	if dica != "":
		hud.notify(dica, HudStyle.YELLOW, 3.4)
	sfx.play("zombie_rise", -4.0, 0.02)

func _on_wave_cleared() -> void:
	hud.on_wave_cleared(waves.number)
	for kind in WAVE_DROPS:
		_drop(kind, _drop_spot())

## Um ponto livre perto do soldado para o prêmio da onda: dentro do pátio e fora
## dos prédios, senão o item cai onde ninguém alcança.
func _drop_spot() -> Vector3:
	if highway_mode:
		return (arena as HighwayArena).nearby(player, 1.6, 3.8)
	var limite := ArenaLayout.HALF_SIZE - 1.5
	for i in 10:
		var p := player.global_position + Vector3(randf_range(-3.5, 3.5), 0, randf_range(-3.5, 3.5))
		p.x = clampf(p.x, -limite, limite)
		p.z = clampf(p.z, -limite, limite)
		if not ArenaLayout.is_blocked(p, 0.5):
			return p
	return player.global_position

# ---------------- zumbis ----------------

## Ponto de nascimento: numa das brechas do muro, de preferência longe do soldado.
func _pick_spawn_point() -> Vector3:
	if highway_mode:
		var opening := waves.number == 1 and waves.total - waves.queue.size() < 3
		return (arena as HighwayArena).nearby(player, 19.0, 32.0, opening)
	var gates := arena.gates()
	if gates.is_empty():
		return Vector3(randf_range(-10, 10), 0, randf_range(-10, 10))
	# sorteia 3 brechas e fica com a mais distante do soldado (sem repetir a última)
	var best_pos := Vector3.ZERO
	var best_d := -1.0
	for i in 3:
		var idx := randi() % gates.size()
		if idx == _last_gate and gates.size() > 1:
			idx = (idx + 1) % gates.size()
		var g: Dictionary = gates[idx]
		var side: Vector3 = (g["dir"] as Vector3).cross(Vector3.UP)
		var pos: Vector3 = g["pos"] + side * randf_range(-0.4, 0.4) * g["largura"]
		var d := pos.distance_to(player.global_position)
		if d > best_d:
			best_d = d
			best_pos = pos
			_last_gate = idx
	return best_pos

func _spawn_zombie(kind: Zombie.Kind, pos := _pick_spawn_point()) -> void:
	if not pos.is_finite():
		return
	var z := Zombie.new()
	z.setup(self, player, float(kills), kind)
	z.position = pos
	z.rotation.y = randf() * TAU
	z.killed.connect(_on_zombie_killed)
	zombies_node.add_child(z)
	fx.dirt_burst(pos)
	sfx.play_at("zombie_rise", pos, -12.0)

func _on_zombie_killed(z: Zombie) -> void:
	kills += 1
	hud.on_kill()
	_maybe_drop(z.global_position)
	if waves.on_kill():
		_on_wave_cleared()

## O que cai de um infectado morto: sempre o que o soldado mais precisa agora.
func _maybe_drop(pos: Vector3) -> void:
	if randf() > DROP_CHANCE:
		return
	var opcoes: Array[String] = []
	if player.needs_ammo("rifle", 0.75):
		opcoes.append("municao_rifle")
		opcoes.append("municao_rifle")
	if player.needs_ammo("shotgun", 0.75):
		opcoes.append("municao_shotgun")
		opcoes.append("municao_shotgun")
	if player.needs_ammo("sniper", 0.75):
		opcoes.append("municao_sniper")
	if player.health < player.max_health * 0.6:
		opcoes.append("vida")
		opcoes.append("vida")
	if player.grenades < 5:
		opcoes.append("granada")
	if opcoes.is_empty():
		opcoes = ["municao_rifle", "municao_shotgun", "municao_sniper"]
	_drop(opcoes[randi() % opcoes.size()], pos)

func _drop(kind: String, pos: Vector3) -> void:
	var p := Pickup.new()
	p.kind = kind
	p.main = self
	p.player = player
	p.position = pos if highway_mode else Vector3(pos.x, 0, pos.z)
	world.add_child(p)

# ---------------- granada ----------------

func spawn_grenade(pos: Vector3, vel: Vector3) -> void:
	var g := Grenade.new()
	g.main = self
	g.position = pos
	g.linear_velocity = vel
	world.add_child(g)

func explode(pos: Vector3) -> void:
	fx.explosion(pos)
	sfx.play("explosion", 0.0, 0.1)
	var d_player := pos.distance_to(player.global_position)
	shake(clamp(1.1 - d_player / 25.0, 0.3, 1.0))
	var R := 5.5
	for z in get_tree().get_nodes_in_group("zombies"):
		var zz := z as Zombie
		var d := zz.global_position.distance_to(pos)
		if d < R:
			if highway_mode and not HighwayArena.clear_path(self, pos, zz.global_position):
				continue
			var k := 1.0 - d / R
			var push := zz.global_position - pos
			push.y = 0.0
			push = push.normalized() * (2.0 + 9.0 * k)
			zz.explode_damage(70.0 + 200.0 * k, push)
	if d_player < 4.0 and not player.dead and (not highway_mode or HighwayArena.clear_path(self, pos, player.global_position)):
		player.take_damage(45.0 * (1.0 - d_player / 4.0))

# ---------------- fim de jogo ----------------

func _on_player_died() -> void:
	if kills > best:
		best = kills
		var f := FileAccess.open(HIGHWAY_BEST_PATH if highway_mode else BEST_PATH, FileAccess.WRITE)
		if f:
			f.store_string(str(best))
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _load_best() -> void:
	var path := HIGHWAY_BEST_PATH if highway_mode else BEST_PATH
	if FileAccess.file_exists(path):
		var f := FileAccess.open(path, FileAccess.READ)
		if f:
			best = int(f.get_as_text())
