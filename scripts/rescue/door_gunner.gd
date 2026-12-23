class_name DoorGunner
extends Node3D
## O atirador do helicóptero: sentado na porta atira nos infectados que vêm, abaixa a M4 no pouso, desce e fica de pé ao lado
## da porta, atirando. É só desenho (o boneco não tem colisão e os infectados não vão atrás dele) e o tiro é direto:
## o rastro é só o desenho, então nunca acerta o soldado nem passa pela parede. Peças da prévia da cena final.

const SOURCE := "atirador" # o `last_hit_by` das mortes dele: o `main` não soma nas MORTES
const DAMAGE := 24.0 # a M4 do soldado continua mais forte
const BURST := 4
const RATE := 8.0 # tiros por segundo dentro da rajada
const PAUSE := 0.6 # do último tiro de uma rajada ao primeiro da outra
const SEAT_AIM_T := 6.05 # o quadro da subida_atirador em que ele está sentado na porta, mirando
const SEAT_LOWER_T := 8.6 # dali até o fim (12,6 s) ele abaixa a M4
const SEAT_TURN_DEG := 35.0 # o quanto o corpo gira no assento
const STAND_TURN_DEG := 50.0 # e de pé
const TURN_BACK := 0.3 # s para o corpo voltar a olhar para fora
const SOUND_DB := -7.0 # a M4 dele na cena final
const GAME_SOUND_DB := 0.0 # na partida: o som ainda cai com a distância
const CLEAR_OF_SOLDIER := 0.7 # m: o rastro nunca passa mais perto do soldado que isto
const AIM_EVERY := 0.15 # s entre uma procura de alvo e outra
const TURN_RATE := 6.0
const TURN_BACK_RATE := 12.0
const SEAT_ANIM := "r/subida_atirador"
const DESCENT_ANIM := "r/descida_atirador"
const IDLE_ANIM := "m/Idle_Gun"

signal shot(target: Zombie)

var rig: SoldierRig
var mount: GunMount
var mode := ""

var _main: Node
var _heli: Helicopter
var _giro := Helicopter.STAND_GIRO
var _mode_time := 0.0
var _cool := 0.0
var _burst_i := 0
var _target: Zombie
var _aim_clock := 0.0

## Monta o boneco preso ao helicóptero (que já tem de estar na árvore), de pé, com a M4 nas mãos.
func setup(main: Node, heli: Helicopter) -> void:
	_main = main
	_heli = heli
	heli.add_child(self)
	rig = SoldierRig.new()
	add_child(rig)
	RescuePuppet.make(rig)
	RescuePuppet.add_anims(rig, ["subida_atirador", "descida_atirador"] as Array[String], [] as Array[String])
	mount = GunMount.attach(rig, self)
	mount.set_mode("hands")
	set_mode("standing")

func set_mode(m: String) -> void:
	assert(m in ["seated", "lowering", "descending", "standing"], "modo desconhecido: " + m)
	var was := mode
	mode = m
	_mode_time = 0.0
	_target = null
	_cool = 0.0
	_burst_i = 0
	match m:
		"seated":
			_giro = Helicopter.CLIMB_GIRO
			_place()
			rig.anim.speed_scale = 1.0
			rig.anim.play(SEAT_ANIM)
			rig.anim.seek(SEAT_AIM_T, true)
			rig.anim.pause()
		"lowering":
			if was != "seated": # o corpo já está olhando para fora quando vem direto do assento (ele volta em TURN_BACK)
				_giro = Helicopter.CLIMB_GIRO
			_place()
			rig.anim.speed_scale = 1.0
			rig.anim.play(SEAT_ANIM)
			rig.anim.seek(SEAT_LOWER_T, true)
		"descending":
			_giro = Helicopter.STAND_GIRO
			_place()
			rig.anim.speed_scale = 1.0
			rig.anim.play(DESCENT_ANIM)
			rig.anim.seek(0.0, true)
		"standing":
			_giro = Helicopter.STAND_GIRO
			_place()
			rig.anim.speed_scale = 1.0
			rig.anim.play(IDLE_ANIM)
			rig.anim.seek(0.0, true)

func _place() -> void:
	var root := Helicopter.CLIMB_ROOT if mode in ["seated", "lowering"] else Helicopter.STAND_ROOT
	rig.transform = RescuePuppet.root_xf(root, _giro)

func _shoots() -> bool:
	return mode == "seated" or mode == "standing"

func _process(delta: float) -> void:
	if rig == null or _main == null:
		return
	_mode_time += delta
	if mode == "descending" and _mode_time >= rig.anim.get_animation(DESCENT_ANIM).length:
		set_mode("standing")
	_aim_clock -= delta
	if _shoots():
		if _target == null or not is_instance_valid(_target) or not _eligible(_target):
			_target = null
			if _aim_clock <= 0.0:
				_aim_clock = AIM_EVERY
				_target = _search()
		if _target != null:
			if tick_burst(delta):
				fire_at(_target, DAMAGE)
				if _burst_i == 0: # acabou a rajada: procura outro na próxima
					_target = null
		else:
			_burst_i = 0
			_cool = 0.0
	_turn_body(delta)

func _eligible(z: Zombie) -> bool:
	return z.state == "chase" or z.state == "attack"

func _facing() -> Vector3:
	return _heli.global_transform.basis * Vector3.RIGHT # para fora da porta

func _arc() -> float:
	return SEAT_TURN_DEG if mode == "seated" else STAND_TURN_DEG

