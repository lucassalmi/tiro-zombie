extends Node3D
## Cena principal: monta o mapa teste, câmera, jogador, HUD e a horda.
## Regra da horda: começa com 1 zumbi; cada zumbi morto faz nascer +2.

const ARENA := 28.0 # metade do lado do mapa quadrado (56 x 56 m)
const MAX_ALIVE := 90 # limite de zumbis vivos ao mesmo tempo (o resto espera na fila)
const CAM_OFFSET := Vector3(0, 14.5, 8.0)
const BEST_PATH := "user://recorde.txt"

var fx: Fx
var sfx: Sfx
var hud: Hud
var player: Player
var cam: Camera3D
var listener: AudioListener3D
var world: Node3D
var zombies_node: Node3D

var kills := 0
var pending := 1
var best := 0
var _spawn_cd := 1.5
var _trauma := 0.0
var _cam_pos := Vector3.ZERO
var auto_aim: Variant = null # usado só pelo teste automático (tools/playtest.gd)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameInput.setup()
	randomize()
	_load_best()

	world = Node3D.new()
	world.name = "World"
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(world)
	_build_environment()
	_build_map()

	fx = Fx.new()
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
	world.add_child(player)
	player.hurt.connect(func(_a): hud.flash_hurt())
	player.hit_enemy.connect(func(): hud.flash_hit())
	player.died.connect(_on_player_died)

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

	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN

# ---------------- mapa ----------------

func _build_environment() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.02, 0.025, 0.035)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.38, 0.44, 0.58)
	env.ambient_light_energy = 0.32
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.0
	env.glow_enabled = true
	env.glow_intensity = 0.45
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.2
	env.ssao_enabled = true
	env.ssao_radius = 1.2
	env.ssao_intensity = 1.5
	we.environment = env
	world.add_child(we)

	var moon := DirectionalLight3D.new()
	moon.light_color = Color(0.62, 0.72, 0.95)
	moon.light_energy = 0.35
	moon.rotation_degrees = Vector3(-58, -35, 0)
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 45.0
	world.add_child(moon)

	# postes de luz laranja (como no vídeo)
	for p in [Vector3(-14, 0, -14), Vector3(14, 0, -14), Vector3(-14, 0, 14), Vector3(14, 0, 14), Vector3(0, 0, 0)]:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.62, 0.3)
		l.light_energy = 1.6
		l.omni_range = 11.0
		l.omni_attenuation = 1.2
		l.shadow_enabled = false
		l.position = p + Vector3(0, 5.5, 0)
		world.add_child(l)

func _build_map() -> void:
	# chão
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = 1
	world.add_child(floor_body)
	var fshape := CollisionShape3D.new()
	var fbox := BoxShape3D.new()
	fbox.size = Vector3(ARENA * 2 + 4, 1, ARENA * 2 + 4)
	fshape.shape = fbox
	fshape.position.y = -0.5
	floor_body.add_child(fshape)
	var fmesh := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = fbox.size
	fmesh.mesh = bm
	fmesh.position.y = -0.5
	var sh := Shader.new()
	sh.code = FLOOR_SHADER
	var smat := ShaderMaterial.new()
	smat.shader = sh
	fmesh.material_override = smat
	floor_body.add_child(fmesh)

	# muros em volta
	var wall_mat := StandardMaterial3D.new()
	wall_mat.albedo_color = Color(0.22, 0.24, 0.28)
	wall_mat.roughness = 0.9
	var stripe_mat := StandardMaterial3D.new()
	stripe_mat.albedo_color = Color(0.85, 0.6, 0.12)
	var h := 1.4
	var t := 0.8
	var L := ARENA * 2 + t * 2
	var walls := [
		[Vector3(0, h / 2, -ARENA - t / 2), Vector3(L, h, t)],
		[Vector3(0, h / 2, ARENA + t / 2), Vector3(L, h, t)],
		[Vector3(-ARENA - t / 2, h / 2, 0), Vector3(t, h, L)],
		[Vector3(ARENA + t / 2, h / 2, 0), Vector3(t, h, L)],
	]
	for w in walls:
		var body := StaticBody3D.new()
		body.collision_layer = 1
		body.position = w[0]
		world.add_child(body)
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = w[1] + Vector3(0, 2, 0)
		cs.shape = bs
		cs.position.y = 1.0
		body.add_child(cs)
		var mi := MeshInstance3D.new()
		var wm := BoxMesh.new()
		wm.size = w[1]
		mi.mesh = wm
		mi.material_override = wall_mat
		body.add_child(mi)
		var st := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(w[1].x + 0.02, 0.12, w[1].z + 0.02)
		st.mesh = sm
		st.material_override = stripe_mat
		st.position.y = h / 2 - 0.06
		body.add_child(st)

