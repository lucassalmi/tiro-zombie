class_name ShoulderCamera
extends Camera3D
## Câmera sobre o ombro. A esfera cobre a lente inclusive durante giros junto ao muro.

const RADIUS := 0.21
const MARGIN := 0.06
const SENSITIVITY := 0.0023
const ARM := Vector3(0.67, 0.23, 2.95)
const SHOULDER := Vector3(0.40, 0.12, 0.0)
const BASE_FOV := 59.0
const SPRINT_FOV := 65.0
const AIM_FOV := 42.0 ## mirando no botão direito (arma sem luneta)
const MAX_PITCH := deg_to_rad(52.0)
const MIN_PITCH := deg_to_rad(-66.0)

var yaw := deg_to_rad(10.0)
var pitch := deg_to_rad(-5.0)
var extension := ARM.length()
var _height := 1.48
var _opacity := 1.0
var _parts: Array[Node] = []
var _probe := PhysicsShapeQueryParameters3D.new()

func _init() -> void:
	fov = BASE_FOV
	near = 0.045
	far = 350.0
	var sphere := SphereShape3D.new()
	sphere.radius = RADIUS
	_probe.shape = sphere
	_probe.collision_mask = 1

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		turn(event.screen_relative)

## Gira a câmera. Com a luneta aberta (fov menor) o mouse fica mais lento na mesma proporção.
func turn(pixels: Vector2) -> void:
	var speed := SENSITIVITY * clampf(fov / BASE_FOV, 0.3, 1.1)
	yaw = wrapf(yaw - pixels.x * speed, -PI, PI)
	pitch = clampf(pitch - pixels.y * speed, MIN_PITCH, MAX_PITCH)

func horizontal() -> Basis:
	return Basis(Vector3.UP, yaw)

func follow(soldier: Player, delta: float, trauma: float) -> void:
	var low := soldier.crouching or soldier.state == "slide" or soldier.dead
	_height = lerpf(_height, 0.94 if low else 1.48, 1.0 - exp(-delta * 14.0))
	var pivot := soldier.global_position + Vector3.UP * _height
	var shake := trauma * trauma * 0.05
	var basis_view := horizontal() * Basis(Vector3.RIGHT, pitch + randf_range(-shake, shake))
	var space := get_world_3d().direct_space_state
	# Guarda espaço lateral para a mira. Num canto estreito esse deslocamento
	# também encolhe, antes de medir quanto a câmera pode recuar.
	var side := basis_view * SHOULDER
	side = side.limit_length(_safe_length(space, pivot, side))
	var back := basis_view * ARM - side
	var limit := _safe_length(space, pivot + side, back) / back.length()
	var recover := 1.0 - exp(-delta * 8.0)
	var amount := minf(limit, lerpf(extension / ARM.length(), 1.0, recover))
	var offset := side + back * amount
	# A diagonal até o soldado também precisa ficar livre, mesmo numa quina.
	var safe := _safe_length(space, pivot, offset)
	var scale_back := minf(1.0, safe / maxf(offset.length(), 0.001))
	offset *= scale_back
	extension = amount * ARM.length() * scale_back
	global_transform = Transform3D(basis_view, pivot + offset)
	_fade_soldier(soldier, offset, basis_view)
	soldier.aim_point = sight_point(space, soldier)
	var want_fov := SPRINT_FOV if soldier.state == "sprint" else BASE_FOV
	if soldier.aiming:
		var zoom := soldier.zoom_factor()
		want_fov = zoom if zoom > 0.0 else AIM_FOV
	fov = lerpf(fov, want_fov, 1.0 - exp(-delta * (9.0 if soldier.aiming else 7.0)))

func _fade_soldier(soldier: Player, offset: Vector3, view: Basis) -> void:
	var depth := offset.dot(view.z)
	var side_space := clampf(offset.dot(view.x) / SHOULDER.x, 0.0, 1.0)
	var opacity := smoothstep(0.45, lerpf(1.7, 0.94, side_space), depth)
	if is_equal_approx(opacity, _opacity):
		return
	_opacity = opacity
	soldier.rig.visible = opacity > 0.0
	if _parts.is_empty():
		_parts = soldier.rig.find_children("*", "GeometryInstance3D", true, false)
	for mesh in _parts:
		mesh.transparency = 1.0 - opacity

func _safe_length(space: PhysicsDirectSpaceState3D, pivot: Vector3, offset: Vector3) -> float:
	if offset.is_zero_approx():
		return 0.0
	_probe.transform = Transform3D(Basis.IDENTITY, pivot)
	_probe.motion = offset
	var safe := space.cast_motion(_probe)[0] * offset.length()
	# Um raio central também intercepta grades e faces finas vistas de costas.
	var ray := PhysicsRayQueryParameters3D.create(pivot, pivot + offset, 1)
	var hit := space.intersect_ray(ray)
	if not hit.is_empty():
		safe = minf(safe, pivot.distance_to(hit.position) - RADIUS)
	if safe < offset.length():
		return maxf(0.0, safe - MARGIN)
	return safe

## A câmera escolhe o ponto central. O disparo parte do corpo e verifica a cobertura de novo.
func sight_point(space: PhysicsDirectSpaceState3D, soldier: Player) -> Vector3:
	var front := -global_basis.z
	var end := global_position + front * 100.0
	var ray := PhysicsRayQueryParameters3D.create(global_position, end, 1 | 4)
	var hit := space.intersect_ray(ray)
	if not hit.is_empty() and (hit.position - soldier.global_position).dot(-horizontal().z) > 0.05:
		return hit.position
	return end
