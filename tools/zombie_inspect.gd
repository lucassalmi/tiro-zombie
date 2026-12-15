extends SceneTree
# Relatório do modelo novo do zumbi e das animações do Mixamo (esqueleto, malhas, altura, trilhas).
# Uso: godot --headless --path . -s res://tools/zombie_inspect.gd

const ANIMS := ["walk", "run", "idle", "punch", "hit", "death", "crawl"]
var lines: PackedStringArray = []

func _initialize() -> void:
	var root_node := (load("res://assets/models/zombie2/zombie.fbx") as PackedScene).instantiate()
	get_root().add_child(root_node)
	_dump(root_node, 0)
	var skel := root_node.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	lines.append("ESQUELETO: %s  ossos=%d" % [root_node.get_path_to(skel), skel.get_bone_count()])
	var names: PackedStringArray = []
	for i in skel.get_bone_count():
		names.append(skel.get_bone_name(i))
	lines.append("PRIMEIROS OSSOS: " + ", ".join(names.slice(0, 8)))
	var box := AABB()
	var first := true
	for mi in root_node.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var b := m.global_transform * m.get_aabb()
		box = b if first else box.merge(b)
		first = false
		lines.append("MALHA %s superfícies=%d mats=%s" % [m.name, m.mesh.get_surface_count(), _mats(m)])
	lines.append("AABB: pos=%s size=%s" % [box.position, box.size])
	lines.append("ROOT escala=%s" % [(root_node as Node3D).scale])
	for a in ANIMS:
		var sc := (load("res://assets/models/zombie2/anims/%s.fbx" % a) as PackedScene).instantiate()
		get_root().add_child(sc)
		var ap := sc.find_children("*", "AnimationPlayer", true, false)
		var skel2 := sc.find_children("*", "Skeleton3D", true, false)
		lines.append("ANIM %s: players=%d skeleton=%s" % [a, ap.size(), (sc.get_path_to(skel2[0]) if skel2.size() > 0 else "nenhum")])
		if ap.size() > 0:
			var p := ap[0] as AnimationPlayer
			for n in p.get_animation_list():
				var an := p.get_animation(n)
				lines.append("  '%s' dur=%.2f trilhas=%d loop=%s" % [n, an.length, an.get_track_count(), an.loop_mode])
				var miss := 0
				for t in an.get_track_count():
					var path := String(an.track_get_path(t))
					if t < 4:
						lines.append("    %s" % path)
					var colon := path.find(":")
					if colon >= 0:
						var bone := path.substr(colon + 1)
						if skel.find_bone(bone) < 0:
							miss += 1
				lines.append("    trilhas sem osso correspondente no modelo: %d" % miss)
				# deslocamento do Hips (em andamento = frente)
				for t in an.get_track_count():
					var path2 := String(an.track_get_path(t))
					if path2.ends_with("mixamorig_Hips") and an.track_get_type(t) == Animation.TYPE_POSITION_3D:
						var p0: Vector3 = an.position_track_interpolate(t, 0.0)
						var p1: Vector3 = an.position_track_interpolate(t, an.length)
						lines.append("    Hips pos início=%s fim=%s delta=%s" % [p0, p1, p1 - p0])
		sc.queue_free()
	var f := FileAccess.open("C:/Zombie/saidas/zumbi-novo/inspecao.txt", FileAccess.WRITE)
	f.store_string("\n".join(lines))
	f.close()
	print("\n".join(lines))
	quit()

func _mats(m: MeshInstance3D) -> String:
	var s: PackedStringArray = []
	for i in m.mesh.get_surface_count():
		var mat := m.mesh.surface_get_material(i)
		s.append(mat.resource_name if mat else "-")
	return str(s)

func _dump(n: Node, depth: int) -> void:
	lines.append("%s%s [%s]" % ["  ".repeat(depth), n.name, n.get_class()])
	if depth < 3:
		for c in n.get_children():
			_dump(c, depth + 1)
