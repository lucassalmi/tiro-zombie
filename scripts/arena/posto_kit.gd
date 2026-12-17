class_name PostoKit
extends RefCounted
## Peças do posto militar, montadas a partir dos pacotes do Sketchfab (autores em assets/CREDITS.txt).
## make() devolve a peça centralizada em x/z, com a base no chão e o comprimento ao longo de X.

const DIR := "res://assets/models/posto/"
const RED_BARREL := "pCylinder4" # o barril vermelho do pacote de concreto: não entra em nenhuma peça

const CRATES := "caixas-barris-militar"
const CONCRETE := "barreira-de-concreto"
const CONCRETE_SCALE := 100.0 # o pacote de concreto vem em escala de miniatura
const PANEL_SCALE := 115.0 # um pouco maior: o painel precisa passar de 1,8 m para segurar o tiro
const FENCE_SCALE := 0.32 # a cerca vem com quase 7 m de altura
const CRATE_TOP := 0.97 # altura em que os caixotes de cima descansam (sobre a lona)

## Cada parte: "pack" = pasta; "nodes" = pedaços do pacote que entram (vazio = o pacote inteiro);
## "scale"; "offset" = deslocamento em metros; "rot_y" = giro da parte em volta do próprio meio.
const PIECES: Dictionary = {
	"sacos": {"parts": [
		{"pack": "sacos-de-areia", "nodes": [], "scale": 1.0, "offset": Vector3.ZERO, "rot_y": 0.0},
	]},
	"concreto": {"parts": [
		{"pack": CONCRETE, "nodes": ["group25"], "scale": CONCRETE_SCALE, "offset": Vector3.ZERO, "rot_y": 0.0},
	]},
	"concreto_painel": {"parts": [
		{"pack": CONCRETE, "nodes": ["group29", "group30", "group31", "group32", "group33", "group34",
			"group35", "group36", "group37", "group38", "group39", "group40"],
			"scale": PANEL_SCALE, "offset": Vector3.ZERO, "rot_y": 0.0},
	]},
	"cerca": {"parts": [
		{"pack": "cerca-arame", "nodes": ["Cube_002_0"], "scale": FENCE_SCALE, "offset": Vector3.ZERO, "rot_y": 90.0},
	]},
	"pilha_caixotes": {"parts": [
		{"pack": CRATES, "nodes": ["Crate", "Crate_001", "Crate_002", "Cloth"], "scale": 1.0, "offset": Vector3.ZERO, "rot_y": 0.0},
		{"pack": CRATES, "nodes": ["Crate"], "scale": 1.0, "offset": Vector3(0.12, CRATE_TOP, -0.35), "rot_y": 12.0},
		{"pack": CRATES, "nodes": ["Crate_001"], "scale": 1.0, "offset": Vector3(0.95, CRATE_TOP, 0.55), "rot_y": -8.0},
	]},
	"barris_rede": {"parts": [
		{"pack": CRATES, "nodes": ["Barrel", "Barrel_001", "Barrel_002", "Cloth2"], "scale": 1.0, "offset": Vector3.ZERO, "rot_y": 0.0},
	]},
	"municao": {"parts": [
		{"pack": "caixa-municao", "nodes": [], "scale": 1.0, "offset": Vector3.ZERO, "rot_y": 0.0},
	]},
}

static var _sizes: Dictionary = {}

## A peça pronta para pôr no mundo.
static func make(id: String) -> Node3D:
	var piece := Node3D.new()
	piece.name = id
	var holder := Node3D.new()
	piece.add_child(holder)
	for part in PIECES[id]["parts"]:
		holder.add_child(_part(part))
	var box := box_of(holder)
	holder.position = -Vector3(box.get_center().x, box.position.y, box.get_center().z)
	return piece

## Largura (x), altura (y) e profundidade (z) da peça, em metros.
static func size(id: String) -> Vector3:
	if not _sizes.has(id):
		var piece := make(id)
		_sizes[id] = box_of(piece).size
		piece.free()
	return _sizes[id]

## Caixa que envolve as malhas de um nó, nas coordenadas dele (funciona fora da árvore).
static func box_of(root: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = _transform_in(mi, root) * (mi as MeshInstance3D).get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box

static func _transform_in(node: Node3D, root: Node) -> Transform3D:
	var t := Transform3D.IDENTITY
	var n: Node = node
	while n != null and n != root:
		if n is Node3D:
			t = (n as Node3D).transform * t
		n = n.get_parent()
	return t

## Uma parte: os pedaços pedidos, nos lugares que têm no pacote, depois escala, giro e deslocamento.
static func _part(part: Dictionary) -> Node3D:
	var scene := (load(DIR + part["pack"] + "/scene.gltf") as PackedScene).instantiate() as Node3D
	var kept := scene
	if not (part["nodes"] as Array).is_empty():
		kept = _only(scene, part["nodes"])
	var out := Node3D.new()
	out.add_child(kept)
	var scale: float = part["scale"]
	var turn := Basis(Vector3.UP, deg_to_rad(part["rot_y"]))
	var middle := box_of(out).get_center() * scale
	var origin: Vector3 = part["offset"] + middle - turn * middle
	out.transform = Transform3D(turn.scaled_local(Vector3.ONE * scale), origin)
	return out

## Move os pedaços pedidos para um nó novo (mantendo o lugar de cada um) e descarta o resto do pacote.
static func _only(scene: Node3D, names: Array) -> Node3D:
	var holder := Node3D.new()
	for wanted in names:
		var node := scene.find_child(wanted, true, false) as Node3D
		if node == null:
			push_error("PostoKit: pedaço que não existe no pacote: " + wanted)
			continue
		var at := _transform_in(node, scene)
		node.get_parent().remove_child(node)
		node.owner = null
		node.transform = scene.transform * at
		holder.add_child(node)
	scene.free()
	return holder
