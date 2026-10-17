class_name Crew
## The four lake lumberjacks who raft south every autumn.
##
## Barnaby is always played by the solo player or the room's host. Friends who
## join a room play his old crewmates: Hilde, Pip and Otto. Each one reads as a
## different person at a glance by silhouette (pom-pom and braid, short and
## shaggy, tall with a flat cap and a long beard), never by colour alone.
## Their art lives in Sprites (UPPERS, AXE_BIG, portraits).

const BARNABY := 0
const HILDE := 1
const PIP := 2
const OTTO := 3

const NAMES := ["BARNABY", "HILDE", "PIP", "OTTO"]
const KEYS := ["barnaby", "hilde", "pip", "otto"]
## Flannel colours: off-screen arrows, sparkle trails, name tags, end card.
const COLORS := [Color("e8604f"), Color("5fb562"), Color("5d9ae0"), Color("f0c24a")]


static func name_of(jack: int) -> String:
	return NAMES[clampi(jack, 0, 3)]


static func color_of(jack: int) -> Color:
	return COLORS[clampi(jack, 0, 3)]


static func index_of(key: String) -> int:
	return KEYS.find(key)


## "BARNABY", "BARNABY AND HILDE", "BARNABY, HILDE AND PIP".
static func join_names(jacks: Array) -> String:
	var names: Array[String] = []
	for j: int in jacks:
		names.append(name_of(j))
	if names.size() <= 1:
		return names[0] if names.size() == 1 else ""
	return ", ".join(names.slice(0, names.size() - 1)) + " AND " + names[-1]
