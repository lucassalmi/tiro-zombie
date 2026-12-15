class_name ArenaGround
extends Node3D
## Chão da arena: corpo sólido (camada 1) com o desenho do piso.

const COLLISION_LAYER := 1
const EXTRA := 4.0 # quanto o chão passa de cada lado dos muros (somado ao tamanho total)
const THICKNESS := 1.0

const SHADER := """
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

func build() -> void:
	var half := ArenaLayout.HALF_SIZE
	var floor_body := StaticBody3D.new()
	floor_body.collision_layer = COLLISION_LAYER
	add_child(floor_body)
	var fshape := CollisionShape3D.new()
	var fbox := BoxShape3D.new()
	fbox.size = Vector3(half * 2 + EXTRA, THICKNESS, half * 2 + EXTRA)
	fshape.shape = fbox
	fshape.position.y = -THICKNESS / 2.0
	floor_body.add_child(fshape)
	var fmesh := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = fbox.size
	fmesh.mesh = bm
	fmesh.position.y = -THICKNESS / 2.0
	var sh := Shader.new()
	sh.code = SHADER
	var smat := ShaderMaterial.new()
	smat.shader = sh
	fmesh.material_override = smat
	floor_body.add_child(fmesh)
