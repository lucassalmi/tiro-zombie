class_name BombFx
extends Node3D
## Explosão de bomba de avião (cena final do resgate). Muito maior que a da granada, em camadas:
## clarão, onda de calor, bola de fogo simulada no Blender (folha de quadros), coluna de fumaça,
## anel de poeira no chão, pedaços voando, faíscas, marca queimada e fogo que fica.
## power 1 = bomba da fileira; a bomba final usa mais.

const SHEET_PATH := "res://assets/textures/fx/bomba_explosao_8x8.png"
const SHEET_FRAMES := 64
const SHEET_SECONDS := 3.2 # a folha cobre 3,2 s da simulação (96 quadros a 30 por segundo)
const SHEET_SIZE := 13.0 # largura em metros que a folha mostra (a câmera do Blender)
const SHEET_CENTER_Y := 3.2 # altura do ponto que fica no meio do quadro
const SMOKE_FRAMES := Vector2(46.0, 63.0) # trecho da folha só com fumaça
const LIFE := 12.0
const PLAY_RATE := 1.25 # a folha toca mais rápido que a simulação: bola de fogo de bomba dura pouco
const LIGHT_PEAK := 46.0
const LIGHT_RANGE := 28.0
## Caixa de corte dos quadros virados para a câmera (o quadro gira em qualquer direção dentro dela).
const BILLBOARD_BOX := AABB(Vector3(-0.75, -0.75, -0.75), Vector3(1.5, 1.5, 1.5))

static var _sheet: Texture2D
static var _shader: Shader
static var _distort: Shader
static var _quad: QuadMesh
static var _burn_tex: Texture2D
static var _crater_tex: Texture2D
static var _soft_tex: Texture2D
static var fog_color := Color(0.45, 0.45, 0.52)
static var fog_density := 0.0

var power := 1.0
var _t := 0.0
var _puffs: Array[Dictionary] = []
var _light: OmniLight3D
var _flash: MeshInstance3D
var _wave: MeshInstance3D
var _fires: Array[Dictionary] = []

## Cria a explosão em pos (no chão). parent é o mundo (a marca no chão fica nele depois que o efeito some).
static func spawn(parent: Node3D, pos: Vector3, p_power := 1.0) -> BombFx:
	prepare()
	var fx := BombFx.new()
	fx.power = p_power
	parent.add_child(fx)
	fx.global_position = Vector3(pos.x, 0.0, pos.z)
	fx._build(parent)
	return fx

## Carrega a folha e os shaders e desenha as marcas do chão (leva uns décimos de segundo):
## chame antes da cena, com a tela preta, para a primeira bomba não travar.
static func prepare() -> void:
	if _sheet != null:
		return
	_sheet = load(SHEET_PATH)
	_shader = load("res://scripts/fx/bomb_flipbook.gdshader")
	_distort = load("res://scripts/fx/bomb_heat_wave.gdshader")
	_quad = QuadMesh.new()
	_quad.size = Vector2.ONE
	_burn_tex = _make_ground_texture(Color(0.03, 0.025, 0.02), 0.92, 11, 0.55)
	_crater_tex = _make_ground_texture(Color(0.015, 0.012, 0.01), 0.97, 23, 0.35)
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	_soft_tex = gt

func _build(world: Node3D) -> void:
	var p := power
	_add_light(p)
	_add_flash(p)
	_add_heat_wave(p)
	# bola de fogo: uma grande no meio e outras menores em volta, cada uma num tempo e num giro
	_add_puff(Vector3(0, SHEET_CENTER_Y, 0) * p, SHEET_SIZE * p, 0.0, PLAY_RATE, randf() * TAU)
	for i in 4:
		var a := TAU * (float(i) + randf_range(-0.3, 0.3)) / 4.0
		var r := randf_range(2.2, 3.6) * p
		var off := Vector3(cos(a) * r, randf_range(1.6, 2.8) * p, sin(a) * r)
		_add_puff(off, SHEET_SIZE * p * randf_range(0.55, 0.75), randf_range(0.03, 0.12), PLAY_RATE * randf_range(0.9, 1.15), randf() * TAU)
	_add_dust_ring(p)
	_add_debris(p)
	_add_sparks(p)
	_add_smoke_column(p)
	_add_ground_marks(world, p)
	_add_ground_fires(p)

