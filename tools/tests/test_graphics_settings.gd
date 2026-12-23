extends "res://tools/tests/test_base.gd"
## Qualidade gráfica num lugar só: a ALTA é exatamente o visual de hoje, a MÉDIA e a BAIXA tiram peso, e o jogo trava
## em 60 quadros (30 na pausa). Na RX 400/500 em Vulkan o MSAA sai e entra o SMAA.
## Rodar com: --fixed-fps 60

const SSAO := "rendering/environment/ssao/"
const MSAA := "rendering/anti_aliasing/quality/msaa_3d"

var main: Node
var lighting: ArenaLighting

func _initialize() -> void:
	await process_frame
	_test_cards()
	GraphicsSettings.msaa_broken = true # o jogo tem que olhar a placa de novo ao abrir
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	check(not GraphicsSettings.msaa_broken, "ao abrir, o jogo confere a placa (sem janela não há RX)")
	lighting = main.arena.lighting
	_test_high()
	_test_lower()
	_test_broken_msaa()
	await _test_cap()
	main.queue_free()
	await process_frame
	finish()

func _check_screen(msaa: int, fxaa: bool, ssao: bool, sun_mode: int, sun_distance: float, lantern: bool, name: String) -> void:
	var aa := Viewport.SCREEN_SPACE_AA_FXAA if fxaa else Viewport.SCREEN_SPACE_AA_DISABLED
	_check_aa(msaa, aa, name)
	_check_looks(ssao, sun_mode, sun_distance, lantern, name)

## Tudo que não é serrilhado.
func _check_looks(ssao: bool, sun_mode: int, sun_distance: float, lantern: bool, name: String) -> void:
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

## Só as AMD RX 400/500 (e irmãs) em Vulkan têm o MSAA estragado.
func _test_cards() -> void:
	for card in ["AMD Radeon RX 580 2048SP", "Radeon RX 580 Series", "Radeon RX 570 Series", "Radeon RX550/550 Series",
			"Radeon (TM) RX 480 Graphics", "Radeon 540X Series", "Radeon RX 640",
			"Radeon (TM) Pro WX 2100", "Radeon Pro WX 3100 Graphics", "AMD Radeon Pro WX 4100", "Radeon Pro WX 5100 Graphics",
			"Radeon (TM) Pro WX 7100 Graphics", "AMD Radeon Pro 450", "AMD Radeon Pro 455", "AMD Radeon Pro 460",
			"AMD Radeon Pro 555", "AMD Radeon Pro 555X", "AMD Radeon Pro 560X", "AMD Radeon Pro 570", "Radeon Pro 575X",
			"AMD Radeon Pro 580X", "AMD Radeon (RADV POLARIS10)", "AMD POLARIS11", "AMD Radeon Graphics (polaris12)",
			"Radeon Pro WX 3200 Series", "Radeon (TM) Pro WX 4130 Graphics", "Radeon Pro WX 4150", "Radeon Pro WX 4170",
			"Radeon Pro WX 7130", "Radeon (TM) Pro Duo", "AMD Radeon E9550", "AMD Embedded Radeon E9260", "AMD Radeon(TM) 540X",
			"AMD Radeon (TM) 540", "AMD Radeon(TM) RX 580", "Radeon RX Vega M GH Graphics", "Radeon RX Vega M GL Graphics",
			"AMD Radeon Graphics (RADV VEGAM)"]:
		check(GraphicsSettings.msaa_is_broken(card, "AMD", "vulkan"), "troca o MSAA: %s" % card)
	for card in ["AMD Radeon RX 6600", "AMD Radeon RX 5500 XT", "AMD Radeon RX 5700 XT", "AMD Radeon RX 6400",
			"Radeon RX Vega 56", "AMD Radeon(TM) Graphics", "", "AMD Radeon 640M", "AMD Radeon(TM) 640M Graphics",
			"AMD Radeon 780M Graphics", "AMD Radeon Pro 5500M", "AMD Radeon Pro 5600M", "AMD Radeon Pro W5500",
			"AMD Radeon Pro W6600", "AMD Radeon Pro WX 8200", "AMD Radeon Pro WX 9100", "AMD Radeon Pro Vega 56",
			"AMD Radeon(TM) 610M", "AMD Radeon (TM) 660M", "AMD Radeon(TM) RX Vega 11 Graphics", "AMD Radeon RX Vega MGPU",
			"AMD Radeon E8860", "AMD Radeon(TM) 530"]:
		check(not GraphicsSettings.msaa_is_broken(card, "AMD", "vulkan"), "fica como está: '%s'" % card)
	check(not GraphicsSettings.msaa_is_broken("NVIDIA GeForce GTX 580", "NVIDIA", "vulkan"), "fica como está: GTX 580")
	for driver in ["d3d12", "opengl3"]:
		check(not GraphicsSettings.msaa_is_broken("AMD Radeon RX 580 2048SP", "AMD", driver), "fica como está: RX 580 em %s" % driver)

func _test_broken_msaa() -> void:
	GraphicsSettings.msaa_broken = true
	_apply(GraphicsSettings.Quality.ALTA)
	_check_aa(Viewport.MSAA_DISABLED, Viewport.SCREEN_SPACE_AA_SMAA, "RX 580 na ALTA")
	_check_looks(true, DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS, 45.0, true, "RX 580 na ALTA")
	_apply(GraphicsSettings.Quality.MEDIA)
	_check_aa(Viewport.MSAA_DISABLED, Viewport.SCREEN_SPACE_AA_SMAA, "RX 580 na MÉDIA")
	_apply(GraphicsSettings.Quality.BAIXA)
	_check_aa(Viewport.MSAA_DISABLED, Viewport.SCREEN_SPACE_AA_FXAA, "RX 580 na BAIXA")
	GraphicsSettings.msaa_broken = false
	_apply(GraphicsSettings.Quality.ALTA)
	_check_aa(Viewport.MSAA_4X, Viewport.SCREEN_SPACE_AA_DISABLED, "outra placa na ALTA")

## O serrilhado na tela e a opção do projeto (o Godot prepara os desenhos por ela).
func _check_aa(msaa: int, aa: int, name: String) -> void:
	check(root.msaa_3d == msaa and root.screen_space_aa == aa, "%s: serrilhado (%d, %d)" % [name, root.msaa_3d, root.screen_space_aa])
	check(ProjectSettings.get_setting(MSAA) == msaa, "%s: opção do projeto (%d)" % [name, ProjectSettings.get_setting(MSAA)])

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
