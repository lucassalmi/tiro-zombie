extends "res://tools/tests/test_base.gd"
## Qualidade gráfica num lugar só: a ALTA é exatamente o visual de hoje, a MÉDIA e a BAIXA tiram peso, e o jogo trava
## em 60 quadros (30 na pausa).
## Rodar com: --fixed-fps 60

const SSAO := "rendering/environment/ssao/"

var main: Node
var lighting: ArenaLighting

func _initialize() -> void:
	await process_frame
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	lighting = main.arena.lighting
	_test_high()
	_test_lower()
	await _test_cap()
	main.queue_free()
	await process_frame
	finish()

func _check_screen(msaa: int, fxaa: bool, ssao: bool, sun_mode: int, sun_distance: float, lantern: bool, name: String) -> void:
	var aa := Viewport.SCREEN_SPACE_AA_FXAA if fxaa else Viewport.SCREEN_SPACE_AA_DISABLED
	check(root.msaa_3d == msaa and root.screen_space_aa == aa, "%s: serrilhado (%d, %d)" % [name, root.msaa_3d, root.screen_space_aa])
	check(lighting.env.ssao_enabled == ssao, "%s: sombra de canto %s" % [name, lighting.env.ssao_enabled])
	check(lighting.sun.directional_shadow_mode == sun_mode, "%s: camadas da sombra do sol" % name)
	check(is_equal_approx(lighting.sun.directional_shadow_max_distance, sun_distance), "%s: alcance da sombra do sol (%.0f)" % [name, lighting.sun.directional_shadow_max_distance])
	check(main.player.flashlight.shadow_enabled == lantern, "%s: sombra da lanterna" % name)
	check(lighting.env.glow_enabled, "%s: brilho ligado" % name)

func _test_high() -> void:
	check(GraphicsSettings.current == GraphicsSettings.Quality.ALTA, "o jogo abre na ALTA")
	_check_screen(Viewport.MSAA_4X, false, true, DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS, 45.0, true, "ALTA")
	var s := GraphicsSettings.settings()
	check(s["ssao_quality"] == ProjectSettings.get_setting(SSAO + "quality") and s["ssao_half"] == ProjectSettings.get_setting(SSAO + "half_size"),
		"ALTA: a sombra de canto é a de hoje (%s, %s)" % [s["ssao_quality"], s["ssao_half"]])

func _apply(q: GraphicsSettings.Quality) -> void:
	GraphicsSettings.apply(q, root, lighting, main.player.flashlight)

func _test_lower() -> void:
	_apply(GraphicsSettings.Quality.MEDIA)
	_check_screen(Viewport.MSAA_2X, false, true, DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS, 45.0, true, "MÉDIA")
	check(GraphicsSettings.settings()["ssao_quality"] == RenderingServer.ENV_SSAO_QUALITY_LOW and GraphicsSettings.settings()["ssao_half"], "MÉDIA: sombra de canto baixa e em meia resolução")
	_apply(GraphicsSettings.Quality.BAIXA)
	_check_screen(Viewport.MSAA_DISABLED, true, false, DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS, 35.0, false, "BAIXA")
	_apply(GraphicsSettings.Quality.ALTA)
	_check_screen(Viewport.MSAA_4X, false, true, DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS, 45.0, true, "de volta à ALTA")

func _test_cap() -> void:
	GraphicsSettings.capped = true
	await process_frame
	check(Engine.max_fps == 60, "no jogo a trava é 60 (%d)" % Engine.max_fps)
	paused = true
	await process_frame
	await process_frame
	check(Engine.max_fps == 30, "na pausa a trava é 30 (%d)" % Engine.max_fps)
	paused = false
	await process_frame
	await process_frame
	check(Engine.max_fps == 60, "despausado volta a 60 (%d)" % Engine.max_fps)
	GraphicsSettings.capped = false
	await process_frame
	await process_frame
	check(Engine.max_fps == 0, "o medidor solta a trava (%d)" % Engine.max_fps)
