extends RefCounted

const BASE = preload("res://campaigns/campaign_store.gd")
const SQL = preload("res://systems/sqlite.gd")
const TABLE = "campaign_novel"
const PUBLIC_EVENT = "e.kind IN ('campaign_created','narration') AND json_valid(e.payload) AND coalesce(json_extract(e.payload,'$.visibility'),'player')='player' AND json_type(e.payload,'$.text')='text' AND length(trim(json_extract(e.payload,'$.text')))>0"

func prepare(id: String) -> Dictionary:
	var base = BASE.new()
	if not base.db_exists(id):
		return {"ok":false}
	return SQL.run(base.path_for(id), [SQL.stmt("CREATE TABLE IF NOT EXISTS campaign_novel(event_id INTEGER PRIMARY KEY REFERENCES events(id), title TEXT NOT NULL, prose TEXT NOT NULL, synopsis TEXT NOT NULL)")])

func next_passage(id: String) -> Dictionary:
	var result = SQL.run(BASE.new().path_for(id), [
		SQL.stmt("BEGIN"),
		SQL.stmt("SELECT event_id,prose FROM campaign_novel ORDER BY event_id DESC LIMIT 1"),
		SQL.stmt("SELECT e.id,substr(json_extract(e.payload,'$.text'),1,12000) AS text,substr(coalesce(json_extract(e.payload,'$.player_text'),(SELECT json_extract(r.payload,'$.player_text') FROM events r WHERE r.kind='mechanical_receipt' AND r.turn=e.turn AND json_valid(r.payload) AND json_extract(r.payload,'$.turn_id')=json_extract(e.payload,'$.turn_id') ORDER BY r.id DESC LIMIT 1),''),1,2000) AS player_text FROM events e WHERE "+PUBLIC_EVENT+" AND e.id>coalesce((SELECT max(event_id) FROM campaign_novel),0) ORDER BY e.id LIMIT 1"),
		SQL.stmt("COMMIT")
	], true)
	if not result.get("ok", false):
		return result
	var previous: Array = result["results"][1]
	var next: Array = result["results"][2]
	if next.is_empty():
		return {"ok":true}
	return {"ok":true,"event_id":int(next[0]["id"]),"text":next[0]["text"],"player_text":next[0]["player_text"],"previous_id":0 if previous.is_empty() else int(previous[0]["event_id"]),"previous_prose":"" if previous.is_empty() else str(previous[0]["prose"]).right(3000)}

func append_passage(id: String, source: Dictionary, passage: Dictionary) -> bool:
	var path = BASE.new().path_for(id)
	var result = SQL.run(path, [
		SQL.stmt("INSERT INTO campaign_novel(event_id,title,prose,synopsis) SELECT e.id,?,?,? FROM events e WHERE "+PUBLIC_EVENT+" AND e.id=? AND substr(json_extract(e.payload,'$.text'),1,12000)=? AND coalesce((SELECT max(event_id) FROM campaign_novel),0)=CAST(? AS INTEGER) ON CONFLICT(event_id) DO NOTHING",
			[passage["title"],passage["prose"],passage["synopsis"],source["event_id"],source["text"],source["previous_id"]]),
		SQL.stmt("SELECT event_id FROM campaign_novel WHERE event_id=?",[source["event_id"]])
	])
	return result.get("ok",false) and not result["results"][1].is_empty()

func chapters(id: String, include_prose: bool = false) -> Dictionary:
	var result=ordinary_chapters(id,include_prose)
	if not result.get("ok",false): return result
	var final=final_chapter(id)
	if not final.is_empty():
		final["event_id"]="final"
		result["chapters"].append(final)
	return result

func ordinary_chapters(id: String, include_prose: bool = false) -> Dictionary:
	var base = BASE.new()
	if not base.db_exists(id):
		return {"ok":false}
	var path = base.path_for(id)
	var exists = SQL.run(path,[SQL.stmt("SELECT 1 FROM sqlite_master WHERE type='table' AND name=?",[TABLE])],true)
	if not exists.get("ok",false):
		return exists
	if exists["results"][0].is_empty():
		return {"ok":true,"chapters":[]}
	var fields = "event_id,title,prose,synopsis" if include_prose else "event_id,title"
	var result = SQL.run(path,[SQL.stmt("SELECT "+fields+" FROM campaign_novel ORDER BY event_id")],true)
	if not result.get("ok",false):
		return result
	return {"ok":true,"chapters":result["results"][0]}

func chapter_text(id: String, event_id: String) -> String:
	if event_id=="final": return str(final_chapter(id).get("prose","Final chapter unavailable."))
	var result = SQL.run(BASE.new().path_for(id),[SQL.stmt("SELECT prose FROM campaign_novel WHERE event_id=?",[event_id])],true)
	if not result.get("ok",false) or result["results"][0].is_empty():
		return "This passage could not be read."
	return result["results"][0][0]["prose"]

func latest_synopsis(id: String) -> String:
	var path = BASE.new().path_for(id)
	var exists = SQL.run(path,[SQL.stmt("SELECT 1 FROM sqlite_master WHERE type='table' AND name=?",[TABLE])],true)
	if not exists.get("ok",false) or exists["results"][0].is_empty():
		return ""
	var result = SQL.run(path,[SQL.stmt("SELECT synopsis FROM campaign_novel WHERE event_id=(SELECT max(e.id) FROM events e WHERE "+PUBLIC_EVENT+")")],true)
	if not result.get("ok",false) or result["results"][0].is_empty():
		return ""
	return result["results"][0][0]["synopsis"]

