class_name Player
extends CharacterBody3D
## Jogador: movimento, correr (arma pra cima, sem atirar), deslizar, agachar, pular,
## uzi / M4 / shotgun calibre 12 / sniper, mira no botão direito, recarregar e granada.

signal died
signal hurt(amount: float)
signal fired
signal hit_enemy

const WALK_SPEED := 4.8
const SPRINT_SPEED := 7.8
const SLIDE_SPEED := 12.0
const SLIDE_TIME := 0.8
const CROUCH_SPEED := 2.6
const ACCEL := 45.0
const GUN_HEIGHT := 1.35
## Altura da arma agachado. Abaixo das costas do cachorro (0,92 m): só agachado o tiro pega nele.
const CROUCH_GUN_HEIGHT := 0.72
## Pulo (espaço): impulso para cima, gravidade e quanto fôlego custa.
const JUMP_SPEED := 5.2
const GRAVITY := 17.0
## Altura em que o soldado já conta como no chão (o corpo para um fio acima dele).
const LAND_HEIGHT := 0.05
const JUMP_STAMINA := 14.0
## Cápsula de colisão em pé e agachado (o soldado agachado passa por baixo de obstáculo baixo).
const STAND_HEIGHT := 1.8
const CROUCH_HEIGHT := 1.15
## Mirando (botão direito): anda mais devagar e a dispersão cai para esta fração.
const AIM_SPEED_FACTOR := 0.55
const AIM_SPREAD_FACTOR := 0.4

## "pellets" = bolinhas por disparo (só a shotgun); "falloff" = metros a partir dos quais o dano cai;
## "gauge12" = cartucho calibre 12: na cabeça, arranca ela fora.
const WEAPONS := {
	"uzi": {"name": "UZI", "mag": 25, "dmg": 19.0, "rate": 0.065, "auto": true, "spread": 3.4, "reload": 1.5, "recoil": 0.26, "sound": "pistol"},
	"rifle": {"name": "M4", "mag": 30, "dmg": 26.0, "rate": 0.09, "auto": true, "spread": 2.6, "reload": 1.9, "recoil": 0.32, "sound": "rifle"},
	"shotgun": {"name": "CALIBRE 12", "mag": 7, "dmg": 23.0, "rate": 0.78, "auto": false, "spread": 1.6, "reload": 2.4, "recoil": 1.0, "sound": "shotgun",
		"pellets": 9, "pellet_spread": 7.5, "falloff": 7.0, "falloff_end": 24.0, "falloff_min": 0.3, "gauge12": true},
	"sniper": {"name": "SNIPER", "mag": 5, "dmg": 165.0, "rate": 1.15, "auto": false, "spread": 0.5, "reload": 2.9, "recoil": 1.25, "sound": "rifle", "zoom": 22.0},
}
## Nome do espaço da granada na roda de armas (G ou tecla 5): ela é escolhida como se fosse arma.
const GRENADE_SLOT := "granada"
## Ordem dos espaços na roda do mouse e no Q (a granada entra no fim).
const WEAPON_ORDER: Array[String] = ["uzi", "rifle", "shotgun", "sniper", GRENADE_SLOT]

var main: Node # main.gd (efeitos, sons, explosões)
## Camada de renderização do soldado (os zumbis ficam na camada de valor 2).
const PLAYER_RENDER_LAYER := 4
var shoulder: ShoulderCamera
var rig: SoldierRig
var flashlight: SpotLight3D

var max_health := 100.0
var health := 100.0
var stamina := 100.0
var weapon := "rifle"
var ammo := {"uzi": 25, "rifle": 30, "shotgun": 7, "sniper": 5}
var reserve := {"uzi": -1, "rifle": 180, "shotgun": 28, "sniper": 25} # -1 = infinita
var max_reserve := {"uzi": -1, "rifle": 300, "shotgun": 64, "sniper": 50}
var grenades := 3
var aim_point := Vector3.ZERO
var dead := false
## Agachado (Ctrl): anda devagar, mira mais firme e o tiro sai baixo (pega no cachorro).
var crouching := false
## Mirando (botão direito): anda devagar, a mira fecha e a sniper usa a luneta.
var aiming := false
## Granada escolhida no lugar da arma (tecla 5 ou G): o botão esquerdo arremessa.
var grenade_slot := false
## No ar depois de um pulo (espaço).
var airborne := false
## Travado pela abertura: sem andar, atirar, recarregar, trocar arma, granada nem deslizar.
var controls_locked := false

