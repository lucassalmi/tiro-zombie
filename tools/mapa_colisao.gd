extends SceneTree
## Gera a tabela de colisão de um modelo grande de mapa (ex.: o estacionamento do mercado).
##
## Marca as casas de uma grade onde há geometria entre ALTURA_MIN e ALTURA_MAX (assim meio-fio,
## faixas de estacionamento e o chão não viram parede), junta as casas vizinhas em retângulos e
## imprime a tabela pronta para colar em scripts/arena/map_*.gd.
##
## Uso: godot --headless --path . -s res://tools/mapa_colisao.gd -- <res://modelo.glb> <meia_largura> [desloc_z]

const CASA := 1.0 # lado da casa da grade, em metros
const ALTURA_MIN := 0.40 # abaixo disso é meio-fio/pintura: não vira obstáculo
const ALTURA_MAX := 6.0 # acima disso é telhado/marquise: o soldado passa por baixo
const ALTURA_ALTA := 1.7 # a partir daqui o obstáculo segura o tiro ("alta")
const MIN_CASAS := 2 # retângulos com menos casas que isso são descartados (sujeira)

var half := 34.0
var shift := Vector3.ZERO
var cells := {} # Vector2i -> altura máxima encontrada

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var path: String = args[0]
	half = float(args[1])
	if args.size() > 2:
		shift = Vector3(0, 0, float(args[2]))
	await process_frame
	var inst := (load(path) as PackedScene).instantiate() as Node3D
	root.add_child(inst)
	inst.position += shift
	await process_frame
	var tris := 0
	for m in inst.find_children("*", "MeshInstance3D", true, false):
		tris += _scan(m as MeshInstance3D)
	print("# triângulos lidos: %d  casas marcadas: %d" % [tris, cells.size()])
	var rects := _merge()
	print("# retângulos: %d" % rects.size())
	_print_table(rects)
	quit(0)

## Marca as casas cobertas por cada triângulo da malha que esteja na faixa de altura.
func _scan(mi: MeshInstance3D) -> int:
	if mi.mesh == null:
		return 0
	var xf := mi.global_transform
	var count := 0
	for s in mi.mesh.get_surface_count():
		var arrays := mi.mesh.surface_get_arrays(s)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var n := idx.size() if idx.size() > 0 else verts.size()
		var i := 0
		while i + 2 < n:
			var a := xf * verts[idx[i] if idx.size() > 0 else i]
			var b := xf * verts[idx[i + 1] if idx.size() > 0 else i + 1]
			var c := xf * verts[idx[i + 2] if idx.size() > 0 else i + 2]
			i += 3
			count += 1
			var top := maxf(a.y, maxf(b.y, c.y))
			var bottom := minf(a.y, minf(b.y, c.y))
			if top < ALTURA_MIN or bottom > ALTURA_MAX:
				continue
			var x0 := minf(a.x, minf(b.x, c.x))
			var x1 := maxf(a.x, maxf(b.x, c.x))
			var z0 := minf(a.z, minf(b.z, c.z))
			var z1 := maxf(a.z, maxf(b.z, c.z))
			var altura := minf(top, ALTURA_MAX)
			for gx in range(floori(x0 / CASA), floori(x1 / CASA) + 1):
				for gz in range(floori(z0 / CASA), floori(z1 / CASA) + 1):
					if absf(gx * CASA) > half or absf(gz * CASA) > half:
						continue
					var k := Vector2i(gx, gz)
					cells[k] = maxf(cells.get(k, 0.0), altura)
	return count

## Junta casas vizinhas em retângulos (guloso: cresce em x, depois em z).
func _merge() -> Array:
	var livres := {}
	for k in cells:
		livres[k] = true
	var out: Array = []
	var chaves: Array = cells.keys()
	chaves.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y if a.y != b.y else a.x < b.x)
	for k in chaves:
		if not livres.has(k):
			continue
		var w := 1
		while livres.has(Vector2i(k.x + w, k.y)) and _alta(Vector2i(k.x + w, k.y)) == _alta(k):
			w += 1
		var h := 1
		while true:
			var ok := true
			for dx in w:
				var kk := Vector2i(k.x + dx, k.y + h)
				if not livres.has(kk) or _alta(kk) != _alta(k):
					ok = false
					break
			if not ok:
				break
			h += 1
		for dx in w:
			for dz in h:
				livres.erase(Vector2i(k.x + dx, k.y + dz))
		if w * h < MIN_CASAS:
			continue
		var altura := 0.0
		for dx in w:
			for dz in h:
				altura = maxf(altura, cells.get(Vector2i(k.x + dx, k.y + dz), 0.0))
		out.append({"x": k.x, "z": k.y, "w": w, "h": h, "alta": altura >= ALTURA_ALTA})
	return out

func _alta(k: Vector2i) -> bool:
	return cells.get(k, 0.0) >= ALTURA_ALTA

func _print_table(rects: Array) -> void:
	print("const COLISAO: Array[Dictionary] = [")
	var i := 0
	for r in rects:
		var cx: float = (float(r["x"]) + float(r["w"]) * 0.5) * CASA
		var cz: float = (float(r["z"]) + float(r["h"]) * 0.5) * CASA
		print("\t{\"id\": \"c%03d\", \"pos\": Vector2(%.1f, %.1f), \"tamanho\": Vector2(%.1f, %.1f), \"alta\": %s}," % [
			i, cx, cz, float(r["w"]) * CASA, float(r["h"]) * CASA, "true" if r["alta"] else "false"])
		i += 1
	print("]")
