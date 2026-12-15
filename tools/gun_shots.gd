extends SceneTree
# Prints de candidatas de arma lado a lado (nome embaixo, fundo neutro, mesmo tamanho na tela).
# Uso: godot --path . -s res://tools/gun_shots.gd -- <pasta_com_fbx> <arquivo_saida.png> <nome1,nome2,...> (precisa de janela)

const CELL := 2.2 # largura de cada célula (m)
const FIT := 1.8 # a maior dimensão de cada arma vira isto (m) só para o print

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var folder := args[0]
	var out := args[1]
	var names := args[2].split(",")
	await process_frame
	var holder := Node3D.new()
	get_root().add_child(holder)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.55, 0.58, 0.62)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.85, 0.85, 0.85)
	env.environment = e
	holder.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 25, 0)
	holder.add_child(sun)
	var cols := 6
	var rows := int(ceil(float(names.size()) / cols))
	for i in names.size():
		var scene := load(folder + "/" + names[i] + ".fbx") as PackedScene
		var g := scene.instantiate() as Node3D
		var box := _aabb(g)
		var node := Node3D.new()
		node.add_child(g)
		if box.size.z > box.size.x:
			g.rotation_degrees.y = 90.0
			box = _aabb(node)
		var s := FIT / maxf(maxf(box.size.x, box.size.z), 0.0001)
		node.scale = Vector3.ONE * s
		var c := box.get_center() * s
		var col := i % cols
		var row := i / cols
		node.position = Vector3(col * CELL - (cols - 1) * CELL / 2.0 - c.x, -row * 1.6 - c.y, -c.z)
		holder.add_child(node)
		var l := Label3D.new()
		l.text = names[i]
		l.pixel_size = 0.004
		l.font_size = 48
		l.modulate = Color.WHITE
		l.outline_size = 12
		l.position = Vector3(col * CELL - (cols - 1) * CELL / 2.0, -row * 1.6 - 0.65, 0.5)
		holder.add_child(l)
	var cam := Camera3D.new()
	cam.fov = 40
	holder.add_child(cam)
	cam.position = Vector3(0, -(rows - 1) * 0.8, 9.0 + rows * 1.2)
	cam.make_current()
	for i in 6:
		await process_frame
	root.get_texture().get_image().save_png(out)
	print("salvo ", out)
	quit()

func _aabb(root: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var t := Transform3D.IDENTITY
		var n: Node = mi
		while n != null and n != root.get_parent():
			if n is Node3D:
				t = (n as Node3D).transform * t
			n = n.get_parent()
		var b: AABB = t * (mi as MeshInstance3D).get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box
