class_name SporeJets
extends RefCounted
## Os jatos de esporos dos brotos dos ombros do Rei dos Esporos (foto 3 do Lucas): 4 emissores, 2 por ombro, cada um
## preso ao osso que mais mexe a pele naquele ponto, então acompanham o corpo em todas as animações. A fumaça fica
## no mundo (`local_coords = false`): quando ele anda, vira rastro.

const NODE_NAME := "JatosEsporos"
const AMOUNT := 14
const LIFETIME := 1.4
const SPEED := 2.0 # m/s, saindo
const SPREAD_DEG := 12.0
const RAGE_SPEED := 1.5 # na fúria saem tantas vezes mais rápidos
const SIZE_START := 0.15
const SIZE_END := 0.7
const COLOR := Color(0.55, 0.85, 0.35, 0.55)
const GLOW := Color(0.30, 0.65, 0.10) # o brilho próprio, para aparecer na noite fechada

## Medidos pelo Opus no Blender, no espaço da raiz sem escala, olhando para +Z. `s` é +1 do lado esquerdo do
## modelo e -1 do direito. [osso, ponto, direção]
const TABLE: Array[Array] = [
	["Shoulder", Vector3(0.25, 1.69, 0.05), Vector3(0.35, 1.0, -0.25)], # o broto enrolado em cima do ombro: para cima, um pouco para fora e para trás
	["Arm", Vector3(0.30, 1.68, 0.17), Vector3(1.0, 0.7, 0.15)], # o cacho de espinhos na frente do ombro: para fora e para cima
]

static var _material: StandardMaterial3D
static var _mesh: QuadMesh
static var _curve: Curve
static var _ramp: Gradient

## Monta os 4 (apagados). Chame depois de pôr a escala no modelo. Devolve o primeiro.
static func attach(model_root: Node3D, skeleton: Skeleton3D) -> Node3D:
	var first: Node3D
	var scale := model_root.scale.x
	var n := 0
	for side in ["Left", "Right"]:
		var s := 1.0 if side == "Left" else -1.0
		for row in TABLE:
			var bone := skeleton.find_bone("mixamorig_%s%s" % [side, row[0]])
			if bone < 0:
				continue
			var point: Vector3 = row[1]
			var dir: Vector3 = row[2]
			point.x *= s
			dir.x *= s
			dir = dir.normalized()
			var holder := BoneAttachment3D.new()
			holder.name = "%s_%d" % [NODE_NAME, n]
			skeleton.add_child(holder)
			holder.bone_name = skeleton.get_bone_name(bone)
			var jet := _emitter()
			# o ponto e a direção no espaço do osso; o nó leva 1/escala para a fumaça sair do tamanho certo
			var at := ZombieEyeBeam.to_bone_rest(model_root, skeleton, bone, point)
			var along := (ZombieEyeBeam.to_bone_rest(model_root, skeleton, bone, point + dir) - at).normalized()
			var side_axis := along.cross(Vector3.UP if absf(along.dot(Vector3.UP)) < 0.9 else Vector3.RIGHT).normalized()
			var basis := Basis(side_axis, along, side_axis.cross(along).normalized())
			jet.transform = Transform3D(basis.scaled(Vector3.ONE / scale), at)
			holder.add_child(jet)
			if first == null:
				first = holder
			n += 1
	return first

static func emitters(model_root: Node3D) -> Array[CPUParticles3D]:
	var out: Array[CPUParticles3D] = []
	for h in model_root.find_children(NODE_NAME + "_*", "BoneAttachment3D", true, false):
		for c in h.get_children():
			if c is CPUParticles3D:
				out.append(c)
	return out

static func set_on(model_root: Node3D, on: bool) -> void:
	for e in emitters(model_root):
		if on:
			e.visible = true
		e.emitting = on

## Na fúria os jatos saem mais rápidos e a cor escurece, como a névoa.
static func set_rage(model_root: Node3D, on: bool) -> void:
	var color := COLOR
	if on:
		color = Color(COLOR.r * SporeFog.RAGE_DARKEN, COLOR.g * SporeFog.RAGE_DARKEN, COLOR.b * SporeFog.RAGE_DARKEN, COLOR.a)
	for e in emitters(model_root):
		e.initial_velocity_min = SPEED * (RAGE_SPEED if on else 1.0)
		e.initial_velocity_max = e.initial_velocity_min
		e.color = color

static func _emitter() -> CPUParticles3D:
	if _material == null:
		_material = StandardMaterial3D.new() # iluminado e transparente
		_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		_material.billboard_keep_scale = true
		_material.vertex_color_use_as_albedo = true
		_material.albedo_texture = Fx.shared_soft_texture()
		_material.emission_enabled = true
		_material.emission = GLOW
		_material.emission_energy_multiplier = 1.6
		_mesh = QuadMesh.new()
		_mesh.size = Vector2.ONE
		_mesh.material = _material
		_curve = Curve.new()
		_curve.add_point(Vector2(0.0, SIZE_START))
		_curve.add_point(Vector2(1.0, SIZE_END))
		_ramp = Gradient.new()
		_ramp.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
		_ramp.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	var p := CPUParticles3D.new()
	p.amount = AMOUNT
	p.lifetime = LIFETIME
	p.lifetime_randomness = 0.3
	p.local_coords = false
	p.emitting = false
	p.visible = false # apagado, desenha lixo no Vulkan: aparece ao ligar
	p.mesh = _mesh
	p.direction = Vector3.UP
	p.spread = SPREAD_DEG
	p.initial_velocity_min = SPEED
	p.initial_velocity_max = SPEED
	p.gravity = Vector3(0.0, 0.3, 0.0)
	p.damping_min = 0.8
	p.damping_max = 1.2
	p.scale_amount_curve = _curve
	p.color = COLOR
	p.color_ramp = _ramp
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.layers = ZombieLook.RENDER_LAYER
	return p
