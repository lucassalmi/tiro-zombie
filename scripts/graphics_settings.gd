class_name GraphicsSettings
extends RefCounted
## A qualidade gráfica num lugar só. A ALTA é o visual de sempre; a MÉDIA e a BAIXA são as opções do menu (ainda por vir).
## Em todas o jogo trava em 60 quadros (30 na pausa), para a placa folgar. O vsync continua como o projeto pede.

enum Quality { ALTA, MEDIA, BAIXA }

const FPS_GAME := 60
const FPS_PAUSED := 30

const TABLE := {
	Quality.ALTA: {
		"msaa": Viewport.MSAA_4X, "fxaa": false,
		"ssao": true, "ssao_quality": RenderingServer.ENV_SSAO_QUALITY_MEDIUM, "ssao_half": true,
		"sun_mode": DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS, "sun_distance": 45.0,
		"flashlight_shadow": true, "glow": true,
	},
	Quality.MEDIA: {
		"msaa": Viewport.MSAA_2X, "fxaa": false,
		"ssao": true, "ssao_quality": RenderingServer.ENV_SSAO_QUALITY_LOW, "ssao_half": true,
		"sun_mode": DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS, "sun_distance": 45.0,
		"flashlight_shadow": true, "glow": true,
	},
	Quality.BAIXA: {
		"msaa": Viewport.MSAA_DISABLED, "fxaa": true,
		"ssao": false, "ssao_quality": RenderingServer.ENV_SSAO_QUALITY_LOW, "ssao_half": true,
		"sun_mode": DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS, "sun_distance": 35.0,
		"flashlight_shadow": false, "glow": true,
	},
}

static var current := Quality.ALTA ## sobrevive ao reload_current_scene
static var capped := true ## o medidor e os testes soltam a trava

static func settings() -> Dictionary:
	return TABLE[current]

## Quantos quadros por segundo no máximo agora (0 = sem trava).
static func fps_limit(paused: bool) -> int:
	if not capped:
		return 0
	return FPS_PAUSED if paused else FPS_GAME

## Aplica a qualidade no que já está na tela.
static func apply(quality: Quality, viewport: Viewport, lighting: ArenaLighting, flashlight: SpotLight3D) -> void:
	current = quality
	var s := settings()
	viewport.msaa_3d = s["msaa"]
	viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if s["fxaa"] else Viewport.SCREEN_SPACE_AA_DISABLED
	# os últimos números são os padrões do Godot para a sombra de canto (alvo adaptativo, borrões e onde ela some)
	RenderingServer.environment_set_ssao_quality(s["ssao_quality"], s["ssao_half"], 0.5, 2, 50.0, 300.0)
	lighting.apply_quality(s)
	flashlight.shadow_enabled = s["flashlight_shadow"]
