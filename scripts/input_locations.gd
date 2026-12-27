class_name InputLocations
extends RefCounted
## Distingue Maj/Ctrl gauche et droite (impossible via Input seul).
static var _held := {}

static func feed(e: InputEvent) -> void:
	if e is InputEventKey and e.location != KEY_LOCATION_UNSPECIFIED:
		_held[[e.physical_keycode, e.location]] = e.pressed

static func held(key: Key, loc: KeyLocation) -> bool:
	return _held.get([key, loc], false) and Input.is_physical_key_pressed(key)