# ---------- luz e clarão ----------

func _add_light(p: float) -> void:
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.85, 0.62)
	_light.omni_range = LIGHT_RANGE * p
	_light.omni_attenuation = 1.4
	_light.light_energy = 0.0
	_light.shadow_enabled = p > 1.2 # só a bomba final: sombra de luz pontual custa caro
	_light.position = Vector3(0, 3.5 * p, 0)
	add_child(_light)

func _light_energy(t: float) -> float:
	if t < 0.04:
		return LIGHT_PEAK * power * (t / 0.04)
	var e := LIGHT_PEAK * power * exp(-(t - 0.04) * 2.6)
	var flick := 0.85 + 0.15 * sin(t * 47.0) * sin(t * 13.0 + 1.3)
	return e * flick

func _add_flash(p: float) -> void:
	_flash = MeshInstance3D.new()
	_flash.mesh = _quad
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true # sem isso o billboard ignora a escala do nó
	m.albedo_texture = _soft_tex
	m.albedo_color = Color(2.0, 1.75, 1.4, 1.0) # mais forte que isso vira uma bola branca chapada
	m.no_depth_test = true # um disco de 12 m cortaria no chão numa linha reta
	_flash.material_override = m
	_flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_flash)
	_place_flash(_flash_size(1.0)) # já no quadro em que nasce, antes do primeiro _process

## Tamanho do clarão: fk vai de 1 (nasceu) a 0 (apagou).
func _flash_size(fk: float) -> float:
	return 12.0 * power * (0.7 + 0.6 * (1.0 - fk))

## O clarão é um disco de até 20 m virado para a câmera: no lugar dele, a parte de baixo entra no chão e
## some numa linha reta. Ele vai para perto da câmera e encolhe na mesma conta: na tela fica igual.
func _place_flash(size: float) -> void:
	var center := global_position + Vector3(0, 2.0 * power, 0)
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		var to_cam := cam.global_position - center
		var dist := to_cam.length()
		if dist > 0.01:
			var d := minf(size * 0.6, dist * 0.6)
			center += to_cam / dist * d
			size *= (dist - d) / dist
	_flash.global_position = center
	_flash.scale = Vector3.ONE * size

func _add_heat_wave(p: float) -> void:
	_wave = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 32
	sm.rings = 16
	_wave.mesh = sm
	var m := ShaderMaterial.new()
	m.shader = _distort
	# ela copia a tela e redesenha torta: tem que vir antes do fogo e da fumaça, senão apaga o que está atrás
	m.render_priority = -10
	_wave.material_override = m
	_wave.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wave.scale = Vector3.ONE * p
	add_child(_wave)

# ---------- bola de fogo (folha de quadros) ----------

func _add_puff(off: Vector3, size: float, delay: float, rate: float, spin: float) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = _quad
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.set_shader_parameter("sheet", _sheet)
	m.set_shader_parameter("soft_distance", 2.0 * power)
	m.set_shader_parameter("toward_camera", size * 0.55) # não corta reto no chão
	_set_fog(m)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = BILLBOARD_BOX
	mi.position = off
	mi.scale = Vector3.ONE * size
	mi.visible = false
	mi.set_instance_shader_parameter("spin", spin)
	add_child(mi)
	_puffs.append({"node": mi, "base": off, "size": size, "delay": delay, "rate": rate,
		"spin": spin, "spin_rate": randf_range(-0.12, 0.12), "rise": randf_range(0.7, 1.3) * power})

func _update_puff(d: Dictionary) -> void:
	var mi: MeshInstance3D = d["node"]
	var t: float = (_t - float(d["delay"])) * float(d["rate"])
	if t < 0.0:
		return
	mi.visible = true
	var f := t / SHEET_SECONDS * float(SHEET_FRAMES - 1)
	var fade := 1.0
	var grow := 1.0 + 0.07 * t
	if f >= float(SHEET_FRAMES - 1): # acabou a folha: a fumaça fica, sobe, espalha e some
		var after := t - SHEET_SECONDS
		f = float(SHEET_FRAMES - 1)
		fade = clampf(1.0 - after / 3.0, 0.0, 1.0)
		fade *= fade
		grow += 0.06 * after
	mi.set_instance_shader_parameter("frame", f)
	mi.set_instance_shader_parameter("fade", fade)
	# o brilho do fogo cai rápido: de branco quente a laranja
	mi.set_instance_shader_parameter("glow", lerpf(1.0, 1.7, exp(-t * 4.0)))
	mi.set_instance_shader_parameter("tint", Color(0.82, 0.8, 0.84))
	mi.set_instance_shader_parameter("spin", float(d["spin"]) + float(d["spin_rate"]) * t)
	mi.scale = Vector3.ONE * float(d["size"]) * grow
	var rise := maxf(0.0, t - 0.4) * float(d["rise"])
	mi.position = d["base"] + Vector3(0, rise, 0)
	mi.visible = fade > 0.0

