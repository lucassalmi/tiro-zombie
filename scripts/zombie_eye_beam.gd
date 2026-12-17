class_name ZombieEyeBeam
extends RefCounted
## Feixe vermelho curtinho saindo dos olhos do magro (o corredor). Aceso enquanto persegue ou rasteja;
## aceso, ele também levanta o rosto (ZombieHeadRaise), para a câmera de cima ver os olhos.

const NODE_NAME := "FeixeOlhos"
# Onde ficam os olhos, em frações da altura do corpo (medidas pelos pixels acesos de pele_brilho.png).
const EYE_HEIGHT := 0.954
const EYE_SIDE := 0.0198 # para cada lado
const EYE_FORWARD := 0.052 # a face do olho, à frente do centro do corpo
# O cone, em metros do mundo.
const LENGTH := 0.02 # 2 cm (pedido do Lucas em 17/12)
const TIP_RADIUS := 0.002
const HALF_ANGLE_DEG := 15.0
const TILT_DEG := 10.0 # para baixo
const COLOR := Color(0.82, 0.16, 0.10)
const STRENGTH := 1.5
const SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 beam_color : source_color = vec3(0.82, 0.16, 0.10);
uniform float strength = 1.5;
uniform float height = 0.02;
varying float along; // 0 no olho, 1 na boca do cone
void vertex() {
	along = 0.5 - VERTEX.y / height;
}
void fragment() {
	float fade = (1.0 - along) * (1.0 - along);
	ALBEDO = beam_color * strength * fade * abs(dot(NORMAL, VIEW));
}
"""

static var _mesh: CylinderMesh

## Prende o feixe (apagado) no osso da cabeça e põe o ajuste que levanta o rosto. Chame depois de pôr a escala no modelo.
static func attach(model_root: Node3D, skeleton: Skeleton3D) -> Node3D:
	var holder := BoneAttachment3D.new()
	holder.name = NODE_NAME
	skeleton.add_child(holder)
	holder.bone_name = ZombieLook.HEAD
	holder.visible = false

	var scale := model_root.scale.x
	var body := ZombieLook.TARGET_HEIGHT / scale # altura do corpo antes da escala
	var to_root := Transform3D.IDENTITY
	var n: Node = skeleton
	while n != null and n != model_root:
		if n is Node3D:
			to_root = (n as Node3D).transform * to_root
		n = n.get_parent()
	var head_rest := to_root * skeleton.get_bone_global_rest(skeleton.find_bone(ZombieLook.HEAD))

	var tilt := deg_to_rad(TILT_DEG)
	var forward := Vector3(0.0, -sin(tilt), cos(tilt)) # o rosto olha para +Z antes do giro do zombie.gd
	var up := -forward # o +Y do cilindro é a ponta fina, que fica no olho
	var basis := Basis(Vector3.RIGHT, up, Vector3.RIGHT.cross(up)).scaled(Vector3.ONE / scale)
	for side in [-1.0, 1.0]:
		var eye := Vector3(side * EYE_SIDE, EYE_HEIGHT, EYE_FORWARD) * body
		var cone := MeshInstance3D.new()
		cone.mesh = _cone()
		cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cone.layers = ZombieLook.RENDER_LAYER
		cone.transform = head_rest.affine_inverse() * Transform3D(basis, eye + forward * (LENGTH * 0.5 / scale))
		holder.add_child(cone)
	var lift := ZombieHeadRaise.new()
	lift.name = ZombieHeadRaise.NODE_NAME
	skeleton.add_child(lift)
	return holder

static func set_on(model_root: Node3D, on: bool) -> void:
	var beam := model_root.find_child(NODE_NAME, true, false) as Node3D
	if beam != null:
		beam.visible = on
	var lift := model_root.find_child(ZombieHeadRaise.NODE_NAME, true, false) as ZombieHeadRaise
	if lift != null:
		lift.on = on

## Malha e material são um só para todos os magros.
static func _cone() -> CylinderMesh:
	if _mesh != null:
		return _mesh
	var shader := Shader.new()
	shader.code = SHADER
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("beam_color", COLOR)
	material.set_shader_parameter("strength", STRENGTH)
	material.set_shader_parameter("height", LENGTH)
	_mesh = CylinderMesh.new()
	_mesh.top_radius = TIP_RADIUS
	_mesh.bottom_radius = tan(deg_to_rad(HALF_ANGLE_DEG)) * LENGTH
	_mesh.height = LENGTH
	_mesh.radial_segments = 12
	_mesh.rings = 1
	_mesh.material = material
	return _mesh
