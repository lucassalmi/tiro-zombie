extends "res://tools/tests/test_base.gd"
## Testa os gráficos: no Windows o jogo usa Vulkan (pedido do Lucas, 19/12), com as trocas automáticas ligadas e o resto igual.

const RD := "rendering/rendering_device/"

func _initialize() -> void:
	check(ProjectSettings.get_setting(RD + "driver.windows") == "vulkan", "no Windows o jogo usa Vulkan")
	check(ProjectSettings.get_setting(RD + "fallback_to_d3d12") == true, "PC sem Vulkan abre com DirectX 12")
	check(ProjectSettings.get_setting(RD + "fallback_to_opengl3") == true, "PC sem Vulkan e sem DirectX 12 abre no modo Compatibilidade")
	check(ProjectSettings.get_setting("application/config/features").has("Forward Plus"), "o modo de desenhar continua o Forward+")
	check(ProjectSettings.get_setting("rendering/anti_aliasing/quality/msaa_3d") == Viewport.MSAA_4X, "o serrilhado continua MSAA 4x")
	finish()