func _set_fog(m: ShaderMaterial) -> void:
	m.set_shader_parameter("fog_color", fog_color)
	m.set_shader_parameter("fog_density", fog_density)

# ---------- partículas ----------

func _flip_particles(amount: int, life: float, frames: Vector2, tint: Color, boost: float) -> CPUParticles3D:
	var cp := CPUParticles3D.new()
	cp.mesh = _quad
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.set_shader_parameter("sheet", _sheet)
	m.set_shader_parameter("particles", true)
	m.set_shader_parameter("frame_from", frames.x)
	m.set_shader_parameter("frame_to", frames.y)
	m.set_shader_parameter("hot_boost", boost)
	m.set_shader_parameter("soft_distance", 1.5)
	_set_fog(m)
	cp.material_override = m
	cp.amount = amount
	cp.lifetime = life
	cp.one_shot = true
	cp.local_coords = false
	cp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cp.angle_min = 0.0
	cp.angle_max = 360.0
	cp.angular_velocity_min = -12.0
	cp.angular_velocity_max = 12.0
	cp.color = tint
	return cp

## Rampa de opacidade da partícula: aparece rápido, fica e some no fim (a cor fica no cp.color).
func _alpha_ramp(peak: float, out_from: float) -> Gradient:
	var g := Gradient.new()
	g.set_offset(0, 0.0)
	g.set_color(0, Color(1, 1, 1, 0.0))
	g.set_offset(1, 1.0)
	g.set_color(1, Color(1, 1, 1, 0.0))
	g.add_point(0.08, Color(1, 1, 1, peak))
	g.add_point(out_from, Color(1, 1, 1, peak * 0.85))
	return g

func _grow_curve(from: float, to: float) -> Curve:
	var c := Curve.new()
	c.max_value = maxf(from, to)
	c.add_point(Vector2(0.0, from))
	c.add_point(Vector2(0.35, lerpf(from, to, 0.7)))
	c.add_point(Vector2(1.0, to))
	return c

func _start(cp: CPUParticles3D, at: Vector3, delay: float) -> void:
	cp.position = at # a posição vai antes de entrar na cena: senão as partículas nascem no centro do mapa
	cp.emitting = delay <= 0.0 # CPUParticles3D já nasce ligado: com atraso, desliga antes de entrar
	# Partícula que espera fica escondida até começar: no Godot 4.7, uma CPUParticles3D que entra
	# parada desenha a memória velha da placa de vídeo (no Vulkan vira o borrão amarelo da tela;
	# o Godot 4.8 corrige isso, PR 120230).
	cp.visible = delay <= 0.0
	cp.extra_cull_margin = 6.0 * power # cada partícula é um quadro grande: não some antes de sair da tela
	add_child(cp)
	if delay <= 0.0:
		cp.emitting = true
	else:
		get_tree().create_timer(delay, false).timeout.connect(func() -> void:
			if is_instance_valid(cp):
				cp.visible = true
				cp.emitting = true)

func _add_dust_ring(p: float) -> void:
	# poeira rente ao chão correndo para fora (a onda de choque levanta a terra)
	var tint := Color(5.29, 4.2, 3.06) # poeira clara (a fumaça da folha é escura; acima de 1 clareia)
	var cp := _flip_particles(int(70 * p), 2.2, SMOKE_FRAMES, tint, 1.0)
	cp.explosiveness = 0.95
	cp.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	cp.emission_sphere_radius = 1.2 * p
	cp.direction = Vector3(1, 0.08, 0)
	cp.spread = 180.0
	cp.flatness = 1.0
	cp.initial_velocity_min = 16.0 * p
	cp.initial_velocity_max = 26.0 * p
	cp.damping_min = 14.0 * p
	cp.damping_max = 20.0 * p
	cp.gravity = Vector3(0, 0.4, 0)
	cp.scale_amount_min = 3.5 * p
	cp.scale_amount_max = 6.0 * p
	cp.scale_amount_curve = _grow_curve(0.5, 1.0)
	cp.color_ramp = _alpha_ramp(0.38, 0.4)
	_start(cp, Vector3(0, 0.9, 0), 0.0)

