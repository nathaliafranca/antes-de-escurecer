extends GutTest

class FakeState extends State:
	var entered := 0
	var exited := 0
	func enter() -> void: entered += 1
	func exit() -> void: exited += 1

var sm: StateMachine
var a: FakeState
var b: FakeState

func before_each():
	sm = StateMachine.new()
	a = FakeState.new(); a.name = "A"
	b = FakeState.new(); b.name = "B"
	sm.add_child(a); sm.add_child(b)
	sm.initial_state = NodePath("A")
	add_child_autofree(sm)

func test_comeca_no_estado_inicial():
	assert_eq(sm.current_state, a)
	assert_eq(a.entered, 1)

func test_transicao_chama_exit_e_enter():
	sm.transition_to(&"B")
	assert_eq(sm.current_state, b)
	assert_eq(a.exited, 1)
	assert_eq(b.entered, 1)

func test_estado_pode_pedir_transicao_por_signal():
	a.transition_requested.emit(&"B")
	assert_eq(sm.current_state, b)

func test_transicao_para_o_mesmo_estado_e_ignorada():
	sm.transition_to(&"A")
	assert_eq(a.entered, 1)
