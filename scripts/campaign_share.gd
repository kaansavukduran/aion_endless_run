class_name CampaignShare
extends RefCounted

## 0.73.0 result sharing: one short plain-text line handed to the platform.
## It names only the game, the route date, the hero and this mission's
## results. There is no player name, no device detail, no link and no request.

static func game_name() -> String:
	return str(ProjectSettings.get_setting("application/config/name","Aion Endless Run"))

## `today` is the calendar day the streak is measured against.
static func line(host,today: String) -> String:
	var w=host.world
	var parts: Array[String]=[game_name()]
	if str(w.daily)!="":parts.append(host.t("daily_route")+" "+str(w.daily))
	parts.append(host.old("name_"+str(w.character)))
	parts.append(host.t("share_score")%int(w.score))
	parts.append(host.t("rank_label")%CampaignRank.grade(w))
	var days:=CampaignProgress.streak(host.saved,today)
	if days>0:parts.append(host.t("streak_days")%days)
	parts.append(host.t("share_medals")%w.run_medals.size())
	parts.append(host.t("share_berries")%w.run_berries.size())
	return " · ".join(parts)

## Web: the system share sheet when the browser has one, else the clipboard.
## Native: the system clipboard. Returns "share" or "copy".
static func send(text: String) -> String:
	if OS.has_feature("web"):
		var how=JavaScriptBridge.eval("(()=>{const t="+JSON.stringify(text)+";const copy=()=>{try{navigator.clipboard.writeText(t).catch(()=>{})}catch(_){}};if(navigator.share){navigator.share({text:t}).catch(e=>{if(!e||e.name!=='AbortError')copy()});return 'share'}if(navigator.clipboard){copy();return 'copy'}return ''})()")
		if str(how) in ["share","copy"]:return str(how)
	DisplayServer.clipboard_set(text)
	return "copy"