func _add_debris(p: float) -> void:
	var cp := CPUParticles3D.new()
	var rock := SphereMesh.new() # poucas faces: parece pedra/torrão
	rock.radius = 0.14
	rock.height = 0.22
	rock.radial_segments = 5
	rock.rings = 3
	cp.mesh = rock
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.36, 0.3, 0.24)
	m.roughness = 0.95
	cp.material_override = m
	cp.amount = int(40 * p)
	cp.lifetime = 3.2
	cp.one_shot = true
	cp.explosiveness = 1.0
	cp.local_coords = false
	cp.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	cp.emission_sphere_radius = 1.0 * p
	cp.direction = Vector3.UP
	cp.spread = 58.0
	cp.initial_velocity_min = 9.0 * p
	cp.initial_velocity_max = 27.0 * p
	cp.gravity = Vector3(0, -17.0, 0)
	cp.scale_amount_min = 0.4
	cp.scale_amount_max = 1.3
	cp.particle_flag_rotate_y = true
	cp.angle_min = 0.0
	cp.angle_max = 360.0
	cp.angular_velocity_min = -400.0
	cp.angular_velocity_max = 400.0
	cp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_start(cp, Vector3(0, 0.5, 0), 0.0)

func _add_sparks(p: float) -> void:
	var cp := CPUParticles3D.new()
	var streak := BoxMesh.new() # risco fino que aponta para onde a faísca vai
	streak.size = Vector3(0.05, 0.45, 0.05)
	cp.mesh = streak
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(2.6, 1.5, 0.6)
	cp.material_override = m
	cp.particle_flag_align_y = true
	cp.amount = int(45 * p)
	cp.lifetime = 1.1
	cp.one_shot = true
	cp.explosiveness = 0.92
	cp.local_coords = false
	cp.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	cp.emission_sphere_radius = 1.4 * p
	cp.direction = Vector3.UP
	cp.spread = 75.0
	cp.initial_velocity_min = 14.0 * p
	cp.initial_velocity_max = 34.0 * p
	cp.gravity = Vector3(0, -14.0, 0)
	cp.damping_min = 1.0
	cp.damping_max = 3.0
	var g := Gradient.new()
	g.set_color(0, Color(1, 0.95, 0.8, 1))
	g.set_color(1, Color(1, 0.35, 0.05, 0))
	cp.color_ramp = g
	cp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_start(cp, Vector3(0, 1.2, 0), 0.0)

func _add_smoke_column(p: float) -> void:
	# a fumaça escura que continua subindo depois do fogo (pega a luz do fogo no começo)
	var tint := Color(1.82, 1.64, 1.56) # cinza-marrom, não preto chapado
	var cp := _flip_particles(int(14 * p), 6.0, SMOKE_FRAMES, tint, 1.0)
	cp.explosiveness = 0.55
	cp.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	cp.emission_sphere_radius = 2.6 * p
	cp.direction = Vector3.UP
	cp.spread = 22.0
	cp.initial_velocity_min = 1.5 * p
	cp.initial_velocity_max = 3.0 * p
	cp.damping_min = 0.5
	cp.damping_max = 0.9
	cp.gravity = Vector3(0.35, 0.25, 0.1) # um vento fraco leva a fumaça
	cp.scale_amount_min = 4.5 * p
	cp.scale_amount_max = 7.0 * p
	cp.scale_amount_curve = _grow_curve(0.55, 1.0)
	cp.color_ramp = _alpha_ramp(0.5, 0.55)
	_start(cp, Vector3(0, 3.0 * p, 0), 0.45)

# ---------- chão ----------

