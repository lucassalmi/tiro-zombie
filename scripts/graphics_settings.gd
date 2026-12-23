class_name GraphicsSettings
extends RefCounted
## A qualidade gráfica num lugar só. A ALTA é o visual de sempre; o menu oferece ela e a BAIXA (lá chamada DESEMPENHO);
## a MÉDIA não aparece no menu.
## Em todas o jogo trava em 60 quadros (30 na pausa), para a placa folgar. O vsync continua como o projeto pede.

enum Quality { ALTA, MEDIA, BAIXA }

const FPS_GAME := 60
const FPS_PAUSED := 30
const CONFIG_PATH := "user://graficos.cfg" ## a escolha do menu

## AMD RX 400/500 e irmãs (Polaris): em Vulkan o MSAA do Godot estraga a imagem. O relato principal é o
## godotengine/godot#61415 (sem conserto no motor); o #65987 mostra o MSAA como o gatilho.
## Pega as RX e Radeon de número Polaris, com ou sem "(TM)" no meio (a "640M", mais nova, não é), as Radeon Pro WX,
## Pro 4xx/5xx e Pro Duo (a "Pro 5500M" e a "Pro W5500" não são), as embutidas E9000, a Vega M e os nomes com o código
## do chip (POLARIS10, 11 e 12, VEGAM). "Pro Duo" também é o nome de uma placa mais antiga (Fiji): ela só perde o MSAA.
const POLARIS := "(?i)((RX ?|Radeon ?(\\(TM\\) ?)?)(460|470|480|540|550|560|570|580|590|630|640(?!M))X?(?![0-9])" \
	+ "|Pro (WX ?(2100|3100|3200|4100|4130|4150|4170|5100|7100|7130)|(450|455|460|555|560|570|575|580)X?)(?![0-9])" \
	+ "|Pro Duo|Radeon ?E9(17[0-5]|260|390|550|560)(?![0-9])" \
	+ "|Vega ?M G[HL](?![A-Z])|VEGAM|POLARIS ?1[012])"

const TABLE := {
	Quality.ALTA: {
		"msaa": Viewport.MSAA_4X, "aa": Viewport.SCREEN_SPACE_AA_DISABLED,
		"ssao": true, "ssao_quality": RenderingServer.ENV_SSAO_QUALITY_MEDIUM, "ssao_half": true,
		"sun_mode": DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS, "sun_distance": 45.0,
		"flashlight_shadow": true, "glow": true, "rain": 1.0,
	},
	Quality.MEDIA: {
		"msaa": Viewport.MSAA_2X, "aa": Viewport.SCREEN_SPACE_AA_DISABLED,
		"ssao": true, "ssao_quality": RenderingServer.ENV_SSAO_QUALITY_LOW, "ssao_half": true,
		"sun_mode": DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS, "sun_distance": 45.0,
		"flashlight_shadow": true, "glow": true, "rain": 0.8,
	},
	Quality.BAIXA: {
		"msaa": Viewport.MSAA_DISABLED, "aa": Viewport.SCREEN_SPACE_AA_FXAA,
		"ssao": false, "ssao_quality": RenderingServer.ENV_SSAO_QUALITY_LOW, "ssao_half": true,
		"sun_mode": DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS, "sun_distance": 35.0,
		"flashlight_shadow": false, "glow": true, "rain": 0.55, # menos gotas e respingos
	},
}

static var current := Quality.ALTA ## sobrevive ao reload_current_scene
static var capped := true ## o medidor e os testes soltam a trava
static var msaa_broken := false ## a placa daqui estraga o MSAA (detect)

## Guarda a escolha do menu como texto: "alta" ou "desempenho".
static func save_quality(path: String, q: Quality) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string("desempenho" if q == Quality.BAIXA else "alta")

## Sem arquivo ou com qualquer outra coisa dentro, ALTA.
static func load_quality(path: String) -> Quality:
	if FileAccess.file_exists(path) and FileAccess.get_file_as_bytes(path) == "desempenho".to_ascii_buffer():
		return Quality.BAIXA
	return Quality.ALTA

## A qualidade atual já ajustada para a placa (é uma cópia).
static func settings() -> Dictionary:
	var s: Dictionary = TABLE[current].duplicate()
	if msaa_broken and s["msaa"] != Viewport.MSAA_DISABLED:
		s["msaa"] = Viewport.MSAA_DISABLED
		s["aa"] = Viewport.SCREEN_SPACE_AA_SMAA # suaviza as bordas no lugar do MSAA
	return s

static func msaa_is_broken(card: String, vendor: String, driver: String) -> bool:
	return vendor == "AMD" and driver == "vulkan" and RegEx.create_from_string(POLARIS).search(card) != null

## Olha a placa de vídeo e anota no registro o que vai usar.
static func detect() -> void:
	var card := RenderingServer.get_video_adapter_name()
	var driver := RenderingServer.get_current_rendering_driver_name()
	msaa_broken = msaa_is_broken(card, RenderingServer.get_video_adapter_vendor(), driver)
	var s := settings()
	var aa := "SMAA" if s["aa"] == Viewport.SCREEN_SPACE_AA_SMAA else "FXAA" if s["aa"] == Viewport.SCREEN_SPACE_AA_FXAA else "MSAA %dx" % (1 << int(s["msaa"]))
	print("Placa de vídeo: %s (%s), suavização: %s" % [card, driver, aa])

## O Godot prepara os desenhos com antecedência pela opção do projeto: sem o valor certo, engasga na primeira vez
## que mostra cada coisa. Fica só na memória (nunca salvar).
static func tell_project() -> void:
	ProjectSettings.set_setting("rendering/anti_aliasing/quality/msaa_3d", settings()["msaa"])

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
	viewport.screen_space_aa = s["aa"]
	tell_project()
	# os últimos números são os padrões do Godot para a sombra de canto (alvo adaptativo, borrões e onde ela some)
	RenderingServer.environment_set_ssao_quality(s["ssao_quality"], s["ssao_half"], 0.5, 2, 50.0, 300.0)
	lighting.apply_quality(s)
	flashlight.shadow_enabled = s["flashlight_shadow"]
