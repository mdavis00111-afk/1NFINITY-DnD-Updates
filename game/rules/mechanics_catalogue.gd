extends RefCounted
## Read-only executable-catalogue foundation. Gameplay routes are wired in later stages.

const SQL = preload("res://systems/sqlite.gd")
const CAT = preload("res://rules/catalog.gd")
const TRACE = preload("res://systems/turn_trace.gd")
const DATABASE = "res://data/mechanics_catalogue.db"
const DIGEST = "res://data/mechanics_catalogue.sha256"
const SCHEMA_VERSION = 4
const FORMAT = "mechanics-v1"

static var bundle: Dictionary = {}

static func load_bundle() -> Dictionary:
	if not bundle.is_empty():
		return {"ok":true}
	var expected = FileAccess.get_file_as_string(DIGEST).strip_edges()
	if expected.length()!=64 or not FileAccess.file_exists(DATABASE) or FileAccess.get_sha256(DATABASE)!=expected:
		return {"ok":false,"code":"catalogue_integrity","error":"Mechanical catalogue checksum mismatch."}
	var response = SQL.run(DATABASE, [
		SQL.stmt("PRAGMA user_version"),
		SQL.stmt("SELECT key,value FROM bundle_meta"),
		SQL.stmt("SELECT * FROM rule_source"),
		SQL.stmt("SELECT * FROM record ORDER BY record_key"),
		SQL.stmt("SELECT * FROM record_rule ORDER BY record_key,source_key"),
		SQL.stmt("SELECT * FROM operation ORDER BY record_key,ordinal"),
		SQL.stmt("SELECT * FROM receipt_field ORDER BY record_key,field"),
		SQL.stmt("SELECT catalog_category,catalog_id,icon_ref FROM item_presentation WHERE ruleset=? AND catalog_revision=?",[CAT.RULESET,CAT.REVISION]),
		SQL.stmt("SELECT record_key,parameters_json FROM equipment_profile"),
		SQL.stmt("SELECT family,parameters_json FROM attack_parameter"),
	], true)
	if not response.get("ok",false):
		return {"ok":false,"code":"catalogue_read","error":response.get("error","Mechanical catalogue could not be read.")}
	var rows: Array = response.get("results",[])
	if rows.size()!=10 or rows[0].size()!=1 or str(rows[0][0].get("user_version",""))!=str(SCHEMA_VERSION):
		return {"ok":false,"code":"catalogue_schema","error":"Mechanical catalogue schema is unsupported."}
	var metadata = {}
	for row in rows[1]:
		metadata[row["key"]]=row["value"]
	var written = CAT.new().database_path()
	if metadata.get("format")!=FORMAT or metadata.get("capability_version")!="1" or metadata.get("ruleset")!=CAT.RULESET or metadata.get("raw_revision")!=CAT.REVISION or written.is_empty() or metadata.get("raw_sha256")!=FileAccess.get_sha256(written):
		return {"ok":false,"code":"catalogue_rules","error":"Mechanical catalogue does not match the pinned written rules."}
	var sources = {}
	for row in rows[2]:
		sources[row["source_key"]]=row
	var records = {}
	var active = {}
	for row in rows[3]:
		var key = row["record_key"]
		var profile = row.duplicate()
		profile["raw"]=sources[row["primary_raw_key"]]
		profile["rules"]=[]
		profile["operations"]=[]
		profile["receipt"]=[]
		for field in ["inputs","requires","capabilities"]:
			profile[field]=JSON.parse_string(profile[field+"_json"])
			profile.erase(field+"_json")
		records[key]=profile
		if str(row["active"])=="1":
			active[[row["category"],row["canonical_id"]]]=key
	for row in rows[4]:
		records[row["record_key"]]["rules"].append(sources[row["source_key"]])
	for row in rows[5]:
		records[row["record_key"]]["operations"].append({"ordinal":int(row["ordinal"]),"opcode":row["opcode"],"version":int(row["opcode_version"]),"params":JSON.parse_string(row["params_json"]),"when":JSON.parse_string(row["when_json"]),"output":row["output_key"]})
	for row in rows[6]:
		records[row["record_key"]]["receipt"].append({"field":row["field"],"selector":JSON.parse_string(row["selector_json"]),"visibility":row["visibility"]})
	var icons = {}
	for row in rows[7]:
		if row["icon_ref"] is String:
			icons[[row["catalog_category"],row["catalog_id"]]]=row["icon_ref"]
	var equipment = {}
	for row in rows[8]:
		var parameters = JSON.parse_string(row["parameters_json"])
		if not parameters is Dictionary:
			return {"ok":false,"code":"catalogue_schema","error":"Invalid equipment parameters."}
		equipment[row["record_key"]]=parameters
	var attacks = {}
	for row in rows[9]:
		var parameters = JSON.parse_string(row["parameters_json"])
		if not parameters is Dictionary:
			return {"ok":false,"code":"catalogue_schema","error":"Invalid attack parameters."}
		attacks[row["family"]]=parameters
	bundle={"records":records,"active":active,"icons":icons,"equipment":equipment,"attacks":attacks}
	return {"ok":true}

static func lookup(category: String,id: String,revision: int = 0,campaign_database: String = "") -> Dictionary:
	var loaded = load_bundle()
	var result = loaded
	if loaded["ok"]:
		var key = bundle["active"].get([category,id],"") if revision==0 else "%s/%s/%d" % [category,id,revision]
		var profile: Dictionary = bundle["records"].get(key,{})
		result = {"ok":false,"code":"catalogue_missing","error":"Pinned mechanical profile unavailable."} if profile.is_empty() else {"ok":true,"profile":profile.duplicate(true),"executable":profile["coverage"]=="executable"}
	if not campaign_database.is_empty() and (not result["ok"] or not result.get("executable",false)):
		TRACE.captured_entry(TRACE.context_for_database(campaign_database),"Godot","Godot","Mechanical catalogue coverage",{"category":category,"id":id,"revision":revision,"status":result.get("code",result.get("profile",{}).get("coverage","unknown"))})
	return result

static func written_raw(source: Dictionary) -> Dictionary:
	if source.get("ruleset")!=CAT.RULESET or source.get("source_revision")!=CAT.REVISION or source.get("distribution")!="public-link":
		return {}
	return CAT.new().pinned_record(str(source.get("category","")),str(source.get("canonical_id","")))

static func item_icon_ref(category: String,id: String) -> String:
	if not load_bundle().get("ok",false):
		return ""
	return bundle["icons"].get([category,id],"")

static func equipment_parameters(id: String) -> Dictionary:
	if not load_bundle().get("ok",false):
		return {}
	var key = bundle["active"].get(["equipment",id],"")
	return bundle["equipment"].get(key,{}).duplicate(true)

static func attack_parameters(family: String) -> Dictionary:
	if not load_bundle().get("ok",false):
		return {}
	return bundle["attacks"].get(family,{}).duplicate(true)
