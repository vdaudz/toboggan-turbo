class_name Options
extends RefCounted
## Choix du joueur : un profil graphique, les réglages qui s'en écartent, et le confort. Gardés dans user://options.cfg.
## Les outils (clips, captures, simulations, tests) ne lisent et n'écrivent jamais ce fichier. Écran : scripts/options_screen.gd.

const FILE := "user://options.cfg"
const COMFORT := {images = 2, vent = 1, secousse = 2}   # valeurs de départ
const FPS := [30, 60, 0]        # 0 : le rythme de l'écran
const SHAKE := [0.0, 0.5, 1.0]
const ORDER := ["fluide", "equilibre", "beau"]          # du plus léger au plus beau
const SHADOW := ["shadow_size", "shadow_distance", "shadow_cascades", "shadow_softness"]

static var profil := "beau"
static var custom := {}         # clé -> position du réglage, seulement là où il s'écarte du profil
static var comfort := COMFORT.duplicate()
static var file := ""           # vide : rien n'est lu ni écrit

static var _rows := []

## Lignes de l'écran : {key, label, picks: [[texte, {champ de Qualite: valeur}]]}. Les valeurs viennent des profils :
## les changer dans l'inspecteur suffit.
static func rows() -> Array:
	if _rows.is_empty():
		var q := ORDER.map(func(id): return load(Qualite.path(id)))
		var pick := func(names: Array, fields: Array) -> Array:
			return range(names.size()).map(func(i): return [names[i], fields.reduce(func(d, f): d[f] = q[i].get(f); return d, {})])
		var part := func(f: String) -> Array: return q.map(func(p): return "%.0f %%" % (p.get(f) * 100.0))
		_rows = [
			{key = "profil", label = "Profil", picks = q.map(func(p): return [p.title, {}])},
			{key = "finesse", label = "Finesse de l'image", picks = pick.call(part.call("scale"), ["scale"])},
			{key = "bords", label = "Bords lissés", picks = [["non", {msaa = 0, msaa_split = 0}], ["×2", {msaa = 1, msaa_split = 1}], ["×4", {msaa = 2, msaa_split = 1}]]},
			{key = "ombres", label = "Ombres", picks = pick.call(["courtes", "moyennes", "longues"], SHADOW)},
			{key = "contact", label = "Ombres de contact", picks = [["non", {contact = false}], ["oui", {contact = true}]]},
			{key = "relief", label = "Relief de la neige", picks = pick.call(["simple", "moyen", "fin"], ["octaves"])},
			{key = "decor", label = "Distance du décor", picks = pick.call(part.call("decor"), ["decor"])},
			{key = "miroir", label = "Miroir de Whistler", picks = [["une image sur deux", {mirror_every = 2}], ["chaque image", {mirror_every = 1}]]},
			{key = "images", label = "Limite d'images", picks = [["30 par seconde", {}], ["60 par seconde", {}], ["celle de l'écran", {}]]},
			{key = "vent", label = "Neige dans le vent", picks = [["non", {}], ["oui", {}]]},
			{key = "secousse", label = "Secousse de caméra", picks = SHAKE.map(func(k): return ["%.0f %%" % (k * 100.0), {}])},
		]
	return _rows

static func row(key: String) -> Dictionary:
	return rows().filter(func(q): return q.key == key)[0]

## Position du réglage dans un profil.
static func _in_profile(key: String, id: String) -> int:
	var q: Qualite = load(Qualite.path(id))
	var picks: Array = row(key).picks
	for i in picks.size():
		if picks[i][1].keys().all(func(f): return q.get(f) == picks[i][1][f]):
			return i
	return picks.size() - 1

static func value(key: String) -> int:
	if key == "profil":
		return ORDER.find(profil)
	return comfort[key] if comfort.has(key) else custom.get(key, _in_profile(key, profil))

static func shown(key: String) -> String:
	return "Personnalisé" if key == "profil" and not custom.is_empty() else row(key).picks[value(key)][0]

static func change(key: String, to: int) -> void:
	to = clampi(to, 0, row(key).picks.size() - 1)
	if key == "profil":
		profil = ORDER[to]
		custom.clear()
	elif comfort.has(key):
		comfort[key] = to
	elif to == _in_profile(key, profil):
		custom.erase(key)
	else:
		custom[key] = to
	save()

## Le profil choisi, avec ses écarts.
static func quality() -> Qualite:
	var base: Qualite = load(Qualite.path(profil))
	if custom.is_empty():
		return base
	var q: Qualite = base.duplicate()
	q.title = "Personnalisé"
	for key in custom:
		var fields: Dictionary = row(key).picks[custom[key]][1]
		for f in fields:
			q.set(f, fields[f])
	return q

## Pour le tableau du banc d'essai : tout ce qui s'écarte du profil.
static func describe() -> String:
	var out := []
	for q in rows():
		if custom.has(q.key) or (q.key == "vent" and comfort.vent == 0):
			out.append("%s : %s" % [q.label.to_lower(), shown(q.key)])
	return load(Qualite.path(profil)).title + (" (%s)" % ", ".join(out) if out else "")

static func fps() -> int:
	return FPS[comfort.images]

static func shake() -> float:
	return SHAKE[comfort.secousse]

static func wind() -> bool:
	return comfort.vent == 1

# ------------------------------------------------------------ fichier

static func reset(id := Qualite.DEFAULT) -> void:
	profil = id
	custom = {}
	comfort = COMFORT.duplicate()

## Au lancement. Un joueur retrouve ses choix ; un outil part toujours des mêmes réglages.
static func start(args: PackedStringArray, headless: bool, from := FILE) -> void:
	file = ""
	if Qualite.for_tool(args, headless):
		reset(Qualite.choice(args, headless))
		return
	file = from
	restore(from)
	for a in args:   # demandé au lancement : l'emporte sur le choix gardé
		if a.begins_with("--qualite="):
			profil = Qualite.choice(args, headless)
			custom = {}

## Faux si le fichier manque ou est illisible. Une ligne inconnue ou hors limites est ignorée, les autres sont gardées.
static func restore(from: String) -> bool:
	reset()
	if not FileAccess.file_exists(from):
		return false
	var f := ConfigFile.new()
	if f.load(from) != OK:
		return false
	var id: Variant = f.get_value("image", "profil", profil)
	if id is String and id in ORDER:
		profil = id
	for q in rows():
		if q.key == "profil":
			continue
		var v: Variant = f.get_value("confort" if comfort.has(q.key) else "image", q.key, -1)
		if not (v is int) or v < 0 or v >= q.picks.size():
			continue
		if comfort.has(q.key):
			comfort[q.key] = v
		elif v != _in_profile(q.key, profil):
			custom[q.key] = v
	return true

static func save() -> void:
	if file == "":
		return
	var f := ConfigFile.new()
	f.set_value("image", "profil", profil)
	for key in custom:
		f.set_value("image", key, custom[key])
	for key in comfort:
		f.set_value("confort", key, comfort[key])
	f.save(file)
