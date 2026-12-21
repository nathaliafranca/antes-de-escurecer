class_name HouseState
extends RefCounted
## O que a criança já mexeu na casa (lógica pura): TV, rádio, ventilador, geladeira, telefone e
## o pote de sorvete. A TV, o rádio, o ventilador e a descoberta do feijão ficam ao sair da casa;
## portas e fone voltam ao lugar.

signal changed

## Canais da TV. O "chiado" (imagem com interferência) é um canal futuro: basta pôr na lista.
const TV_CHANNELS: Array[StringName] = [&"desligada", &"canal_2", &"canal_5"]
const DOOR_CLOSED := 0
const DOOR_FRIDGE := 1
const DOOR_FREEZER := 2

var tv_channel := 0
var radio_on := false
var fan_on := false
var fridge_door := DOOR_CLOSED
var phone_off_hook := false
var sitting_on_sofa := false
## A criança já abriu o pote branco de tampa vermelha e viu que é feijão.
var beans_discovered := false

func reset() -> void:
	tv_channel = 0
	radio_on = false
	fan_on = false
	fridge_door = DOOR_CLOSED
	phone_off_hook = false
	sitting_on_sofa = false
	beans_discovered = false
	changed.emit()

func tv_is_on() -> bool:
	return tv_channel > 0

func tv_channel_id() -> StringName:
	return TV_CHANNELS[tv_channel]

## Passa para o próximo canal (depois do último, desliga).
func next_channel() -> void:
	tv_channel = (tv_channel + 1) % TV_CHANNELS.size()
	changed.emit()

func turn_tv_off() -> void:
	tv_channel = 0
	changed.emit()

func toggle_radio() -> void:
	radio_on = not radio_on
	changed.emit()

func toggle_fan() -> void:
	fan_on = not fan_on
	changed.emit()

func toggle_phone() -> void:
	phone_off_hook = not phone_off_hook
	changed.emit()

func open_door(door: int) -> void:
	fridge_door = door
	changed.emit()

func close_door() -> void:
	open_door(DOOR_CLOSED)

## Registra a descoberta do feijão. Devolve true só na primeira vez.
func discover_beans() -> bool:
	if beans_discovered:
		return false
	beans_discovered = true
	changed.emit()
	return true

## Ao sair da casa: a geladeira fecha, o fone volta ao gancho e a criança se levanta do sofá.
func leave() -> void:
	fridge_door = DOOR_CLOSED
	phone_off_hook = false
	sitting_on_sofa = false
	changed.emit()
