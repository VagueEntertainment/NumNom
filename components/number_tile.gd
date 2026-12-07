extends Control

## A number cookie on the board: its number; eaten (by NomNum or a robot); a robot coming for it; the cursor.

signal picked(index:int)

var index := 0
var number := 0
var eaten := ""     # "", "player" or "robot"
var targeted := false

func load_tile(i:int, n:int) -> void:
	index = i
	number = n
	eaten = ""
	targeted = false
	%Number.text = str(n)
	%Cookie.modulate = Color.WHITE
	%Number.show()
	%Robot.hide()

## who: "player" (a crumb is left) or "robot".
func eat(who:String) -> void:
	eaten = who
	targeted = false
	%Robot.hide()
	%Number.hide()
	%Cookie.modulate = Color(1, 1, 1, 0.15) if who == "player" else Color(0.3, 0.3, 0.3, 0.4)

func target(on:bool) -> void:
	targeted = on and eaten == ""
	%Robot.visible = targeted

func set_cursor(on:bool) -> void:
	%Cursor.visible = on

## A wrong pick: the cookie flashes red.
func wrong() -> void:
	%Cookie.modulate = Color(1, 0.4, 0.4)
	create_tween().tween_property(%Cookie, "modulate", Color.WHITE, 0.5)

func _on_gui_input(event:InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		picked.emit(index)
	elif event is InputEventScreenTouch and event.pressed:
		picked.emit(index)