var state := "aim"
var _fire_cd := 0.0
var _reload_t := 0.0
var _slide_t := 0.0
var _slide_dir := Vector3.ZERO
var _throw_t := 0.0
var _threw := false
var _sprint_lock := false
var _since_hurt := 99.0
var spread_bonus := 0.0
var _last_gun := "rifle" ## arma que volta quando a granada acaba ou o G é apertado de novo
var _shape: CollisionShape3D
var _capsule: CapsuleShape3D

func _ready() -> void:
	collision_layer = 2
	collision_mask = 1 | 4
	_shape = CollisionShape3D.new()
	_capsule = CapsuleShape3D.new()
	_capsule.radius = 0.35
	_capsule.height = STAND_HEIGHT
	_shape.shape = _capsule
	_shape.position.y = STAND_HEIGHT * 0.5
	add_child(_shape)
	rig = SoldierRig.new()
	rig.weapon = weapon
	add_child(rig)
	for mi in rig.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).layers = PLAYER_RENDER_LAYER
	# lanterna presa na arma + luz suave em volta do jogador
	flashlight = SpotLight3D.new()
	flashlight.light_color = Color(0.95, 0.95, 1.0)
	flashlight.light_energy = 7.0
	flashlight.spot_range = 16.0
	flashlight.spot_angle = 26.0
	flashlight.spot_angle_attenuation = 1.6
	flashlight.shadow_enabled = true
	flashlight.shadow_caster_mask = 0xFFFFF & ~PLAYER_RENDER_LAYER # o soldado não faz sombra no próprio facho
	flashlight.position = Vector3(0.15, 1.5, -0.3)
	flashlight.rotation_degrees = Vector3(-13, 0, 0)
	add_child(flashlight)
	var fill := OmniLight3D.new()
	fill.light_color = Color(0.7, 0.8, 1.0)
	fill.light_energy = 1.0
	fill.omni_range = 6.0
	fill.position = Vector3(0, 3.0, 0)
	if shoulder:
		# A lanterna ilumina o alvo sem estourar o brilho do cano junto à câmera.
		flashlight.light_cull_mask &= ~PLAYER_RENDER_LAYER
		flashlight.spot_range = 23.0
		flashlight.light_energy = 9.0
		fill.light_color = Color("#c7d8ff")
		fill.light_energy = 1.9
		fill.position = Vector3(-0.85, 2.9, 0.6)
	add_child(fill)

## Altura de onde o tiro sai. Agachado o tiro passa por baixo do peito e pega no cachorro.
func gun_height() -> float:
	return CROUCH_GUN_HEIGHT if crouching else GUN_HEIGHT

## Altura da arma no mundo (conta o pulo).
func gun_world_y() -> float:
	return global_position.y + gun_height()

## Nome do que está na mão agora (arma ou granada), para o HUD.
func slot_label() -> String:
	return "GRANADA" if grenade_slot else String(WEAPONS[weapon]["name"])

## Quanto resta no espaço escolhido: granadas na mão ou balas no pente.
func slot_ammo() -> int:
	return grenades if grenade_slot else int(ammo[weapon])

## Capacidade do espaço escolhido (serve para o anel da mira).
func slot_mag() -> int:
	return Pickup.MAX_GRENADES if grenade_slot else int(WEAPONS[weapon]["mag"])

## Reserva do espaço escolhido; -1 = infinita, -2 = não se aplica (granada).
func slot_reserve() -> int:
	return -2 if grenade_slot else int(reserve[weapon])

## Quanto a luneta aproxima (0 = arma sem luneta). Só vale mirando.
func zoom_factor() -> float:
	if not aiming or grenade_slot:
		return 0.0
	return float(WEAPONS[weapon].get("zoom", 0.0))

func is_reloading() -> bool:
	return _reload_t > 0.0

func reload_progress() -> float:
	if _reload_t <= 0.0:
		return 0.0
	return 1.0 - _reload_t / float(WEAPONS[weapon]["reload"])

