class_name Campanha
extends Resource
## A corrida do Rei da Mesa: a lista de andares, em ordem, e os perks que podem aparecer.
## Para reordenar, acrescentar ou tirar andares, edite dados/campanha.tres no inspetor.

@export var andares: Array[AndarDados] = []
@export var perks: Array[PerkDados] = []

## Os mundos na ordem em que aparecem (sem repetir).
func mundos() -> Array[MundoDados]:
	var list: Array[MundoDados] = []
	for f in andares:
		if f.mundo and not list.has(f.mundo):
			list.append(f.mundo)
	return list

func perk(id: String) -> PerkDados:
	for p in perks:
		if p.id == id:
			return p
	return null
