class_name Crowd
extends Node3D
## Foule qui saute sur place (mise à jour étalée pour rester légère).

var a: MultiMeshInstance3D
var b: MultiMeshInstance3D
var base: Array = []
var _t := 0.0
var _phase := 0

func _process(dt: float) -> void:
	_t += dt
	_phase = (_phase + 1) % 3
	for i in range(_phase, base.size(), 3):
		var x: Transform3D = base[i]
		x.origin.y += absf(sin(_t * 5.0 + i * 1.7)) * 0.28
		a.multimesh.set_instance_transform(i, x)
		b.multimesh.set_instance_transform(i, x)