func _physics_process(delta: float) -> void:
	if dead:
		velocity = velocity.move_toward(Vector3.ZERO, ACCEL * delta)
		velocity.y = 0.0
		move_and_slide()
		if shoulder:
			shoulder.follow(self, delta, 0.0)
		rig.state = "dead"
		rig.move_speed = 0.0
		rig.update_rig(delta)
		return

	_since_hurt += delta
	if _since_hurt > 4.0 and health < max_health:
		health = min(max_health, health + 7.0 * delta)

	var locked := controls_locked
	var input := Vector2.ZERO if locked else Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var move_dir := Vector3(input.x, 0.0, input.y)
	if shoulder:
		move_dir = shoulder.horizontal() * move_dir
	if move_dir.length() > 1.0:
		move_dir = move_dir.normalized()

	var to_aim := aim_point - global_position
	to_aim.y = 0.0
	var aim_dir := to_aim.normalized() if to_aim.length() > 0.2 else -global_transform.basis.z

	# ----- troca de arma / recarga -----
	if locked:
		pass
	elif Input.is_action_just_pressed("weapon_1"):
		_switch("uzi")
	elif Input.is_action_just_pressed("weapon_2"):
		_switch("rifle")
	elif Input.is_action_just_pressed("weapon_3"):
		_switch("shotgun")
	elif Input.is_action_just_pressed("weapon_4"):
		_switch("sniper")
	elif Input.is_action_just_pressed("weapon_5"):
		_switch(GRENADE_SLOT)
	elif Input.is_action_just_pressed("grenade"):
		_switch(_last_gun if grenade_slot else GRENADE_SLOT)
	if not locked and Input.is_action_just_pressed("reload"):
		_start_reload()
	if _reload_t > 0.0:
		_reload_t -= delta
		if _reload_t <= 0.0:
			_finish_reload()

	# ----- estado -----
	var wants_sprint := not locked and Input.is_action_pressed("sprint") and move_dir.length() > 0.3 and not _sprint_lock
	# agachar só vale de pé mirando: correndo e deslizando o soldado levanta sozinho.
	# Debaixo de um obstáculo baixo o soldado continua agachado mesmo soltando o Ctrl.
	var wants_crouch: bool = not locked and Input.is_action_pressed("crouch") and not wants_sprint and state != "slide" and not airborne
	crouching = wants_crouch or (crouching and not _has_headroom())
	if crouching:
		wants_sprint = false
	aiming = not locked and Input.is_action_pressed("aim") and state != "sprint" and state != "slide"
	_update_capsule(delta)
	if not locked and Input.is_action_just_pressed("jump") and not airborne and not crouching and state != "slide" and stamina >= JUMP_STAMINA:
		airborne = true
		velocity.y = JUMP_SPEED
		stamina -= JUMP_STAMINA
		main.sfx.play("whoosh", -20.0)
	if state == "slide":
		_slide_t -= delta
		if _slide_t <= 0.0:
			state = "sprint" if wants_sprint else "aim"
	elif state == "throw":
		_throw_t += delta
		if _throw_t >= 0.22 and not _threw:
			_threw = true
			_release_grenade()
		if _throw_t >= 0.5:
			state = "aim"
	else:
		state = "sprint" if wants_sprint else "aim"
		if not locked and not airborne and Input.is_action_just_pressed("slide") and move_dir.length() > 0.3 and stamina >= 12.0 and (state == "sprint" or velocity.length() > 3.5):
			state = "slide"
			_slide_t = SLIDE_TIME
			_slide_dir = move_dir.normalized()
			stamina -= 12.0
			velocity = _slide_dir * SLIDE_SPEED
			main.sfx.play("whoosh", -14.0)
		elif not locked and grenade_slot and grenades > 0 and Input.is_action_just_pressed("shoot"):
			state = "throw"
			_throw_t = 0.0
			_threw = false

	# ----- stamina -----
	if state == "sprint":
		stamina = max(0.0, stamina - 20.0 * delta)
		if stamina <= 0.0:
			_sprint_lock = true
	elif state != "slide":
		stamina = min(100.0, stamina + (14.0 if state == "aim" and move_dir.length() > 0.1 else 22.0) * delta)
	if _sprint_lock and stamina > 30.0:
		_sprint_lock = false

	# ----- movimento -----
	var target_vel := Vector3.ZERO
	match state:
		"sprint":
			target_vel = move_dir * SPRINT_SPEED
		"slide":
			var k := _slide_t / SLIDE_TIME
			var sp: float = lerp(WALK_SPEED * 0.6, SLIDE_SPEED, k * k)
			target_vel = _slide_dir * sp
		"throw":
			target_vel = move_dir * WALK_SPEED * 0.6
		_:
			var sp_walk := CROUCH_SPEED if crouching else WALK_SPEED
			target_vel = move_dir * sp_walk * (0.75 if is_reloading() else 1.0) * (AIM_SPEED_FACTOR if aiming else 1.0)
	if airborne:
		target_vel *= 0.85 # no ar o soldado quase não muda de direção
	var vy := velocity.y
	if state == "slide":
		velocity = Vector3(target_vel.x, 0.0, target_vel.z)
	else:
		var hv := Vector3(velocity.x, 0, velocity.z).move_toward(target_vel, ACCEL * delta)
		velocity = Vector3(hv.x, 0.0, hv.z)
	if airborne:
		velocity.y = vy - GRAVITY * delta
	if shoulder:
		if airborne:
			HighwayArena.move_in_air(self)
			if is_on_floor():
				airborne = false
		else:
			HighwayArena.move_on_road(self)
		shoulder.follow(self, delta, main._trauma)
		aim_dir = -shoulder.horizontal().z
		var sight := aim_point - (global_position + Vector3.UP * gun_height())
		var elevation := atan2(sight.y, Vector2(sight.x, sight.z).length())
		rig.aim_pitch = clampf(rad_to_deg(elevation), -45.0, 45.0) if state == "aim" else 0.0
		flashlight.position.y = gun_height() + 0.15
		flashlight.rotation.x = elevation - 0.06
	else:
		move_and_slide()
		if airborne:
			global_position.y = maxf(0.0, global_position.y)
			# pousa ao tocar o chão (ou o teto baixo do mapa visto de cima)
			if velocity.y <= 0.0 and (is_on_floor() or global_position.y <= LAND_HEIGHT):
				airborne = false
				velocity.y = 0.0
				global_position.y = 0.0
		else:
			global_position.y = 0.0

	# ----- rotação -----
	var face := aim_dir
	if state == "sprint" or state == "slide":
		face = _slide_dir if state == "slide" else (move_dir.normalized() if move_dir.length() > 0.1 else aim_dir)
	var want_yaw := atan2(-face.x, -face.z)
	if shoulder and state == "aim":
		rotation.y = want_yaw
	else:
		rotation.y = lerp_angle(rotation.y, want_yaw, 1.0 - exp(-delta * (10.0 if state == "sprint" else 22.0)))

	# ----- tiro -----
	_fire_cd -= delta
	spread_bonus = move_toward(spread_bonus, 0.0, delta * 8.0)
	var w: Dictionary = WEAPONS[weapon]
	var trigger: bool = not locked and not grenade_slot and (Input.is_action_pressed("shoot") if w["auto"] else Input.is_action_just_pressed("shoot"))
	if trigger and state == "aim":
		if is_reloading():
			pass
		elif ammo[weapon] <= 0:
			if Input.is_action_just_pressed("shoot"):
				main.sfx.play("click", -9.0)
				_start_reload()
		elif _fire_cd <= 0.0:
			_shoot()

	# ----- visual -----
	var local_v := global_transform.basis.inverse() * velocity
	rig.move_local = Vector2(local_v.x, -local_v.z).normalized()
	rig.move_speed = Vector2(velocity.x, velocity.z).length()
	if state == "aim" and is_reloading():
		rig.state = "reload"
	else:
		rig.state = state
	rig.crouching = crouching and (state == "aim" or state == "throw")
	rig.airborne = airborne
	rig.grenade_ready = grenade_slot and grenades > 0
	rig.throw_progress = clamp(_throw_t / 0.5, 0.0, 1.0)
	rig.update_rig(delta)
	flashlight.visible = state == "aim" or state == "throw"

