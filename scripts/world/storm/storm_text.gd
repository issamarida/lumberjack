class_name StormText
## Everything said in the Destroyed Forest, as Story specs: the crew talks on
## the move (the world never stops for it), each line fitted to who is
## actually in the run. A crewmate's line goes to Barnaby when they are not
## here, and solo runs read in the singular. The storm is the Old Squall,
## back for another go; by dawn it has rolled on north.

## Stepping into the smashed woods.
const START := [
	{"who": "barnaby", "solo": "THE SQUALL'S FLATTENED THE WHOLE WOOD. THE OLD PATH RUNS RIGHT THROUGH IT, SO THROUGH IT I GO.",
		"crew": "THE SQUALL'S FLATTENED THE WHOLE WOOD. THE OLD PATH RUNS RIGHT THROUGH IT. STAY CLOSE, ALL OF YOU."},
]

## The first scorch mark.
const SPOTS := [
	{"who": "hilde", "text": "SEE THE SCORCH MARKS? LIGHTNING KEEPS COMING BACK TO THE SAME SPOTS.", "else": "barnaby"},
	{"who": "hilde", "solo": "WHEN THE SPARKS RISE, I STAND CLEAR. THEN I GO.", "crew": "SPARKS RISE FIRST. STAND CLEAR, THEN GO.", "else": "barnaby"},
]

## The first cracked log.
const SNAP := [
	{"who": "otto", "solo": "CRACKED THROUGH THE HEART, THAT LOG. IT WON'T HOLD ME LONG.",
		"crew": "CRACKED THROUGH THE HEART. IT WON'T HOLD US LONG.", "else": "barnaby"},
]

## The first gap with the canopy coming down over it.
const CHOP := [
	{"who": "pip", "solo": "BRANCHES COMING DOWN! IF I CHOP ONE IN THE AIR, I'LL FLY ACROSS.",
		"crew": "BRANCHES COMING DOWN! CHOP ONE IN THE AIR AND YOU'LL FLY ACROSS!", "else": "barnaby"},
]

## The wide gap: two chops.
const CHOP_TWO := [
	{"who": "barnaby", "solo": "TOO WIDE FOR ONE CHOP. TWO, THEN.", "crew": "TOO WIDE FOR ONE CHOP. TWO, THEN. STEADY!"},
]

## The forest starts to give way.
const GROAN := [
	{"who": "pip", "text": "DID ANYONE ELSE HEAR THAT CREAK?", "else": "drop"},
	{"who": "barnaby", "solo": "THE SQUALL'S GOT HOLD OF THESE OLD TRUNKS. THEY WON'T STAND LONG.",
		"crew": "THE SQUALL'S GOT HOLD OF THESE OLD TRUNKS. BE READY TO RUN."},
]

const RUN := [
	{"who": "barnaby", "solo": "IT'S ALL COMING DOWN! RUN!", "crew": "THE WHOLE FOREST IS COMING DOWN! RUN!"},
]

const RUN_AGAIN := [
	{"who": "barnaby", "text": "AGAIN! RUN!"},
]

## Out through the treeline, into the dawn.
const DAWN := [
	{"who": "otto", "text": "LISTEN... THE RAIN HAS STOPPED.", "else": "barnaby"},
	{"who": "hilde", "text": "THE SQUALL'S MOVED ON NORTH. SAME WAY WE'RE GOING.", "else": "drop"},
	{"who": "barnaby", "solo": "A VILLAGE. LOOKS LIKE THE SQUALL GOT THERE FIRST.", "crew": "A VILLAGE! LOOKS LIKE THE SQUALL GOT THERE FIRST."},
]
