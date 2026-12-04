class_name CampaignStyle
extends RefCounted

const CHAIN_WINDOW := 4.
const PULSE_SECONDS := .22
## Chime pitches rise by a whole tone per step up to this many steps.
const CHIME_STEPS := 6

## Bonuses extend existing score ownership: a defeated ID can pay only once.
## Pause/story/menu time never reaches this step, and base score is not lost.
static func step(w,dt: float) -> void:
	w.chain_time=maxf(0.,w.chain_time-dt)
	w.chain_pulse=maxf(0.,w.chain_pulse-dt)
	if w.chain_time<=0.:w.chain=0
	if not w.score_popups.is_empty():
		for popup in w.score_popups:popup.age=float(popup.age)+dt
		w.score_popups=w.score_popups.filter(func(p):return float(p.age)<1.)

static func defeat(w,e: Dictionary,base: int,style: String) -> void:
	var id: String=str(e.id)
	if w.awarded.has(id):return
	w.kills+=1;w.award(id,base)
	w.chain=w.chain+1 if w.chain_time>0. else 1;w.chain_time=CHAIN_WINDOW;w.best_chain=maxi(w.best_chain,w.chain);w.section_best_chain=maxi(w.section_best_chain,w.chain)
	# Feel only: a pulse for the badge and a chime that rises with the chain.
	if w.chain>=2:w.chain_pulse=PULSE_SECONDS;w.pending_events.append("chain:%d"%mini(w.chain,CHIME_STEPS+1))
	var bonus: int=mini(4,maxi(0,w.chain-1))*25+(25 if style in ["melee","stomp"] else 0)
	if bonus>0:
		w.award(id+":style",bonus)
		w.score_popups.append({"p":Vector2(float(e.x),float(e.y)-75.),"age":0.,"bonus":bonus,"chain":w.chain})
		while w.score_popups.size()>5:w.score_popups.pop_front()
