class_name StormText
## Everything said in the Destroyed Forest, as Story specs: the crew talks on
## the move (the world never stops for it), each line fitted to who is
## actually in the run. A crewmate's line goes to Barnaby when they are not
## here, and solo runs read in the singular.

## Stepping into the smashed woods.
const START := [
	{"who": "barnaby", "solo": "THE OLD PATH RUNS RIGHT THROUGH THESE WOODS. NO TURNING BACK.", "crew": "THE OLD PATH RUNS RIGHT THROUGH THESE WOODS. STAY CLOSE, ALL OF YOU."},
]

## The first scorch mark.
const SPOTS := [
	{"who": "hilde", "text": "SEE THE SCORCH MARKS? LIGHTNING KEEPS COMING BACK TO THE SAME SPOTS.", "else": "barnaby"},
	{"who": "barnaby", "solo": "WHEN THE SPARKS RISE, I STAND CLEAR. THEN I GO.", "crew": "WHEN THE SPARKS RISE, STAND CLEAR. THEN GO!"},
]

## The first cracked log.
const SNAP := [
	{"who": "otto", "solo": "THAT CRACKED LOG WON'T HOLD ME FOR LONG.", "crew": "CRACKED LOGS WON'T HOLD FOR LONG. NO DAWDLING.", "else": "barnaby"},
]

## The first gap with the canopy coming down over it.
const CHOP := [
	{"who": "pip", "text": "BRANCHES COMING DOWN! CHOP ONE IN MID-AIR AND RIDE IT ACROSS!", "else": "barnaby"},
]

## The wide gap: two chops.
const CHOP_TWO := [
	{"who": "barnaby", "solo": "TOO WIDE FOR ONE CHOP. TWO, THEN.", "crew": "TOO WIDE FOR ONE CHOP. TWO, THEN. STEADY!"},
]

## The forest starts to give way.
const GROAN := [
	{"who": "pip", "text": "DID ANYONE ELSE HEAR THAT CREAK?", "else": "drop"},
	{"who": "barnaby", "solo": "THESE OLD TRUNKS WON'T STAND MUCH LONGER.", "crew": "THESE OLD TRUNKS WON'T STAND MUCH LONGER. BE READY."},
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
	{"who": "barnaby", "solo": "A VILLAGE GATE. LOOKS LIKE THE STORM GOT THERE FIRST.", "crew": "A VILLAGE! LOOKS LIKE THE STORM GOT THERE FIRST."},
]
