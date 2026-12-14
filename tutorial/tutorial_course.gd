class_name TutorialCourse
extends RefCounted
## orden de las estaciones


const IDS: Array[StringName] = [
	&"move",
	&"camera",
	&"freelook",
	&"jump",
	&"sprint",
	&"slide",
	&"climb",
	&"pause",
	&"character",
	&"gancho",
	&"rapido",
	&"doble_salto",
	&"bomb",
	&"tag",
	&"extra_life",
	&"void",
	&"spectator",
]

const TITLES: PackedStringArray = [
	"Movimiento",
	"Cámara",
	"Mirada libre",
	"Salto",
	"Correr",
	"Deslizarse",
	"Trepar",
	"Pausa",
	"Personaje",
	"Gancho",
	"Rápido",
	"Doble salto",
	"Doble vida",
	"Pasar la bomba",
	"Vida extra",
	"Vacío",
	"Espectador",
]


static func count() -> int:
	return IDS.size()


static func title_at(index: int) -> String:
	if index < 0 or index >= TITLES.size():
		return ""
	return TITLES[index]


static func index_of(id: StringName) -> int:
	return IDS.find(id)
