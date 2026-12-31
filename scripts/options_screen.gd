class_name OptionsScreen
extends Control
## Écran d'options, au titre et en pause (O, ou Y à la manette). Chaque changement s'applique tout de suite. Réglages : scripts/options.gd.

const TOP := 142.0
const STEP := 57.0

var main: Node
var at := 0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false

func open() -> void:
	at = 0
	_show(true)

func close() -> void:
	_show(false)

func _show(on: bool) -> void:
	visible = on
	main.overlay.visible = not on
	Sfx.play("ui" if on else "drop")
	queue_redraw()

## Tous les joueurs peuvent régler.
func control(devices: Dictionary) -> void:
	var rows := Options.rows()
	for d in devices:
		var p: PlayerInput = devices[d]
		if p.just("back") or p.just("pause") or p.just("options"):
			close()
			return
		if p.just("up") or p.just("down"):
			at = posmod(at + (1 if p.just("down") else -1), rows.size())
			Sfx.play("ui")
			queue_redraw()
		elif p.just("left") or p.just("right"):
			step(1 if p.just("right") else -1)

func step(way: int) -> void:
	var key: String = Options.rows()[at].key
	var was := Options.value(key)
	var custom := key == "profil" and not Options.custom.is_empty()
	Options.change(key, was if custom else was + way)   # « Personnalisé » : on revient d'abord au profil de départ
	if custom or Options.value(key) != was:
		Sfx.play("ui")
		main.apply_options()
	queue_redraw()

func _draw() -> void:
	var u := minf(size.y / 900.0, size.x / 1600.0)
	var x0 := size.x * 0.5 - 470 * u
	draw_rect(Rect2(Vector2.ZERO, size), Color(Hud.NAVY, 0.82 if main.state == main.RACE else 0.72))   # en pause, les jauges sont dessous
	Hud.text(self, Hud.F, Vector2(size.x * 0.5, 104 * u), "OPTIONS", 84 * u, Hud.GOLD, 1, 22 * u)
	var rows := Options.rows()
	for i in rows.size():
		var y := (TOP + i * STEP + (14 if i > 0 else 0)) * u
		var on := i == at
		Hud.rbox(self, Rect2(x0, y, 940 * u, 50 * u), Color(1, 1, 1, 0.97 if on else 0.13), 10 * u)
		var col := Hud.NAVY if on else Color.WHITE
		var v := Options.value(rows[i].key)
		var free: bool = i == 0 and not Options.custom.is_empty()
		Hud.text(self, Hud.FB, Vector2(x0 + 28 * u, y + 35 * u), rows[i].label, 29 * u, col)
		if v > 0 or free:
			Hud.text(self, Hud.FB, Vector2(x0 + 470 * u, y + 35 * u), "<", 30 * u, col, 1)
		if v < rows[i].picks.size() - 1 or free:
			Hud.text(self, Hud.FB, Vector2(x0 + 908 * u, y + 35 * u), ">", 30 * u, col, 1)
		Hud.text(self, Hud.F if i == 0 else Hud.FB, Vector2(x0 + 689 * u, y + 35 * u), Options.shown(rows[i].key), 29 * u, col, 1)
	Hud.text(self, Hud.FB, Vector2(size.x * 0.5, 838 * u), "Haut / Bas : choisir      Gauche / Droite : changer      B / Q / Échap : retour", 26 * u, Color("cfe5f4"), 1, 7 * u)
