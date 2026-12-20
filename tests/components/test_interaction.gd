extends GutTest

func _make(pos: Vector2) -> Interactable:
	var i := Interactable.new()
	i.position = pos
	add_child_autofree(i)
	return i

func test_closest_escolhe_o_mais_perto():
	var a := _make(Vector2(50, 0))
	var b := _make(Vector2(10, 0))
	var arr: Array[Interactable] = [a, b]
	assert_eq(InteractionDetector.closest(Vector2.ZERO, arr), b)

func test_closest_sem_candidatos_e_nulo():
	var arr: Array[Interactable] = []
	assert_null(InteractionDetector.closest(Vector2.ZERO, arr))

func test_interact_emite_signal_e_pede_dialogo():
	var i := _make(Vector2.ZERO)
	var data := InteractableData.new()
	data.lines = PackedStringArray(["oi"])
	i.data = data
	watch_signals(i)
	watch_signals(EventBus)
	i.interact(self)
	assert_signal_emitted(i, "interacted")
	assert_signal_emitted_with_parameters(EventBus, "dialog_requested", [PackedStringArray(["oi"])])

func test_interact_sem_falas_nao_abre_dialogo():
	var i := _make(Vector2.ZERO)
	i.data = InteractableData.new()
	watch_signals(EventBus)
	i.interact(self)
	assert_signal_not_emitted(EventBus, "dialog_requested")

func test_pegar_item_poe_no_inventario_e_remove_o_objeto():
	GameState.start_new_game()
	var i := _make(Vector2.ZERO)
	var data := InteractableData.new()
	data.give_item = &"prego"
	data.lines = PackedStringArray(["achou"])
	i.data = data
	i.interact(self)
	assert_eq(GameState.inventory.count(&"prego"), 1)
	await wait_physics_frames(2)
	assert_false(is_instance_valid(i), "objeto pego some do mapa")

func test_inventario_cheio_nao_pega_e_o_objeto_fica():
	GameState.start_new_game()
	for n in GameState.inventory.capacity:
		GameState.inventory.add(StringName("x%d" % n))
	var i := _make(Vector2.ZERO)
	var data := InteractableData.new()
	data.give_item = &"prego"
	i.data = data
	watch_signals(EventBus)
	i.interact(self)
	assert_eq(GameState.inventory.count(&"prego"), 0)
	assert_signal_emitted_with_parameters(EventBus, "dialog_requested", [PackedStringArray(["Seu bolso está cheio."])])
	await wait_physics_frames(2)
	assert_true(is_instance_valid(i))
	GameState.start_new_game()