## Cápsula menor agachado, para passar por baixo de obstáculo baixo.
func _update_capsule(delta: float) -> void:
	var want: float = CROUCH_HEIGHT if crouching else STAND_HEIGHT
	_capsule.height = move_toward(_capsule.height, want, delta * 4.0)
	_shape.position.y = _capsule.height * 0.5

## Verdadeiro se há espaço para levantar (nada encostando na cabeça).
func _has_headroom() -> bool:
	var tall := CapsuleShape3D.new()
	tall.radius = _capsule.radius
	tall.height = STAND_HEIGHT - 0.1 # um dedo mais curta: senão a própria cápsula encosta no chão
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = tall
	query.collision_mask = 1
	query.transform = Transform3D(Basis.IDENTITY, global_position + Vector3.UP * (STAND_HEIGHT * 0.5 + 0.06))
	query.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()

func _unhandled_input(event: InputEvent) -> void:
	if not dead and not controls_locked and event.is_action_pressed("weapon_next"):
		var cur := GRENADE_SLOT if grenade_slot else weapon
		var i := WEAPON_ORDER.find(cur)
		_switch(WEAPON_ORDER[(i + 1) % WEAPON_ORDER.size()])

## Escolhe uma arma ou a granada (GRENADE_SLOT): o botão esquerdo atira ou arremessa.
func _switch(w: String) -> void:
	if state == "throw":
		return
	if w == GRENADE_SLOT:
		if grenade_slot:
			return
		_last_gun = weapon
		grenade_slot = true
		_fire_cd = 0.25
		main.sfx.play("click", -12.0)
		return
	if w == weapon and not grenade_slot:
		return
	grenade_slot = false
	weapon = w
	_reload_t = 0.0
	_fire_cd = 0.25
	rig.set_weapon(w)
	main.sfx.play("click", -12.0)

