class_name BossSpec
extends RefCounted
## O cartão de dados de um boss: só números e textos, sem lógica. Cada boss monta o dele com as próprias `const`,
## e a luta, a barra de vida e o atalho de teste leem daqui.

var id := ""
var title := "" # tela de morte
var bar_name := "" # barra de vida
var arrival_text := "" # faixa da chegada
var fell_text := "" # faixa quando ele cai com extras vivos; vazio no boss que não chama ninguém
var max_hp := 0.0
var height := 0.0 # altura no jogo, em metros
var capsule_radius := 0.0
var capsule_height := 0.0
var rise_depth := 0.0 # quanto ele está enterrado antes de sair do chão
var arrival_sound := ""
var pain_sound := ""
var death_sound := ""
var test_weapon := "" # a arma do atalho de teste ("3b", "6b")
var volumetric_fog := false # liga a névoa em volume do ambiente durante a luta
