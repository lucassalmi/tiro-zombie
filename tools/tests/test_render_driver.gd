extends "res://tools/tests/test_base.gd"
## Testa os gráficos: no Windows o jogo usa DirectX 12 (pedido do Lucas, 17/12), com as trocas automáticas ligadas e o resto igual.

const RD := "rendering/rendering_device/"

func _initialize() -> void:
	check(ProjectSettings.get_setting(RD + "driver.windows") == "d3d12", "no Windows o jogo usa DirectX 12")
	check(ProjectSettings.get_setting(RD + "fallback_to_vulkan") == true, "PC sem DirectX 12 abre com Vulkan")
	check(ProjectSettings.get_setting(RD + "fallback_to_opengl3") == true, "PC sem DirectX 12 e sem Vulkan abre no modo Compatibilidade")
	check(ProjectSettings.get_setting("application/config/features").has("Forward Plus"), "o modo de desenhar continua o Forward+")
	check(ProjectSettings.get_setting("rendering/anti_aliasing/quality/msaa_3d") == 2, "o MSAA continua 2x")
	finish()