func _start_reload() -> void:
	if _reload_t > 0.0:
		return
	var w: Dictionary = WEAPONS[weapon]
	if ammo[weapon] >= w["mag"]:
		return
	if reserve[weapon] == 0:
		return
	_reload_t = w["reload"]
	main.sfx.play("reload", -5.0)

func _finish_reload() -> void:
	var w: Dictionary = WEAPONS[weapon]
	var need: int = w["mag"] - ammo[weapon]
	if reserve[weapon] < 0:
		ammo[weapon] = w["mag"]
	else:
		var take: int = min(need, reserve[weapon])
		ammo[weapon] += take
		reserve[weapon] -= take
	_reload_t = 0.0

## Dano de uma bolinha da shotgun pela distância: inteiro até "falloff", caindo até "falloff_min".
static func pellet_damage(w: Dictionary, dist: float) -> float:
	var near: float = w.get("falloff", 0.0)
	if near <= 0.0 or dist <= near:
		return w["dmg"]
	var far: float = w.get("falloff_end", near + 20.0)
	var k: float = clampf((dist - near) / maxf(far - near, 0.01), 0.0, 1.0)
	return w["dmg"] * lerpf(1.0, w.get("falloff_min", 0.3), k)

func _shoot() -> void:
	var w: Dictionary = WEAPONS[weapon]
	_fire_cd = w["rate"]
	ammo[weapon] -= 1
	var muzzle := rig.get_muzzle_transform()
	var origin := global_position + Vector3(0, gun_height(), 0)
	var to_aim := aim_point - origin
	if not shoulder:
		to_aim.y = 0.0
	var base_dir := to_aim.normalized() if to_aim.length() > 0.5 else -global_transform.basis.z
	var moving := Vector2(velocity.x, velocity.z).length() > 1.0
	var steady := 0.55 if crouching else 1.0 # agachado a mira fica mais firme
	if aiming:
		steady *= AIM_SPREAD_FACTOR # mirando no botão direito a arma fecha o grupo
	var spread_deg: float = (w["spread"] * (1.6 if moving else 1.0) + spread_bonus) * steady
	if shoulder:
		spread_deg *= 0.35
	var pellets: int = w.get("pellets", 1)
	var pellet_spread: float = w.get("pellet_spread", 0.0) * steady
	for i in pellets:
		var dir := base_dir.rotated(Vector3.UP, deg_to_rad(randf_range(-spread_deg, spread_deg)))
		if pellets > 1:
			# as bolinhas abrem em leque e também um pouco pra cima e pra baixo
			dir = dir.rotated(Vector3.UP, deg_to_rad(randf_range(-pellet_spread, pellet_spread)))
			dir = dir.rotated(base_dir.cross(Vector3.UP).normalized(), deg_to_rad(randf_range(-pellet_spread, pellet_spread) * 0.5))
		_fire_ray(w, origin, dir, muzzle, i % 3 == 0)
	spread_bonus = min(spread_bonus + (2.4 if pellets > 1 else 0.8), 6.0)
	main.fx.muzzle_flash(muzzle)
	main.sfx.play(w["sound"], -5.0 if w["auto"] else 0.0) # automáticas atiram muito: um pouco mais baixo
	if pellets > 1:
		_pump_later()
	main.shake(clampf(float(w["recoil"]) * 0.3, 0.1, 0.34))
	rig.recoil = min(rig.recoil + w["recoil"], 1.0)
	fired.emit()
	if ammo[weapon] <= 0:
		_start_reload()

