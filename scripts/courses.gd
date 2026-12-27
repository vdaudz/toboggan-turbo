class_name Courses
extends RefCounted
## Liste des pistes, dans l'ordre de l'écran de choix.

const IDS := ["quebec", "montreal", "charlevoix", "tremblant", "whistler"]

static func make(i: int) -> Course:
	match IDS[i]:
		"montreal": return CourseMontreal.new()
		"charlevoix": return CourseCharlevoix.new()
		"tremblant": return CourseTremblant.new()
		"whistler": return CourseWhistler.new()
	return CourseQuebec.new()

## Piste demandée en ligne de commande : --piste=whistler (ou -1).
static func from_args() -> int:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--piste="):
			return IDS.find(a.get_slice("=", 1))
	return -1
