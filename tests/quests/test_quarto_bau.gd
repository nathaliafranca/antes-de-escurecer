extends GutTest
## Quarto do PR #89: pisos novos, cobertor, ventilador com liga/desliga, baú animado com a mola, a pipa e o pião,
## e as colisões corrigidas (cama até os pés, baú só na base, acessos dentro do chão).

const STREET := preload("res://src/world/street.tscn")
var street: Street
var manager: AreaManager
var bedroom: BedroomController

func before_each():
	GameSettings.run_intro = false
	GameSettings.cutscene_time_scale = 40.0
	GameState.start_new_game()
	GameState.rain_start_minute = -1
	street = STREET.instantiate()
	add_child_autofree(street)
	manager = street.get_node("AreaManager")
	manager.fade_seconds = 0.0
	await wait_physics_frames(3)
	GameState.rain_start_minute = -1
	GameState.morning.reset(false)
	manager.go_to(&"quarto")
	await _wait_until(func(): return manager.current == &"quarto" and not manager.busy)
	await wait_physics_frames(3)
	for c in street.get_children():
		if c is BedroomController:
			bedroom = c

func after_each():
	GameState.start_new_game()

func _wait_until(cond: Callable, max_frames: int = 300) -> void:
	var n := 0
	while not cond.call() and n < max_frames:
		await wait_physics_frames(1)
		n += 1

func test_pisos_e_cobertor_nos_lugares_do_contrato():
	var e := manager.interior.entities
	var floors := e.get_node("pisos_quarto")
	assert_eq(floors.get_child_count(), 3)
	assert_eq((floors.get_child(0) as Sprite2D).position, Vector2(88, 122))
	assert_eq((floors.get_child(1) as Sprite2D).position, Vector2(12, 142))
	assert_eq((floors.get_child(2) as Sprite2D).position, Vector2(185, 129))
	var blanket := e.get_node("cobertor_cama") as Sprite2D
	assert_eq(blanket.position, Vector2(19, 63))
	assert_eq(blanket.texture, BedroomController.TEX_BLANKET)
	assert_true(blanket.visible)

func test_ventilador_tem_seis_quadros_e_liga_e_desliga():
	var fan := manager.interior.entities.get_node("ventilador_quarto") as Sprite2D
	assert_eq(fan.hframes, 6)
	assert_true(bedroom._fan_on)
	await wait_seconds(0.4)
	var seen := {}
	for i in 12:
		seen[fan.frame] = true
		await wait_seconds(0.06)
	assert_gt(seen.size(), 1, "gira quando ligado")
	EventBus.interaction_performed.emit(&"quarto:ventilador")
	assert_false(bedroom._fan_on)
	var parado := fan.frame
	await wait_seconds(0.3)
	assert_eq(fan.frame, parado, "desligado, para no quadro")
	EventBus.interaction_performed.emit(&"quarto:ventilador")
	assert_true(bedroom._fan_on)

func test_bau_abre_com_quatro_quadros_mostra_os_tres_brinquedos_e_fecha():
	var chest := manager.interior.entities.get_node("bau_brinquedos") as Sprite2D
	assert_eq(chest.hframes, 4)
	EventBus.interaction_performed.emit(&"quarto:brinquedos")
	var menu := street.get_node("ChoiceMenu") as ChoiceMenu
	await _wait_until(func(): return menu.visible)
	assert_eq(chest.frame, 3, "aberto: fica no último quadro")
	assert_eq(bedroom._toys.size(), 3, "mola, pipa e pião")
	var before := GameState.inventory.items()
	menu.choose(0)
	await _wait_until(func(): return street.get_node("DialogBox").visible)
	assert_string_contains((street.get_node("DialogBox") as DialogBox).text_flat, "mola")
	var n := 0
	while street.get_node("DialogBox").visible and n < 12:
		await _press_interact()
		n += 1
	await _wait_until(func(): return menu.visible)
	menu.choose(4)
	await _wait_until(func(): return not bedroom._busy)
	assert_eq(chest.frame, 0)
	assert_eq(bedroom._toys.size(), 0)
	assert_eq(GameState.inventory.items(), before, "só para olhar")

func _press_interact() -> void:
	for pressed in [true, false]:
		var ev := InputEventAction.new()
		ev.action = "interact"
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await wait_physics_frames(2)

func test_colisoes_cama_ate_os_pes_bau_so_na_base_e_acessos_dentro_do_chao():
	var data := manager.interior.data
	var floor_rect := Rect2(data.floor_rect) if "floor_rect" in data else Rect2(8, 46, 246, 136)
	var bed := Rect2(17, 37, 54, 86)
	assert_true(data.blocks.has(bed) or _has_block(data, [17, 37, 54, 86]), "cama termina nos pés (y 123)")
	assert_true(_has_block(data, [186, 149, 56, 23]), "baú: base sólida em y 149 a 172")
	for key in [&"estante", &"brinquedos", &"ventilador"]:
		var node := manager.interior.objects.get_node("quarto_%s" % key) as Interactable
		assert_lte(node.position.y + 12.0, floor_rect.end.y + 8.0, "acesso do %s dentro do chão" % key)

func _has_block(data, arr: Array) -> bool:
	for b in data.blocks:
		if int(b.position.x) == arr[0] and int(b.position.y) == arr[1] and int(b.size.x) == arr[2] and int(b.size.y) == arr[3]:
			return true
	return false

func test_soneca_usa_o_cobertor_novo_e_o_da_cama_some_enquanto_dorme():
	var blanket := manager.interior.entities.get_node("cobertor_cama") as Sprite2D
	GameState.morning.reset(false)
	bedroom._sleep_scene()
	await wait_physics_frames(3)
	assert_false(blanket.visible, "durante a soneca só o cobertor da cena")
	assert_eq(bedroom._blanket.texture, BedroomController.TEX_BLANKET)