func _add_ground_marks(world: Node3D, p: float) -> void:
	for spec in [[_burn_tex, 12.0, 0.9], [_crater_tex, 4.8, 0.95]]:
		var d := Decal.new()
		d.texture_albedo = spec[0]
		d.size = Vector3(spec[1] * p, 2.0, spec[1] * p)
		d.modulate = Color(1, 1, 1, spec[2])
		d.cull_mask = 1
		d.upper_fade = 0.2
		d.lower_fade = 0.2
		world.add_child(d)
		d.global_position = global_position
		d.rotation.y = randf() * TAU

func _add_ground_fires(p: float) -> void:
	# fogo baixo que fica queimando uns segundos em volta da marca
	for i in int(5 * p):
		var a := randf() * TAU
		var r := randf_range(1.0, 4.5) * p
		var mi := MeshInstance3D.new()
		mi.mesh = _quad
		var m := ShaderMaterial.new()
		m.shader = _shader
		m.set_shader_parameter("sheet", _sheet)
		m.set_shader_parameter("soft_distance", 0.3)
		_set_fog(m)
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = BILLBOARD_BOX
		mi.position = Vector3(cos(a) * r, 0.5, sin(a) * r)
		mi.scale = Vector3.ONE * randf_range(1.1, 1.9)
		mi.visible = false
		add_child(mi)
		_fires.append({"node": mi, "start": randf_range(0.6, 1.2), "life": randf_range(3.5, 6.5), "seed": randf() * 10.0})

func _update_fire(d: Dictionary) -> void:
	var mi: MeshInstance3D = d["node"]
	var t := _t - float(d["start"])
	var life: float = d["life"]
	mi.visible = t > 0.0 and t < life
	if not mi.visible:
		return
	# repete um trecho de fogo laranja da folha, tremendo
	var f := 26.0 + pingpong((t + float(d["seed"])) * 8.0, 11.0) # vai e volta: com fmod o fogo pulava de brasa a bola de uma vez
	mi.set_instance_shader_parameter("frame", f)
	mi.set_instance_shader_parameter("fade", clampf(t / 0.4, 0.0, 1.0) * clampf((life - t) / 1.2, 0.0, 1.0))
	mi.set_instance_shader_parameter("glow", 1.25)
	mi.set_instance_shader_parameter("spin", float(d["seed"]) + t * 0.3)

## Textura da marca no chão: mancha escura com borda irregular.
static func _make_ground_texture(c: Color, strength: float, seed_v: int, rough: float) -> Texture2D:
	var size := 256
	var noise := FastNoiseLite.new()
	noise.seed = seed_v
	noise.frequency = 0.035
	noise.fractal_octaves = 4
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y in size:
		for x in size:
			var dx := (float(x) - size * 0.5) / (size * 0.5)
			var dy := (float(y) - size * 0.5) / (size * 0.5)
			var r := sqrt(dx * dx + dy * dy) + noise.get_noise_2d(x, y) * rough
			var a := clampf((0.95 - r) / 0.35, 0.0, 1.0) * strength
			var speck := 0.8 + 0.2 * noise.get_noise_2d(x * 4.0 + 100.0, y * 4.0)
			img.set_pixel(x, y, Color(c.r * speck, c.g * speck, c.b * speck, a))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

# ---------- tempo ----------

func _process(delta: float) -> void:
	_t += delta
	_light.light_energy = _light_energy(_t)
	_light.light_color = Color(1.0, 0.85, 0.62).lerp(Color(1.0, 0.5, 0.2), clampf(_t / 1.2, 0.0, 1.0))
	_light.visible = _light.light_energy > 0.05
	var fk := clampf(1.0 - _t / 0.14, 0.0, 1.0)
	_flash.visible = fk > 0.0
	_place_flash(_flash_size(fk))
	(_flash.material_override as StandardMaterial3D).albedo_color.a = fk * fk
	var wk := clampf(_t / 0.45, 0.0, 1.0)
	_wave.visible = wk < 1.0
	_wave.scale = Vector3.ONE * power * lerpf(2.0, 20.0, 1.0 - pow(1.0 - wk, 2.0))
	(_wave.material_override as ShaderMaterial).set_shader_parameter("strength", (1.0 - wk) * 0.035)
	for d in _puffs:
		_update_puff(d)
	for d in _fires:
		_update_fire(d)
	if _t > LIFE:
		queue_free()
