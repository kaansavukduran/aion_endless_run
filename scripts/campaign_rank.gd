class_name CampaignRank
extends RefCounted

## Mission 1 result rank. Every cleared mission earns at least C; points only
## add, nothing is locked or taken away, and the score itself is unchanged.
## Each part is capped, so one strength cannot hide what the next rank needs.
const PARTS := [
	{"key":"rescue","points":35,"target":6},
	{"key":"damage","points":25},
	{"key":"secret","points":15,"target":2},
	{"key":"chain","points":15,"target":6},
	{"key":"continue","points":10}]
const GRADES := [["S",85],["A",65],["B",40],["C",0]]

static func part_points(w,key: String) -> int:
	var spec: Dictionary=PARTS.filter(func(p):return p.key==key)[0]
	var full: float=float(spec.points)
	match key:
		"rescue":return roundi(full*minf(1.,float(w.life_rescues())/float(spec.target)))
		"damage":return int(full) if int(w.losses)==0 else (15 if int(w.losses)<=2 else (5 if int(w.losses)<=4 else 0))
		"secret":return roundi(full*minf(1.,float(CampaignStory.secret_count(w))/float(spec.target)))
		"chain":return roundi(full*minf(1.,float(w.best_chain)/float(spec.target)))
		"continue":return int(full) if int(w.continues_used)==0 else 0
	return 0

static func total(w) -> int:
	var sum:=0
	for spec in PARTS:sum+=part_points(w,str(spec.key))
	return sum

static func grade(w) -> String:
	var points:=total(w)
	for g in GRADES:
		if points>=int(g[1]):return str(g[0])
	return "C"

## The next grade and the part with the most missing points ("" when S).
static func advice(w) -> Dictionary:
	var current:=grade(w)
	if current=="S":return {}
	var next: String=str(GRADES[GRADES.map(func(g):return g[0]).find(current)-1][0])
	var best_key:="";var best_gap:=0
	for spec in PARTS:
		var gap: int=int(spec.points)-part_points(w,str(spec.key))
		if gap>best_gap:best_gap=gap;best_key=str(spec.key)
	return {"grade":next,"part":best_key}
