extends SceneTree
# Ferramenta de desenvolvimento: renderiza o SoldierRig em vários estados para conferir as poses.
# Uso: godot --path . -s res://tools/pose_test.gd -- <pasta_saida> [--model <caminho>]
# Com --model, todos os soldados usam esse modelo (res:// ou arquivo .glb/.gltf fora do projeto).

var rigs: Array = []

func _initialize() -> void:
	var out_dir := "user://"
	var model_path := ""
	var args := OS.get_cmdline_user_args()
	if args.size() > 0 and args[0] != "--model":
		out_dir = args[0]
	var mi := args.find("--model")
	if mi >= 0 and mi + 1 < args.size():
		model_path = args[mi + 1]
	await process_frame
	var root3d := Node3D.new()
	get_root().add_child(root3d)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.45, 0.48, 0.52)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.8, 0.8, 0.8)
	env.environment = e
	root3d.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	root3d.add_child(sun)
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(30, 10)
	floor_mi.mesh = pm
	root3d.add_child(floor_mi)

	var cases := [
		["rifle", "aim", 0.0], ["rifle", "aim", 4.0], ["rifle", "sprint", 7.0], ["rifle", "slide", 0.0],
		["uzi", "aim", 0.0], ["uzi", "sprint", 7.0], ["uzi", "slide", 0.0], ["rifle", "reload", 0.0],
		["shotgun", "aim", 0.0], ["sniper", "aim", 0.0], ["sniper", "sprint", 7.0], ["shotgun", "reload", 0.0],
	]
	var x := 0.0
	for c in cases:
		var r := SoldierRig.new()
		if model_path != "":
			var m := RigRequirements.load_model(model_path)
			if m == null:
				push_error("não consegui abrir o modelo: " + model_path)
				quit(1)
				return
			r.model_override = m
		r.weapon = c[0]
		root3d.add_child(r)
		r.position = Vector3(x, 0, 0)
		r.rotation_degrees.y = -90.0 # olhando para +X (direita da tela na vista lateral)
		r.state = c[1]
		r.move_speed = c[2]
		r.move_local = Vector2(0, 1)
		var l := Label3D.new()
		l.text = "%s %s" % [c[0], c[1]]
		l.position = Vector3(x, 2.3, 0)
		l.pixel_size = 0.005
		root3d.add_child(l)
		rigs.append(r)
		x += 1.8
	var cam := Camera3D.new()
	root3d.add_child(cam)
	cam.fov = 50
	var center := Vector3(x * 0.5 - 0.9, 1.0, 0)
	var views := {
		"side": [center + Vector3(0, 0.6, 9.5), center],
		"front34": [center + Vector3(-3.5, 3.5, 8.5), center],
		"top": [center + Vector3(0, 11.0, 6.0), center],
	}
	for i in 40:
		for r in rigs:
			r.update_rig(1.0 / 60.0)
		await process_frame
	for vname in views:
		cam.position = views[vname][0]
		cam.look_at(views[vname][1])
		for i in 3:
			for r in rigs:
				r.update_rig(1.0 / 60.0)
			await process_frame
		var img := get_root().get_texture().get_image()
		img.save_png(out_dir.path_join("pose_%s.png" % vname))
	print("done")
	quit()