func resume_brief(id: String) -> String:
	var final=final_chapter(id)
	if not final.is_empty(): return "Campaign completed.\n\n"+str(final["synopsis"])
	var base = BASE.new()
	var record = base.load_campaign(id)
	if record.is_empty():
		return "Campaign history is unavailable."
	var location = SQL.run(base.path_for(id),[SQL.stmt("SELECT name FROM locations WHERE id=?",[record.get("location_id","")])],true)
	var heading = ""
	if location.get("ok",false) and not location["results"][0].is_empty():
		heading = "Current location: "+str(location["results"][0][0]["name"])+"\n\n"
	var brief = latest_synopsis(id)
	if not brief.is_empty():
		return heading+brief
	var recent = SQL.run(base.path_for(id), [SQL.stmt("SELECT substr(json_extract(e.payload,'$.text'),1,650) AS text FROM events e WHERE "+PUBLIC_EVENT+" ORDER BY e.id DESC LIMIT 1")],true)
	if not recent.get("ok",false) or recent["results"][0].is_empty():
		return heading+"No recent campaign events are available."
	return heading+"Recent adventure\n"+str(recent["results"][0][0]["text"]).strip_edges()


func relevant_passages(id: String, subjects: Array) -> Array:
	if subjects.is_empty():
		return []
	var path = BASE.new().path_for(id)
	var exists = SQL.run(path,[SQL.stmt("SELECT 1 FROM sqlite_master WHERE type='table' AND name=?",[TABLE])],true)
	if not exists.get("ok",false) or exists["results"][0].is_empty():
		return []
	var terms: PackedStringArray = []
	var arguments: Array = []
	for subject in subjects:
		terms.append("(instr(lower(n.title),lower(?))>0 OR instr(lower(n.prose),lower(?))>0)")
		arguments.append_array([subject,subject])
	var result = SQL.run(path,[SQL.stmt("SELECT n.event_id,n.title,substr(n.prose,1,750) AS excerpt FROM campaign_novel n JOIN events e ON e.id=n.event_id WHERE "+PUBLIC_EVENT+" AND ("+" OR ".join(terms)+") ORDER BY n.event_id DESC LIMIT 4",arguments)],true)
	return result["results"][0] if result.get("ok",false) else []

func final_chapter(id: String) -> Dictionary:
	var result=SQL.run(BASE.new().path_for(id),[SQL.stmt("SELECT name FROM sqlite_master WHERE type='table' AND name='campaign_final_chapter'")],true)
	if not result.get("ok",false) or result["results"][0].is_empty():
		return {}
	result=SQL.run(BASE.new().path_for(id),[SQL.stmt("SELECT title,prose,synopsis FROM campaign_final_chapter WHERE id=1")],true)
	return result["results"][0][0] if result.get("ok",false) and not result["results"][0].is_empty() else {}

func save_final_chapter(id: String,passage: Dictionary) -> bool:
	var result=SQL.run(BASE.new().path_for(id),[SQL.stmt("CREATE TABLE IF NOT EXISTS campaign_final_chapter(id INTEGER PRIMARY KEY CHECK(id=1),title TEXT NOT NULL,prose TEXT NOT NULL,synopsis TEXT NOT NULL)"),SQL.stmt("INSERT INTO campaign_final_chapter(id,title,prose,synopsis) VALUES(1,?,?,?) ON CONFLICT(id) DO NOTHING",[passage["title"],passage["prose"],passage["synopsis"]])])
	return result.get("ok",false) and not final_chapter(id).is_empty()

# Fail closed on database errors; old campaigns without the table remain playable.
func completion_status(id: String) -> Dictionary:
	var path=BASE.new().path_for(id)
	var exists=SQL.run(path,[SQL.stmt("SELECT name FROM sqlite_master WHERE type='table' AND name='campaign_final_chapter'")],true)
	if not exists.get("ok",false):
		return {"ok":false}
	if exists["results"][0].is_empty():
		return {"ok":true,"completed":false}
	var result=SQL.run(path,[SQL.stmt("SELECT id FROM campaign_final_chapter WHERE id=1")],true)
	if not result.get("ok",false):
		return {"ok":false}
	return {"ok":true,"completed":not result["results"][0].is_empty()}

func request_final(id: String) -> bool:
	var result=SQL.run(BASE.new().path_for(id),[SQL.stmt("CREATE TABLE IF NOT EXISTS campaign_final_request(id INTEGER PRIMARY KEY CHECK(id=1))"),SQL.stmt("INSERT OR IGNORE INTO campaign_final_request(id) VALUES(1)")])
	return result.get("ok",false) and final_request_status(id).get("pending",false)

func final_request_status(id: String) -> Dictionary:
	var path=BASE.new().path_for(id)
	var completion=completion_status(id)
	if not completion.get("ok",false): return {"ok":false}
	if completion.get("completed",false): return {"ok":true,"pending":false}
	var exists=SQL.run(path,[SQL.stmt("SELECT name FROM sqlite_master WHERE type='table' AND name='campaign_final_request'")],true)
	if not exists.get("ok",false): return {"ok":false}
	if exists["results"][0].is_empty(): return {"ok":true,"pending":false}
	var result=SQL.run(path,[SQL.stmt("SELECT id FROM campaign_final_request WHERE id=1")],true)
	return {"ok":true,"pending":not result["results"][0].is_empty()} if result.get("ok",false) else {"ok":false}
