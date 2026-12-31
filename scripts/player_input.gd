class_name PlayerInput
extends RefCounted
## Entrées d'un joueur : manette (dev >= 0) ou clavier (KB1 = ZQSD/WASD, KB2 = flèches).

const KB1 := -1
const KB2 := -2

var dev := 0
var steer := 0.0
var drift_axis := 0.0    # stick droit : direction du dérapage
var drift_hold := false  # gâchette RT / touche : dérape du côté où l'on tourne
var _now := {}
var _prev := {}

func _init(d: int) -> void:
	dev = d

func label() -> String:
	return "Clavier WASD" if dev == KB1 else ("Clavier flèches" if dev == KB2 else "Manette %d" % (dev + 1))

func just(a: String) -> bool:
	return _now.get(a, false) and not _prev.get(a, false)

func held(a: String) -> bool:
	return _now.get(a, false)

## Nom de la touche de figure, pour l'aide à l'écran.
func trick_key() -> String:
	return "W" if dev == KB1 else ("MAJ DROITE" if dev == KB2 else "Y")

func update() -> void:
	_prev = _now
	_now = {}
	if dev >= 0:
		var x := Input.get_joy_axis(dev, JOY_AXIS_LEFT_X)
		var y := Input.get_joy_axis(dev, JOY_AXIS_LEFT_Y)
		var dl := Input.is_joy_button_pressed(dev, JOY_BUTTON_DPAD_LEFT)
		var dr := Input.is_joy_button_pressed(dev, JOY_BUTTON_DPAD_RIGHT)
		steer = _dead(x, 0.15) + (1.0 if dr else 0.0) - (1.0 if dl else 0.0)
		steer = clampf(steer, -1, 1)
		drift_axis = _dead(Input.get_joy_axis(dev, JOY_AXIS_RIGHT_X), 0.35)
		drift_hold = Input.get_joy_axis(dev, JOY_AXIS_TRIGGER_RIGHT) > 0.35
		_now = {
			left = x < -0.55 or dl, right = x > 0.55 or dr,
			up = y < -0.55 or Input.is_joy_button_pressed(dev, JOY_BUTTON_DPAD_UP),
			down = y > 0.55 or Input.is_joy_button_pressed(dev, JOY_BUTTON_DPAD_DOWN),
			ok = Input.is_joy_button_pressed(dev, JOY_BUTTON_A),
			back = Input.is_joy_button_pressed(dev, JOY_BUTTON_B),
			jump = Input.is_joy_button_pressed(dev, JOY_BUTTON_A),
			item = Input.is_joy_button_pressed(dev, JOY_BUTTON_X) or Input.is_joy_button_pressed(dev, JOY_BUTTON_RIGHT_SHOULDER),
			pause = Input.is_joy_button_pressed(dev, JOY_BUTTON_START),
			trick = Input.is_joy_button_pressed(dev, JOY_BUTTON_Y),
			options = Input.is_joy_button_pressed(dev, JOY_BUTTON_Y),
			mirror = Input.is_joy_button_pressed(dev, JOY_BUTTON_DPAD_DOWN),   # croix seulement : le stick dirige
		}
		return
	var one := dev == KB1
	var l := _k(KEY_A if one else KEY_LEFT)
	var r := _k(KEY_D if one else KEY_RIGHT)
	steer = (1.0 if r else 0.0) - (1.0 if l else 0.0)
	drift_axis = 0.0
	drift_hold = _k(KEY_SHIFT, KEY_LOCATION_LEFT) if one else (_k(KEY_DOWN) or _k(KEY_CTRL, KEY_LOCATION_RIGHT))
	_now = {
		left = l, right = r, up = _k(KEY_W if one else KEY_UP), down = _k(KEY_S if one else KEY_DOWN),
		ok = _k(KEY_SPACE) if one else _k(KEY_ENTER),
		back = _k(KEY_Q) if one else _k(KEY_BACKSPACE),
		jump = _k(KEY_SPACE) if one else _k(KEY_UP),
		item = _k(KEY_E) if one else _k(KEY_ENTER),
		pause = _k(KEY_ESCAPE) if one else false,
		trick = _k(KEY_W) if one else _k(KEY_SHIFT, KEY_LOCATION_RIGHT),
		options = one and _k(KEY_O),
		mirror = _k(KEY_S) if one else _k(KEY_SLASH),   # flèche bas = drift du clavier 2 ; la touche voisine de MAJ droite (É)
	}

func _k(key: Key, loc := KEY_LOCATION_UNSPECIFIED) -> bool:
	if loc != KEY_LOCATION_UNSPECIFIED:
		return InputLocations.held(key, loc)
	return Input.is_physical_key_pressed(key)

func _dead(x: float, z: float) -> float:
	return 0.0 if absf(x) < z else signf(x) * (absf(x) - z) / (1.0 - z)
