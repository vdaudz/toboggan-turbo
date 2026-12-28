class_name Props
extends RefCounted
## Petits décors animés, sans effet sur la course.

## Tourne sur lui-même (axe local).
class Spin extends Node3D:
	var axis := Vector3.UP
	var rate := 0.2
	func _process(dt: float) -> void:
		rotate_object_local(axis, rate * dt)

## Grande roue : l'anneau tourne, les nacelles restent droites.
class Wheel extends Node3D:
	var r := 24.0
	var n := 20
	var rate := 0.10
	var ring: Node3D
	var cars: MultiMeshInstance3D
	var _a := 0.0
	func _process(dt: float) -> void:
		_a += rate * dt
		ring.rotation.z = _a
		for i in n:
			var a := _a + TAU * i / n
			cars.multimesh.set_instance_transform(i, Transform3D(Basis(), Vector3(cos(a) * r, sin(a) * r - 1.5, 0)))

## Va-et-vient le long d'un câble ou d'une route : chaque objet fait la boucle.
class Cable extends Node3D:
	var path := PackedVector3Array()
	var items: Array[Node3D] = []
	var rate := 6.0          # m/s
	var turn := true         # se tourne vers sa direction
	var _len := 0.0
	var _t := 0.0
	func setup(p: PackedVector3Array) -> void:
		path = p
		for i in p.size() - 1:
			_len += p[i].distance_to(p[i + 1])
	func _process(dt: float) -> void:
		_t += dt * rate
		for i in items.size():
			var u := fposmod(_t + _len * i / items.size(), _len)
			for j in path.size() - 1:
				var l := path[j].distance_to(path[j + 1])
				if u <= l or j == path.size() - 2:
					items[i].position = path[j].lerp(path[j + 1], clampf(u / l, 0.0, 1.0))
					if turn:
						var d := path[j + 1] - path[j]
						items[i].rotation.y = lerp_angle(items[i].rotation.y, atan2(-d.x, -d.z), minf(1.0, dt * 1.5))
					break
				u -= l

## Baleine : elle fait surface, souffle, plonge, puis réapparaît un peu plus loin.
class Whale extends Node3D:
	var body: Node3D
	var home := Vector3.ZERO
	var reach := 60.0
	var period := 11.0
	var deep := 9.0
	var spout: CPUParticles3D
	var _t := 0.0
	var _rng := RandomNumberGenerator.new()
	func setup(b: Node3D, at: Vector3, sd: int) -> void:
		body = b
		home = at
		_rng.seed = sd
		_t = _rng.randf() * period
		add_child(body)
		spout = Fx.powder_trail()
		spout.amount = 24
		spout.lifetime = 1.4
		spout.direction = Vector3.UP
		spout.spread = 12
		spout.initial_velocity_min = 7.0 * scale.x
		spout.initial_velocity_max = 13.0 * scale.x
		spout.scale_amount_min = 1.5
		spout.scale_amount_max = 4.0
		spout.position = Vector3(0, 2.2, -4.0)
		body.add_child(spout)
		_move()
	func _move() -> void:
		position = home + Vector3(_rng.randf_range(-reach, reach), 0, _rng.randf_range(-reach, reach) * 0.4)
		rotation.y = _rng.randf() * TAU
	func _process(dt: float) -> void:
		_t += dt
		if _t > period:
			_t = 0.0
			_move()
		var u := _t / 5.5   # visible la première moitié du cycle
		body.visible = u < 1.0
		if u < 1.0:
			body.position = Vector3(0, -deep * (1.0 - sin(u * PI)), -14.0 * u)
			body.rotation.x = lerpf(0.55, -0.75, u)
		spout.emitting = u > 0.30 and u < 0.55

## Skieurs qui descendent en godillant près des bords ; ils s'écartent des bolides.
class Skiers extends Node3D:
	var track: Track
	var s0 := 0.0
	var s1 := 0.0
	var base := []       # [s, côté, écart relatif, vitesse, phase, nœud, écart d'évitement]
	var _t := 0.0
	func _process(dt: float) -> void:
		_t += dt
		var rs := get_tree().get_nodes_in_group("racers")
		for q in base:
			q[0] += q[3] * dt
			if q[0] > s1:
				q[0] = s0
			var w := track.half_width(q[0])
			var turn := sin(_t * 1.5 + q[4])
			var d: float = q[1] * w * q[2] + turn * w * 0.09
			var push := 0.0
			for r in rs:
				if absf(r.s - q[0]) < 16.0 and absf(r.d - d) < 4.0:
					push = q[1] * 4.0
			q[6] = lerpf(q[6], push, 1.0 - exp(-5.0 * dt))
			d = clampf(d + q[6], -w + 0.6, w - 0.6)
			var n: Node3D = q[5]
			n.position = track.point(q[0], d)
			n.rotation = Vector3(0, track.yaw_at(q[0]) - cos(_t * 1.5 + q[4]) * 0.55, turn * 0.28)
