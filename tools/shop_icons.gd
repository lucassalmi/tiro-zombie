extends SceneTree
## Fotografa cada arma da Weapons.TABLE de lado (e o molotov, a mina e o colete), com fundo transparente: a cor
## e, para as que têm modelo, uma segunda foto de onde saem os contornos. Quem pinta é o build_shop_paint.py.
## Uso (com janela): godot --path . -s res://tools/shop_icons.gd -- <pasta_das_fotos>

const SIZE := Vector2i(1440, 640)
const GEAR_SIZE := Vector2i(600, 600)
const MARGIN := 1.08 # folga em volta da arma
const AMBIENT := 0.8
const AMBIENT_COLOR := Color(0.75, 0.82, 1.0)
const SUNS := [[Vector3(-60, 25, 0), 2.6, Color(1.0, 0.95, 0.85)], [Vector3(-15, -50, 0), 1.6, Color(0.8, 0.9, 1.0)]]
## Segunda foto: para onde cada face olha e a que distância está, para achar os contornos de dentro.
const LINES_SHADER := "shader_type spatial; render_mode unshaded, cull_disabled; varying float d; void vertex(){ d = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z; } void fragment(){ ALBEDO = vec3(NORMAL.x * 0.5 + 0.5, NORMAL.y * 0.5 + 0.5, fract(d * 6.0)); }"

var out_dir := ""
## O colete não tem modelo 3D: é o desenho aprovado na prévia.
const VEST_SVG := """<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 300 300" width="600" height="600">
<defs><linearGradient id="g" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#6a7050"/><stop offset="1" stop-color="#333826"/></linearGradient>
<linearGradient id="p" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#596044"/><stop offset="1" stop-color="#2c3021"/></linearGradient></defs>
<path d="M82 18 L112 14 Q118 62 150 64 Q182 62 188 14 L218 18 Q222 78 250 104 L254 262 Q200 286 150 286 Q100 286 46 262 L50 104 Q78 78 82 18Z" fill="url(#g)" stroke="#1d2016" stroke-width="5"/>
<path d="M84 34 L113 30 M187 30 L216 34" stroke="#1d2016" stroke-width="7"/>
<rect x="92" y="88" width="116" height="66" rx="7" fill="#454b34" stroke="#1d2016" stroke-width="4"/>
<path d="M92 105H208M92 121H208M92 137H208" stroke="#23271a" stroke-width="4"/>
<g fill="url(#p)" stroke="#1d2016" stroke-width="4"><rect x="66" y="176" width="50" height="82" rx="7"/><rect x="125" y="176" width="50" height="88" rx="7"/><rect x="184" y="176" width="50" height="82" rx="7"/>
<rect x="63" y="170" width="56" height="26" rx="5"/><rect x="122" y="170" width="56" height="26" rx="5"/><rect x="181" y="170" width="56" height="26" rx="5"/></g>
<path d="M47 128 L30 138 L30 226 L46 236 M253 128 L270 138 L270 226 L254 236" fill="none" stroke="#2c3021" stroke-width="13"/></svg>"""

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		print("falta a pasta das fotos: -- <pasta>")
		quit(1)
		return
	out_dir = args[0]
	await process_frame
	DirAccess.make_dir_recursive_absolute(out_dir)
	for id in Weapons.TABLE:
		await _shoot(id)
	await _shoot_gear("molotov", _bottle(), Vector3.ZERO)
	await _shoot_gear("mina", _mine(), Vector3(-0.75, 0.5, 0))
	var vest := Image.new()
	vest.load_svg_from_string(VEST_SVG)
	vest.save_png(out_dir.path_join(Shop.VEST + ".png"))
	quit()

func _bottle() -> Node3D:
	var bottle := MolotovModel.build()
	var flame := MolotovFlame.new()
	flame.position.y = SoldierRig.local_aabb(bottle).end.y
	bottle.add_child(flame)
	return bottle

## A mina sem o halo vermelho, que no retrato vira uma bola.
func _mine() -> Node3D:
	var mine := MineModel.build()
	mine.get_node("Light/Halo").free()
	return mine

## Molotov e mina: os mesmos modelos do jogo, vistos um pouco de cima quando "tilt" pede.
func _shoot_gear(id: String, model: Node3D, tilt: Vector3) -> void:
	var view := _studio(GEAR_SIZE)
	view.add_child(model)
	var box := SoldierRig.local_aabb(model)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = box.size.length() * 1.3
	cam.near = 0.01
	view.add_child(cam)
	cam.basis = Basis.from_euler(tilt)
	cam.position = box.get_center() + cam.basis.z * 2.0
	cam.current = true
	await _save(view, id)

func _shoot(id: String) -> void:
	var w: Dictionary = Weapons.TABLE[id]
	var view := _studio()

	var gun: Node3D = load(w["model"]).instantiate()
	Weapons.darken(gun) # as mesmas cores que a arma tem na mão do soldado
	gun.transform = Transform3D(Basis.from_euler(w["fix_rot"] * (PI / 180.0)), w["fix_pos"])
	view.add_child(gun)
	var box := gun.transform * SoldierRig.local_aabb(gun)

	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	cam.size = maxf(box.size.y, box.size.x * SIZE.y / SIZE.x) * MARGIN # o cano (+X) fica para a direita
	cam.near = 0.01
	view.add_child(cam)
	cam.position = box.get_center() + Vector3(0, 0, box.size.z + 2.0)
	cam.current = true

	await _save(view, id)

## Um estúdio de foto: mundo próprio, fundo transparente e a mesma luz para tudo.
func _studio(size := SIZE) -> SubViewport:
	var view := SubViewport.new()
	view.size = size
	view.transparent_bg = true
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_8X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = AMBIENT_COLOR
	env.environment.ambient_light_energy = AMBIENT
	view.add_child(env)
	for l in SUNS:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = l[0]
		sun.light_energy = l[1]
		sun.light_color = l[2]
		view.add_child(sun)
	return view

func _save(view: SubViewport, id: String) -> void:
	await _picture(view, out_dir.path_join(id + ".png"))
	var lines := Shader.new()
	lines.code = LINES_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = lines
	for mi: MeshInstance3D in view.find_children("*", "MeshInstance3D", true, false):
		mi.material_override = mat
	await _picture(view, out_dir.path_join("lines_" + id + ".png"))
	print(id)
	view.queue_free()

func _picture(view: SubViewport, path: String) -> void:
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	view.get_texture().get_image().save_png(path)
