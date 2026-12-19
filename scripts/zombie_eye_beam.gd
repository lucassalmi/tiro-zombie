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
varying float along; // 0 no olho, 1 na boca do cone
void vertex() {
	along = UV2.x; // guardado na malha: vale também com os dois cones juntos
}
void fragment() {
	float fade = (1.0 - along) * (1.0 - along);
	ALBEDO = beam_color * strength * fade * abs(dot(NORMAL, VIEW));
}
"""

static var _mesh: ArrayMesh
static var _pair: ArrayMesh # os dois cones do magro numa malha só (um desenho por zumbi em vez de dois)
static var _materials := {} # cor do feixe -> material (os magros dividem um; o Rei usa outro)

## O feixe vermelho do magro, preso (apagado) ao osso da cabeça dele, mais o ajuste que levanta o rosto.
## Chame depois de pôr a escala no modelo.
static func attach(model_root: Node3D, skeleton: Skeleton3D) -> Node3D:
	var body := ZombieLook.TARGET_HEIGHT / model_root.scale.x # altura do corpo antes da escala
	var eyes: Array[Vector3] = []
	for side in [-1.0, 1.0]:
		eyes.append(Vector3(side * EYE_SIDE, EYE_HEIGHT, EYE_FORWARD) * body)
	var holder := _holder(skeleton, ZombieLook.HEAD)
	if _pair == null:
		_pair = _merged(_cone_places(model_root, skeleton, eyes, ZombieLook.HEAD))
	_add_cone(holder, _pair, Transform3D.IDENTITY)
	var lift := ZombieHeadRaise.new()
	lift.name = ZombieHeadRaise.NODE_NAME
	skeleton.add_child(lift)
	return holder

## O feixe (apagado) em olhos que o chamador mediu: `eyes_root` são os dois pontos no espaço da raiz do modelo,
## sem escala, com o rosto olhando para +Z. Preso ao osso `head_bone`, com o mesmo cone, só que na cor dada.
## Chame depois de pôr a escala no modelo.
static func attach_at(model_root: Node3D, skeleton: Skeleton3D, eyes_root: Array[Vector3], color: Color, head_bone := ZombieLook.HEAD) -> Node3D:
	var holder := _holder(skeleton, head_bone)
	for place in _cone_places(model_root, skeleton, eyes_root, head_bone):
		var cone := _add_cone(holder, _cone(), place)
		if color != COLOR:
			cone.set_surface_override_material(0, _material(color))
	return holder

static func _holder(skeleton: Skeleton3D, head_bone: String) -> BoneAttachment3D:
	var holder := BoneAttachment3D.new()
	holder.name = NODE_NAME
	skeleton.add_child(holder)
	holder.bone_name = head_bone
	holder.visible = false
	return holder

## Onde fica cada cone, no espaço do osso da cabeça.
static func _cone_places(model_root: Node3D, skeleton: Skeleton3D, eyes_root: Array[Vector3], head_bone: String) -> Array[Transform3D]:
	var scale := model_root.scale.x
	var head_rest := _rest_in_root(model_root, skeleton, skeleton.find_bone(head_bone))
	var tilt := deg_to_rad(TILT_DEG)
	var forward := Vector3(0.0, -sin(tilt), cos(tilt)) # o rosto olha para +Z antes do giro do zombie.gd
	var up := -forward # o +Y do cilindro é a ponta fina, que fica no olho
	var basis := Basis(Vector3.RIGHT, up, Vector3.RIGHT.cross(up)).scaled(Vector3.ONE / scale)
	var places: Array[Transform3D] = []
	for eye in eyes_root:
		places.append(head_rest.affine_inverse() * Transform3D(basis, eye + forward * (LENGTH * 0.5 / scale)))
	return places

static func _add_cone(holder: Node3D, mesh: Mesh, place: Transform3D) -> MeshInstance3D:
	var cone := MeshInstance3D.new()
	cone.mesh = mesh
	cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cone.layers = ZombieLook.RENDER_LAYER
	cone.transform = place
	holder.add_child(cone)
	return cone

static func _merged(places: Array[Transform3D]) -> ArrayMesh:
	var tool := SurfaceTool.new()
	for place in places:
		tool.append_from(_cone(), 0, place)
	var mesh := tool.commit()
	mesh.surface_set_material(0, _material(COLOR))
	return mesh

## Leva um ponto do espaço da raiz do modelo (sem escala) para o espaço do osso, na pose de descanso.
static func to_bone_rest(model_root: Node3D, skeleton: Skeleton3D, bone: int, root_point: Vector3) -> Vector3:
	return _rest_in_root(model_root, skeleton, bone).affine_inverse() * root_point

## O osso em repouso, no espaço da raiz do modelo.
static func _rest_in_root(model_root: Node3D, skeleton: Skeleton3D, bone: int) -> Transform3D:
	var to_root := Transform3D.IDENTITY
	var n: Node = skeleton
	while n != null and n != model_root:
		if n is Node3D:
			to_root = (n as Node3D).transform * to_root
		n = n.get_parent()
	return to_root * skeleton.get_bone_global_rest(bone)

static func set_on(model_root: Node3D, on: bool) -> void:
	var beam := model_root.find_child(NODE_NAME, true, false) as Node3D
	if beam != null:
		beam.visible = on
	var lift := model_root.find_child(ZombieHeadRaise.NODE_NAME, true, false) as ZombieHeadRaise
	if lift != null:
		lift.on = on

## A malha é uma só para todos; o material (na cor do magro) vai nela. O UV2.x guarda a distância do olho (0 a 1).
static func _cone() -> ArrayMesh:
	if _mesh != null:
		return _mesh
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = TIP_RADIUS
	cylinder.bottom_radius = tan(deg_to_rad(HALF_ANGLE_DEG)) * LENGTH
	cylinder.height = LENGTH
	cylinder.radial_segments = 12
	cylinder.rings = 1
	var arrays := cylinder.get_mesh_arrays()
	var marks := PackedVector2Array()
	for v: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
		marks.append(Vector2(0.5 - v.y / LENGTH, 0.0))
	arrays[Mesh.ARRAY_TEX_UV2] = marks
	_mesh = ArrayMesh.new()
	_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_mesh.surface_set_material(0, _material(COLOR))
	return _mesh

## Um material por cor: o feixe de cada cor divide o dele.
static func _material(color: Color) -> ShaderMaterial:
	if not _materials.has(color):
		var shader := Shader.new()
		shader.code = SHADER
		var material := ShaderMaterial.new()
		material.shader = shader
		material.set_shader_parameter("beam_color", color)
		material.set_shader_parameter("strength", STRENGTH)
		_materials[color] = material
	return _materials[color]