## Som de bombear a shotgun, logo depois do estouro (e só se o soldado ainda estiver vivo).
func _pump_later() -> void:
	var t := get_tree().create_timer(0.26, false)
	t.timeout.connect(func() -> void:
		if is_instance_valid(self) and not dead:
			main.sfx.play("pump", -7.0))

## Um raio de tiro. "visible_tracer" deixa só o primeiro traçante de cada disparo da shotgun.
func _fire_ray(w: Dictionary, origin: Vector3, dir: Vector3, muzzle: Transform3D, visible_tracer: bool) -> void:
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(origin, origin + dir * 70.0, 1 | 4)
	q.exclude = [get_rid()]
	var hit := space.intersect_ray(q)
	var end := origin + dir * 70.0
	var wall_normal := Vector3.ZERO
	var surface := "metal"
	if hit:
		end = hit["position"]
		var col: Object = hit["collider"]
		if col and col.has_method("take_damage"):
			col.take_damage(pellet_damage(w, origin.distance_to(end)), Vector3(dir.x, 0, dir.z).normalized(), end, w.get("gauge12", false))
			hit_enemy.emit()
		else:
			wall_normal = hit["normal"]
			if col and col.has_meta("surface"):
				surface = col.get_meta("surface")
	if visible_tracer:
		main.fx.tracer(Tracer.safe_start(muzzle.origin, end, dir), end, weapon, wall_normal, surface)

func _release_grenade() -> void:
	grenades -= 1
	var start := global_position + global_transform.basis * Vector3(-0.25, 1.9, -0.3)
	var target := aim_point
	target.y = global_position.y if shoulder else 0.0
	var flat := target - global_position
	flat.y = 0.0
	if flat.length() > 18.0:
		target = global_position + flat.normalized() * 18.0
	if shoulder:
		var hit := HighwayArena.ground_below(self, target, 3.0, 12.0)
		if not hit.is_empty():
			target.y = hit.position.y
		var cast := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * gun_height(), start, 1)
		if not get_world_3d().direct_space_state.intersect_ray(cast).is_empty():
			start = global_position + Vector3.UP * gun_height()
	var t: float = clamp(flat.length() / 13.0, 0.45, 1.1)
	var g := 9.8
	var v := (target - start) / t
	v.y = ((target.y + 0.15) - start.y + 0.5 * g * t * t) / t
	main.spawn_grenade(start, v)
	main.sfx.play("whoosh", -18.0)
	if grenades <= 0 and grenade_slot:
		grenade_slot = false # acabou a granada: volta para a arma que estava na mão

func take_damage(amount: float) -> void:
	if dead:
		return
	health -= amount
	_since_hurt = 0.0
	hurt.emit(amount)
	main.sfx.play("hurt", -4.0)
	if health <= 0.0:
		health = 0.0
		dead = true
		state = "dead"
		rig.play_once("Death", 0.1)
		died.emit()

## Munição de reserva de uma arma. Devolve quanto entrou de verdade (0 = já estava cheia).
func add_ammo(gun: String, amount: int) -> int:
	if reserve[gun] < 0:
		return 0
	var before: int = reserve[gun]
	reserve[gun] = mini(max_reserve[gun], before + amount)
	return reserve[gun] - before

func heal(amount: float) -> void:
	health = minf(max_health, health + amount)

## Verdadeiro se a reserva desta arma está abaixo da fração pedida (usado pelos drops).
func needs_ammo(gun: String, fraction := 0.6) -> bool:
	return reserve[gun] >= 0 and float(reserve[gun]) < float(max_reserve[gun]) * fraction