func _search() -> Zombie:
	var soldier: Node3D = _main.player
	return pick_target(_main.cam, get_tree().get_nodes_in_group("zombies"), soldier.global_position, mount.muzzle(), _facing(), _arc())

## Vira o corpo para o alvo, de leve (o cano é quem mira); sem alvo, olha para fora.
func _turn_body(delta: float) -> void:
	if mode == "descending":
		return
	var base := Helicopter.CLIMB_GIRO if mode in ["seated", "lowering"] else Helicopter.STAND_GIRO
	var turn := SEAT_TURN_DEG if mode in ["seated", "lowering"] else STAND_TURN_DEG
	var want := base
	var rate := TURN_BACK_RATE
	if mode != "lowering" and _target != null and is_instance_valid(_target):
		var inv := _heli.global_transform.affine_inverse()
		var root := Helicopter.CLIMB_ROOT if mode == "seated" else Helicopter.STAND_ROOT
		var to_local := inv * _target.global_position - root
		var barrel_local := _heli.global_transform.basis.inverse() * mount.gun.global_basis.x
		var barrel_yaw := rad_to_deg(atan2(barrel_local.x, barrel_local.z))
		var target_yaw := rad_to_deg(atan2(to_local.x, to_local.z))
		want = clampf(_giro + wrapf(target_yaw - barrel_yaw, -180.0, 180.0), base - turn, base + turn)
		rate = TURN_RATE
	_giro = lerpf(_giro, want, 1.0 - exp(-delta * rate))
	_place()

## O relógio das rajadas: `true` no quadro de cada tiro. BURST tiros a cada 1/RATE s e PAUSE s depois do último.
func tick_burst(delta: float) -> bool:
	_cool -= delta
	if _cool > 0.0:
		return false
	_burst_i += 1
	if _burst_i >= BURST:
		_burst_i = 0
		_cool = PAUSE
	else:
		_cool += 1.0 / RATE
	return true

func fire_at(target: Zombie, damage: float, style := "rifle") -> void:
	shoot(_main, mount.muzzle(), target, Vector3.ZERO, damage, style, GAME_SOUND_DB, true, mount.pivot_frame(), mount.muzzle_node())
	shot.emit(target)

## O vivo (chase ou attack) na tela e dentro do arco (em graus, dos dois lados de `facing`, no chão), o mais perto do soldado.
## Fica de fora quem, para ser acertado, faria o rastro passar a menos de CLEAR_OF_SOLDIER do soldado.
static func pick_target(cam: Camera3D, zombies: Array, soldier: Vector3, from: Vector3, facing: Vector3, arc_deg: float) -> Zombie:
	var f := Vector3(facing.x, 0.0, facing.z).normalized()
	var best: Zombie = null
	var best_d := INF
	var s2 := Vector2(soldier.x, soldier.z)
	var f2 := Vector2(from.x, from.z)
	for node in zombies:
		var z := node as Zombie
		if z == null or not is_instance_valid(z) or not (z.state == "chase" or z.state == "attack"):
			continue
		var zp := z.global_position
		if not BossScreen.on_screen(cam, zp + Vector3(0, 1.0, 0)):
			continue
		var to := Vector3(zp.x - from.x, 0.0, zp.z - from.z)
		if to.length() > 0.01 and rad_to_deg(f.angle_to(to)) > arc_deg:
			continue
		var z2 := Vector2(zp.x, zp.z)
		if _dist_to_segment(s2, f2, z2) < CLEAR_OF_SOLDIER:
			continue
		var d := Vector2(zp.x, zp.z).distance_to(s2)
		if d < best_d:
			best_d = d
			best = z
	return best

static func _dist_to_segment(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var len2 := ab.length_squared()
	if len2 < 0.000001:
		return p.distance_to(a)
	var k := clampf((p - a).dot(ab) / len2, 0.0, 1.0)
	return p.distance_to(a + ab * k)

## **O** tiro do atirador: clarão na boca da arma, rastro do cano até o alvo, som e o dano. Sem alvo, o rastro vai até
## `ground` e solta o pó de tiro no chão. Com `gun` (o `pivot_frame` do atirador) sai também o estojo. Devolve `true` quando o tiro matou.
static func shoot(main: Node, muzzle: Vector3, target: Zombie, ground: Vector3, damage: float, style := "rifle", volume_db := SOUND_DB, positional := true, gun := Transform3D.IDENTITY, muzzle_node: Node3D = null) -> bool:
	var to := ground
	if target != null:
		to = target.global_position + Vector3(0, randf_range(1.05, 1.45), 0) + Vector3(randf_range(-0.15, 0.15), 0, randf_range(-0.15, 0.15))
	if to == Vector3.ZERO:
		return false
	var dir := (to - muzzle).normalized()
	main.fx.muzzle_flash(Transform3D(Tracer.aim_basis(dir), muzzle), "rifle", muzzle_node) # na linha do risco, não da arma
	if gun != Transform3D.IDENTITY:
		main.fx.casings.eject("rifle", gun)
	if positional:
		main.sfx.play_at("rifle", muzzle, volume_db)
	else:
		main.sfx.play("rifle", volume_db)
	if target == null:
		main.fx.tracer(Tracer.safe_start(muzzle, to, dir), to, style, Vector3.UP, "stone", muzzle_node)
		return false
	main.fx.tracer(Tracer.safe_start(muzzle, to, dir), to, style, Vector3.ZERO, "metal", muzzle_node)
	var was_alive := target.state != "dead"
	target.take_damage(damage, dir, to, 1.6, SOURCE)
	return was_alive and target.state == "dead"
