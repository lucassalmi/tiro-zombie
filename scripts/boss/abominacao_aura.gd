class_name AbominacaoAura
extends Node3D
## O que só a luta tem em volta da Abominação: brasas vermelhas subindo do corpo e uma luz fraca perto dos pés,
## pulsando. A força também vale para a aura da pele (AbominacaoLook.set_aura).

const STRENGTH := 1.0
const STRENGTH_CHARGE := 2.2
const EMBERS := 24
const EMBER_SHARE := 0.55 # fração das brasas andando; na investida vão todas
const EMBER_LIFE := 1.5
const EMBER_SIZE := 0.09
const EMBER_COLOR := Color(3.0, 0.7, 0.15)
const EMBER_BOX := Vector3(0.55, 0.8, 0.45) # meias medidas, em volta do meio do corpo
const EMBER_HEIGHT := 1.3
const LIGHT_COLOR := Color(1.0, 0.12, 0.05)
const LIGHT_ENERGY := 0.9
const LIGHT_RANGE := 3.5
const LIGHT_HEIGHT := 0.45
const PULSE_SPEED := 2.4 # o mesmo da aura da pele (aura.gdshader)

var strength := STRENGTH
var embers: GPUParticles3D
var light: OmniLight3D
var _time := 0.0

func _ready() -> void:
	embers = _make_embers()
	add_child(embers)
	light = OmniLight3D.new()
	light.light_color = LIGHT_COLOR
	light.omni_range = LIGHT_RANGE
	light.shadow_enabled = false
	light.position.y = LIGHT_HEIGHT
	light.visible = false
	add_child(light)
	set_process(false)

## `alive`: acesa; `charging`: mais forte.
func set_mode(alive: bool, charging: bool) -> void:
	strength = (STRENGTH_CHARGE if charging else STRENGTH) if alive else 0.0
	if alive:
		embers.visible = true # só aparece no primeiro uso; depois as brasas que sobraram terminam sozinhas
	embers.emitting = alive
	embers.amount_ratio = 1.0 if charging else EMBER_SHARE
	light.visible = alive
	set_process(alive)
	_pulse()

func _process(delta: float) -> void:
	_time += delta
	_pulse()

func _pulse() -> void:
	light.light_energy = LIGHT_ENERGY * strength * (0.8 + 0.2 * sin(_time * PULSE_SPEED))

func _make_embers() -> GPUParticles3D:
	var move := ParticleProcessMaterial.new()
	move.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	move.emission_box_extents = EMBER_BOX
	move.direction = Vector3.UP
	move.spread = 35.0
	move.initial_velocity_min = 0.3
	move.initial_velocity_max = 0.9
	move.gravity = Vector3(0, 0.6, 0) # sobem
	move.scale_min = 0.5
	move.scale_max = 1.2
	var fade := Curve.new()
	fade.add_point(Vector2(0.0, 1.0))
	fade.add_point(Vector2(1.0, 0.0))
	var curve := CurveTexture.new()
	curve.curve = fade
	move.scale_curve = curve
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.billboard_keep_scale = true
	mat.albedo_color = EMBER_COLOR
	mat.albedo_texture = _round_dot()
	var quad := QuadMesh.new()
	quad.size = Vector2(EMBER_SIZE, EMBER_SIZE)
	quad.material = mat
	var p := GPUParticles3D.new()
	p.amount = EMBERS
	p.lifetime = EMBER_LIFE
	p.local_coords = false
	p.process_material = move
	p.draw_pass_1 = quad
	p.position.y = EMBER_HEIGHT
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-3, -2, -3), Vector3(6, 6, 6))
	p.emitting = false
	p.visible = false
	return p

## Brasa redonda e macia (sem isto o quadrado aparece).
func _round_dot() -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	g.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.8), Color(1, 1, 1, 0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 32
	t.height = 32
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	return t