const FLOOR_SHADER := """
shader_type spatial;
render_mode diffuse_burley;
varying vec3 wpos;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = wpos.xz / 4.0;
	vec2 cell = floor(p);
	vec2 f = fract(p);
	float edge = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y));
	float line = 1.0 - smoothstep(0.0, 0.012, edge);
	vec3 col = vec3(0.075, 0.085, 0.105) + (hash(cell) * 0.03 - 0.015);
	col = mix(col, col * 0.6, line);
	ALBEDO = col;
	ROUGHNESS = 0.88;
}
"""

# ---------------- loop ----------------

func _process(delta: float) -> void:
	if Input.is_action_just_pressed("pause") and not player.dead:
		get_tree().paused = not get_tree().paused
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if get_tree().paused else Input.MOUSE_MODE_HIDDEN
	if player.dead and Input.is_action_just_pressed("restart"):
		get_tree().paused = false
		get_tree().reload_current_scene()
		return
	if get_tree().paused:
		return

	# mira: projeta o mouse num plano na altura da arma
	if auto_aim != null:
		player.aim_point = auto_aim
	else:
		var mouse := get_viewport().get_mouse_position()
		var o := cam.project_ray_origin(mouse)
		var n := cam.project_ray_normal(mouse)
		if absf(n.y) > 0.001:
			var tt := (Player.GUN_HEIGHT - o.y) / n.y
			if tt > 0.0:
				player.aim_point = o + n * tt

	# câmera seguindo com um pouco de antecipação na direção da mira
	var lead := player.aim_point - player.global_position
	lead.y = 0.0
	lead = lead.limit_length(4.0) * 0.3
	var target := player.global_position + lead
	_cam_pos = _cam_pos.lerp(target, 1.0 - exp(-delta * 6.0))
	_trauma = max(0.0, _trauma - delta * 1.8)
	var s := _trauma * _trauma
	var off := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * s * 0.6
	cam.global_position = _cam_pos + CAM_OFFSET + off
	cam.look_at(_cam_pos + off * 0.5)
	_update_listener()

	# horda
	_spawn_cd -= delta
	if pending > 0 and _spawn_cd <= 0.0 and not player.dead and alive_count() < MAX_ALIVE:
		_spawn_zombie()
		pending -= 1
		_spawn_cd = 0.12 if pending > 6 else 0.35

func _update_listener() -> void:
	listener.global_position = player.global_position + Vector3(0, 1.6, 0)
	listener.global_basis = cam.global_basis

func shake(amount: float) -> void:
	_trauma = min(1.0, _trauma + amount)

func notify(t: String) -> void:
	hud.notify(t)

func alive_count() -> int:
	return get_tree().get_nodes_in_group("zombies").size()

# ---------------- zumbis ----------------

func _spawn_zombie() -> void:
	var pos := Vector3.ZERO
	for i in 30:
		pos = Vector3(randf_range(-ARENA + 2.5, ARENA - 2.5), 0, randf_range(-ARENA + 2.5, ARENA - 2.5))
		if pos.distance_to(player.global_position) > 13.0:
			break
	var z := Zombie.new()
	z.setup(self, player, float(kills))
	z.position = pos
	z.rotation.y = randf() * TAU
	z.killed.connect(_on_zombie_killed)
	zombies_node.add_child(z)
	fx.dirt_burst(pos)
	sfx.play_at("zombie_rise", pos, -12.0)

func _on_zombie_killed(z: Zombie) -> void:
	kills += 1
	pending += 2
	var r := randf()
	if r < 0.16 and player.reserve["rifle"] < player.max_reserve["rifle"]:
		_drop("ammo", z.global_position)
	elif r < 0.22 and player.grenades < 6:
		_drop("grenade", z.global_position)

func _drop(kind: String, pos: Vector3) -> void:
	var p := Pickup.new()
	p.kind = kind
	p.main = self
	p.player = player
	p.position = Vector3(pos.x, 0, pos.z)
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
			var k := 1.0 - d / R
			var push := zz.global_position - pos
			push.y = 0.0
			push = push.normalized() * (2.0 + 9.0 * k)
			zz.explode_damage(70.0 + 200.0 * k, push)
	if d_player < 4.0 and not player.dead:
		player.take_damage(45.0 * (1.0 - d_player / 4.0))

# ---------------- fim de jogo ----------------

func _on_player_died() -> void:
	if kills > best:
		best = kills
		var f := FileAccess.open(BEST_PATH, FileAccess.WRITE)
		if f:
			f.store_string(str(best))
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _load_best() -> void:
	if FileAccess.file_exists(BEST_PATH):
		var f := FileAccess.open(BEST_PATH, FileAccess.READ)
		if f:
			best = int(f.get_as_text())
