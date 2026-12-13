extends RefCounted
## Free-text orders: turns an order typed in plain words into something the game can act on,
## and writes the chief of staff's read-back so the player sees how it was understood.
## It runs offline: the words are matched against the map's place names, the order of battle
## and a vocabulary of military verbs. Design: docs/design/orders-and-command-rules.md,
## section "Free-text orders".
##
## parse(text, ctx) -> Dictionary. ctx is built by main.gd:
##   "recipient": entity or null     who the order goes to unless the text opens "To X:"
##   "entities":  Array of entities  formations and brigades of both sides
##   "enemy":     Array of {"pos": Vector2, "facing": Vector2, "side": String}
##   "marked":    Vector2 or null    a point the player marked on the map
## An entity is {"label", "aliases" (normalised), "friendly", "depth", "is_unit", "pos",
## "facing", "spread" (positions of its troops), ...whatever main.gd needs to find it again}.
## Positions are world coordinates: x east, y south, 1 unit = 100 m.

const LEVEL_WORDS := ["", "detailed steps", "directed task", "mission", "directive", "free hand"]

## Verb vocabulary: the first word of each list is the game's name for the task.
const VERBS := {
	"attack": ["attack", "assault", "storm", "take", "seize", "capture", "carry", "clear", "drive",
		"charge", "strike", "fall on", "secure", "envelop", "turn"],
	"advance": ["advance", "march", "move", "go", "proceed", "cross", "push", "press", "ride", "come",
		"occupy", "enter", "follow", "join", "close up"],
	"hold": ["hold", "defend", "stand", "remain", "halt", "stay", "stop", "wait", "dig in"],
	"support": ["support", "assist", "reinforce", "aid", "help", "relieve"],
	"screen": ["screen", "cover", "guard", "watch", "observe", "protect"],
	"withdraw": ["withdraw", "retire", "fall back", "retreat", "pull back", "disengage", "break off"],
	"pin": ["pin", "fix", "engage", "demonstrate", "bombard", "shell", "fire on"],
	"form": ["form up", "form", "deploy", "assemble", "concentrate", "rally"],
	"extend": ["extend", "prolong", "link up", "connect"],
	"report": ["report"],
}
## Words before a verb-like word that show it is being used as a noun ("the attack").
const NOUN_MARKERS := ["the", "a", "an", "in", "his", "their", "our", "your", "my", "frontal", "this", "that", "its"]
const FREE_PHRASES := ["as you see fit", "at your discretion", "use your judgement", "use your judgment",
	"use your own judgement", "use your own judgment", "as you think best", "as you judge best",
	"free hand", "act as you think", "as circumstances require", "as the situation requires",
	"on your own initiative", "act independently"]
const STRICT_PHRASES := ["exactly as", "to the letter", "strictly", "without deviation", "precisely as"]
const INTENT_SPLITS := [" so that ", " in order to ", " in order that ", " so as to ", " because ",
	" my intent is ", " my intention is ", " the aim is ", " the object is ", " the purpose is "]
const INTENT_STARTS := ["my intent", "my intention", "the aim", "the object", "the purpose", "intent",
	"i intend", "i mean to", "i wish", "i want", "we must", "we will", "we shall", "i ", "we ", "it is ",
	"there is ", "there are "]
const LIMIT_STARTS := ["do not", "dont", "never", "on no account", "under no circumstances", "you are not",
	"you must not", "you will not", "not to", "avoid", "no further", "but do not", "but dont"]
const COMPASS := {"north": Vector2(0, -1), "south": Vector2(0, 1), "east": Vector2(1, 0), "west": Vector2(-1, 0)}
const KIND_GROUPS := {
	"village": ["village", "town", "fortress"], "town": ["town", "fortress", "village"],
	"wood": ["wood"], "forest": ["wood"], "woods": ["wood"],
	"hill": ["hill"], "height": ["hill"], "heights": ["hill"], "ridge": ["hill"],
	"river": ["stream"], "stream": ["stream"], "brook": ["stream"],
	"fortress": ["fortress"], "works": ["works"]}
## Ordinary words that may be written with a capital and are not names.
const COMMON := ["to", "the", "and", "then", "with", "your", "you", "all", "at", "once", "keep", "rest",
	"reserve", "first", "second", "third", "army", "corps", "division", "brigade", "regiment", "battalion",
	"battalions", "guns", "cavalry", "infantry", "artillery", "general", "prince", "crown", "his", "royal",
	"highness", "majesty", "excellency", "sir", "enemy", "austrian", "austrians", "saxon", "saxons",
	"prussian", "prussians", "north", "south", "east", "west", "headquarters", "report", "send", "also",
	"but", "until", "when", "after", "before", "now", "immediately", "god", "king", "emperor", "guard",
	"reserve", "left", "right", "centre", "center", "flank", "wing", "our", "their", "have", "has", "will",
	"shall", "must", "should", "may", "can", "not", "for", "from", "that", "this", "there", "here", "who",
	"what", "where", "are", "was", "were", "been", "being", "they", "them", "she", "her", "him"]

var gazetteer: Array = []          # {"name", "norm", "kind", "at", "rx", "ry", "line"}
var map_height := 240.0
var _known_words := {}             # every word that occurs in a place name
var _verb_task := {}               # verb phrase -> task
var _verb_list: Array = []         # verb phrases, longest first
var _rx := {}                      # compiled patterns


func _init(scenario: Dictionary) -> void:
	map_height = float(scenario["map"]["height_km"]) * 10.0
	for p in scenario.get("places", []):
		var r := 3.0
		if p["kind"] == "town":
			r = 4.0
		elif p["kind"] == "fortress":
			r = 6.0
		_add_place(str(p["name"]), str(p["kind"]), _world(p["at"]), r, r)
	for w in scenario.get("woods", []):
		_add_place(str(w["name"]), "wood", _world(w["at"]), float(w["radius_km"][0]) * 10.0, float(w["radius_km"][1]) * 10.0)
	for w in scenario.get("works", []):
		_add_place(str(w["name"]), "works", _world(w["at"]), float(w["radius_km"]) * 10.0, float(w["radius_km"]) * 10.0)
	for h in scenario.get("relief", {}).get("hills", []):
		var r: float = float(h["spread_km"]) * 5.0
		var hill_name := str(h["name"])
		if _find_place(norm(hill_name)).is_empty():
			_add_place(hill_name, "hill", _world(h["at"]), r, r)
		else:
			# A hill that shares a village's name can be called "the heights of X" or "X heights".
			_add_place(hill_name + " heights", "hill", _world(h["at"]), r, r)
			_add_place("heights of " + hill_name, "hill", _world(h["at"]), r, r)
	for s in scenario.get("relief", {}).get("streams", []):
		var line := PackedVector2Array()
		for pt in s["line"]:
			line.append(_world(pt))
		_add_place(str(s["name"]), "stream", line[line.size() / 2], 0.0, 0.0, line)
	gazetteer.sort_custom(func(a, b): return str(a["norm"]).length() > str(b["norm"]).length())
	for task in VERBS:
		for v in VERBS[task]:
			_verb_task[v] = task
			_verb_list.append(v)
	_verb_list.sort_custom(func(a, b): return str(a).length() > str(b).length())
	_compile("word", "[^\\s,.;:!?()\"]+")
	_compile("addressee", "(?i)^\\s*to\\s+(?:the\\s+)?(?:general\\s+|his royal highness\\s+)?([^:\\n]{2,60}?)\\s*:\\s*")
	_compile("marked", "\\b(?:the )?(?:point (?:i have |that i have |i )?marked|marked point|point marked)\\b")
	_compile("enemy_flank_a", "\\b(?:the )?(right|left|centre|center|rear|flank)(?: flank| wing)? of (?:the )?(enemy|austrian|saxon|prussian)s?(?: presumed)?(?: position| army| line| forces)?\\b")
	_compile("enemy_flank_b", "\\b(?:the )?(enemy|austrian|saxon|prussian)s?(?: presumed)?(?: position| army| line)? (right|left|centre|center|rear|flank)(?: flank| wing)?\\b")
	_compile("enemy_front", "\\b(?:the )?(?:enemy|austrians?|saxons?|prussians?)(?: guns| battery| line| position)? (?:to|on|in|at) your (front|left|right|rear)\\b")
	_compile("enemy", "\\b(?:the )?(enemy|austrians|saxons|prussians)(?: position| army| line| forces| guns)?\\b")
	_compile("feature_dir", "\\b(?:the )?(wood|woods|forest|village|town|height|heights|hill|ridge|river|stream|brook) (?:to|on|in|at) your (front|left|right|rear)\\b")
	_compile("your_dir", "\\b(?:to |on |towards |toward )?your (front|left|right|rear)\\b")
	_compile("the_dir", "\\b(?:to|on|towards|toward) the (left|right|front|rear|north|south|east|west)\\b")
	_compile("anaphor", "\\bthe (village|town|wood|woods|forest|hill|height|heights|ridge|river|stream|brook|fortress|works)\\b")
	_compile("edge_before", "(north|south|east|west)(?:ern)? (?:edge|side|end|part|half|face|corner) of(?: the)? ?$")
	_compile("compass_before", "(north|south|east|west) of(?: the)? ?$")
	_compile("rel_before", "(behind|beyond|past|in front of|short of|before)(?: the)? ?$")
	_compile("via_before", "(?:through|via|by way of|across|over|by)(?: the)? ?$")
	_compile("edge_after", "^ ?(north|south|east|west)(?:ern)? (?:edge|side|end|face|corner)")
	_compile("flank_after", "^ ?(right|left|rear|front)\\b(?! of)")
	_compile("flank_before", "(right|left|rear)(?: flank| wing)? of(?: the)? ?$")
	_compile("force_all", "\\bwith (?:all|your whole|the whole|your entire|the entire|everything)(?: of)?(?: your| the)?(?: \\w+)?")
	_compile("force_part", "\\bwith (?:only )?((?:one|two|three|four|five|six|seven|eight|nine|ten|\\d+|a|half|part of|a part of|some of)(?: of)?(?: your| the)?(?: \\w+)? ?(?:battalions?|regiments?|brigades?|divisions?|squadrons?|batteries|battery|corps|guns|force|command|detachment|troops|men)|part|a part|half|a detachment)")
	_compile("force_rest", "\\b(?:the |your )?(rest|remainder|remaining \\w+|others?|(?:one|two|three|four|five|six|\\d+) (?:battalions?|regiments?|brigades?|divisions?|squadrons?|batteries|battery))\\b")
	_compile("timing", "\\b(at once|immediately|without delay|at the earliest|as soon as possible|as soon as you can|as early as possible|at dawn|at daybreak|at first light|at noon|at dusk|at \\d{1,2}(?: \\d{2})?(?: oclock| am| pm)?)\\b")
	_compile("unit_like", "\\b(\\d+(?:st|nd|rd|th) (?:guard )?(?:brigade|division|corps|regiment)|[ivx]+ corps|brigade [a-z]+)\\b")
	_compile("until_touch", " until you (?:touch|reach|meet|join|link up with|connect with|find) ")
	_compile("subject", "^(?:you|your command|your troops|your corps|your division|your brigade|your army) (?:will|are to|shall|must|should|is to)(?: now| then| at once)? ")
	_compile("lead", "^(?:and |then |next |first |finally |afterwards |now |also |please |, )+")


func _compile(key: String, pattern: String) -> void:
	_rx[key] = RegEx.create_from_string(pattern)


func _world(at: Array) -> Vector2:
	return Vector2(float(at[0]) * 10.0, map_height - float(at[1]) * 10.0)


func _add_place(place: String, kind: String, at: Vector2, rx: float, ry: float, line := PackedVector2Array()) -> void:
	var n := norm(place)
	gazetteer.append({"name": place, "norm": n, "kind": kind, "at": at, "rx": rx, "ry": ry, "line": line})
	for w in n.split(" ", false):
		_known_words[w] = true


func _find_place(n: String) -> Dictionary:
	for g in gazetteer:
		if g["norm"] == n:
			return g
	return {}


## Lower case, accents folded, possessives and punctuation dropped; commas kept as " , ".
static func norm(s: String) -> String:
	var t := s.to_lower()
	var folds := {"ä": "a", "ö": "o", "ü": "u", "ß": "ss", "é": "e", "è": "e", "ê": "e", "á": "a", "à": "a",
		"í": "i", "ó": "o", "ú": "u", "ý": "y", "č": "c", "š": "s", "ž": "z", "ř": "r", "ě": "e", "ů": "u",
		"ñ": "n", "ç": "c", "’": "'", "‘": "'", "–": " ", "—": " ", "-": " "}
	for k in folds:
		t = t.replace(k, folds[k])
	t = t.replace("'s ", " ").replace("s' ", "s ")
	if t.ends_with("'s"):
		t = t.substr(0, t.length() - 2)
	t = t.replace("'", "").replace(",", " , ")
	var out := ""
	for i in t.length():
		var ch := t[i]
		if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9") or ch == " " or ch == ",":
			out += ch
		else:
			out += " "
	while out.contains("  "):
		out = out.replace("  ", " ")
	return out.strip_edges()


# ------------------------------------------------------------------ parsing ----

func parse(text: String, ctx: Dictionary) -> Dictionary:
	var out := {
		"text": text, "addressee": null, "recipient": ctx.get("recipient", null), "steps": [], "limits": [],
		"reserve": {}, "intent": "", "level": 3, "level_why": "", "halt_first": false, "report": false,
		"unknown": [], "notes": [], "not_understood": [], "problems": [], "blocked": false,
		"main_task": "hold", "main_target": null, "summary": "", "readback": ""}
	var body := text.strip_edges()
	if body == "":
		out["problems"].append("Write the order, or pick words from the lists.")
		out["blocked"] = true
		out["readback"] = out["problems"][0]
		return out

	# Who is it for? "To the Crown Prince: ..." overrides the unit that was clicked.
	var m: RegExMatch = _rx["addressee"].search(body)
	if m != null:
		var who := norm(m.get_string(1))
		var found := _resolve_entity(who, ctx, true)
		if found.is_empty():
			out["problems"].append("No commander or formation of yours is called \"%s\"." % m.get_string(1).strip_edges())
		elif found.has("ambiguous"):
			out["problems"].append("\"%s\" could be %s. Say which." % [m.get_string(1).strip_edges(), found["ambiguous"]])
		else:
			out["addressee"] = found
			out["recipient"] = found
		body = body.substr(m.get_end(0))
	var me = out["recipient"]
	var state := {"ctx": ctx, "me": me, "history": [], "out": out}

	var whole := norm(body)
	var free := false
	var strict := false
	for p in FREE_PHRASES:
		if whole.contains(p):
			free = true
			whole = whole.replace(p, " ")
	for p in STRICT_PHRASES:
		if whole.contains(p):
			strict = true

	var intents := PackedStringArray()
	for raw_sentence in _sentences(body):
		var sentence: String = raw_sentence
		var n := norm(sentence)
		for p in FREE_PHRASES:
			n = n.replace(p, " ")
		n = _tidy(n)
		if n == "":
			continue
		n = _fuzzy(sentence, n, ctx, out)
		_flag_unknown(sentence, n, ctx, out)
		# A sentence about somebody else, or about what the writer wants, is situation and intent.
		if _is_intent_sentence(n, state):
			intents.append(sentence.strip_edges())
			_mentions(n, state, true)              # so that "the wood" later can refer back to it
			continue
		n = _strip_subject(n, state)
		var purpose := ""
		for sp in INTENT_SPLITS:
			var at := (" " + n + " ").find(sp)
			if at >= 0:
				purpose = _raw_after(sentence, sp.strip_edges())
				n = _tidy((" " + n + " ").substr(0, at))
				break
		if purpose != "":
			intents.append(purpose)
		for clause in _clauses(n):
			_read_clause(clause, state)
	out["intent"] = " ".join(intents)

	_merge_steps(out)
	_infer_level(out, free, strict)
	_pick_main(out, intents, state)
	if out["steps"].is_empty() and out["limits"].is_empty() and out["reserve"].is_empty() \
			and not out["report"] and out["intent"] == "" and out["problems"].is_empty():
		out["problems"].append("I cannot find a task in this order.")
	for u in out["unknown"]:
		out["problems"].append("\"%s\" is not on the map or in the order of battle." % u)
	out["blocked"] = not out["problems"].is_empty()
	out["readback"] = _readback(out)
	return out


func _sentences(body: String) -> PackedStringArray:
	var parts := PackedStringArray()
	var cur := ""
	for i in body.length():
		var ch := body[i]
		if ch == "." or ch == ";" or ch == "!" or ch == "?" or ch == "\n":
			# "9.30" and "St. X" are not sentence ends.
			var digit_next := i + 1 < body.length() and body[i + 1] >= "0" and body[i + 1] <= "9"
			if ch == "." and digit_next:
				cur += ch
				continue
			if cur.strip_edges() != "":
				parts.append(cur)
			cur = ""
		else:
			cur += ch
	if cur.strip_edges() != "":
		parts.append(cur)
	return parts


func _tidy(n: String) -> String:
	var t := n
	while t.contains("  "):
		t = t.replace("  ", " ")
	t = t.strip_edges()
	while t.begins_with(", "):
		t = t.substr(2)
	while t.ends_with(" ,"):
		t = t.substr(0, t.length() - 2)
	return t.strip_edges()


## The original wording after a marker such as "so that", for showing the intent verbatim.
func _raw_after(sentence: String, marker: String) -> String:
	var at := sentence.to_lower().find(marker)
	if at < 0:
		return sentence.strip_edges()
	return sentence.substr(at).strip_edges()


func _is_intent_sentence(n: String, state: Dictionary) -> bool:
	for s in INTENT_STARTS:
		if n.begins_with(s):
			return true
	var t := n.substr(4) if n.begins_with("the ") else n
	for word in ["enemy", "austrian", "saxon", "prussian", "benedek", "moltke"]:
		if t.begins_with(word) and not _starts_with_verb(t):
			return true
	# Another formation as the subject: "First Army attacks frontally at dawn and needs you".
	var me = state["me"]
	for e in state["ctx"].get("entities", []):
		for a in e["aliases"]:
			if t.begins_with(a + " ") or t == a:
				return not _same_entity(e, me)
	return false


func _same_entity(a, b) -> bool:
	return a != null and b != null and a.get("id", "a") == b.get("id", "b")


func _strip_subject(n: String, state: Dictionary) -> String:
	var t := n
	var me = state["me"]
	if me != null:
		var body := t.substr(4) if t.begins_with("the ") else t
		for a in me["aliases"]:
			for aux in [" will ", " is to ", " shall ", " must ", " should ", " are to "]:
				if body.begins_with(a + aux):
					return _tidy(body.substr((a + aux).length()))
	var m: RegExMatch = _rx["subject"].search(t)
	if m != null:
		t = t.substr(m.get_end(0))
	return _tidy(t)


func _starts_with_verb(n: String) -> bool:
	var v := _verb_at(n, 0)
	return not v.is_empty()


## A verb phrase starting at this position, allowing -s and -ing endings.
func _verb_at(n: String, at: int) -> Dictionary:
	if at > 0 and n[at - 1] != " ":
		return {}
	for v in _verb_list:
		for ending in ["", "s", "es", "ing"]:
			var form: String = v + ending
			if n.substr(at, form.length()) == form:
				var end := at + form.length()
				if end == n.length() or n[end] == " ":
					return {"verb": v, "task": _verb_task[v], "end": end}
	return {}


## First verb in the clause that is not being used as a noun.
func _first_verb(n: String) -> Dictionary:
	var words := n.split(" ")
	var at := 0
	var prev := ""
	for w in words:
		var v := _verb_at(n, at)
		if not v.is_empty() and not NOUN_MARKERS.has(prev):
			v["at"] = at
			return v
		prev = w
		at += w.length() + 1
	return {}


## Split a sentence into clauses at "then", "and" or a comma when a new command follows.
func _clauses(n: String) -> PackedStringArray:
	var out := PackedStringArray()
	var words := n.split(" ", false)
	var cur := PackedStringArray()
	var i := 0
	while i < words.size():
		var w := words[i]
		if (w == "and" or w == "then" or w == "," or w == "but") and not cur.is_empty():
			var j := i + 1
			while j < words.size() and ["and", "then", ",", "next", "also", "afterwards", "finally", "you", "will", "to", "but"].has(words[j]):
				j += 1
			var rest := " ".join(words.slice(j))
			var starts := _starts_with_verb(rest)
			for s in LIMIT_STARTS:
				if rest.begins_with(s):
					starts = true
			if rest.begins_with("keep ") or rest.begins_with("leave ") or rest.begins_with("hold back "):
				starts = true
			if starts:
				out.append(" ".join(cur))
				cur = PackedStringArray()
				i = j
				continue
		cur.append(w)
		i += 1
	if not cur.is_empty():
		out.append(" ".join(cur))
	return out


func _read_clause(clause: String, state: Dictionary) -> void:
	var out: Dictionary = state["out"]
	var n := _tidy(clause)
	var lead: RegExMatch = _rx["lead"].search(n)
	if lead != null:
		n = n.substr(lead.get_end(0))
	if n == "":
		return
	var is_limit := n.contains("no further than") or n.contains("not beyond") or n.contains("not past")
	for s in LIMIT_STARTS:
		if n.begins_with(s):
			is_limit = true
	var is_reserve := n.contains("reserve") and not is_limit

	var condition := ""
	var until_at := n.find(" until ")
	var touch: RegExMatch = _rx["until_touch"].search(n)
	if until_at >= 0 and touch == null:
		condition = n.substr(until_at + 1)
	# What follows "until" is a condition, not part of the task: leave its names out.
	var scan := n.substr(0, until_at) if condition != "" else n
	var found := _mentions(scan, state, is_limit)
	var mentions: Array = found["mentions"]
	var masked: String = found["masked"]

	if is_limit:
		var limit := {"text": n, "kind": "restriction", "place": null, "condition": condition}
		var words := " " + masked + " "
		if words.contains(" beyond ") or words.contains(" past ") or words.contains(" further ") or words.contains(" cross ") \
				or words.contains(" leave ") or words.contains(" pursue ") or words.contains(" enter "):
			limit["kind"] = "not_beyond"
		elif words.contains(" attack ") or words.contains(" engage ") or words.contains(" assault ") or words.contains(" bring on "):
			limit["kind"] = "no_attack"
		for mn in mentions:
			if condition == "" or int(mn["s"]) < until_at:
				limit["place"] = mn
				break
		if condition != "":
			out["notes"].append("\"%s\" is a condition, and conditional orders are not modelled yet, so the limit stands until you lift it" % condition)
		out["limits"].append(limit)
		return

	if is_reserve:
		var res := {"force": "", "place": null}
		var fm: RegExMatch = _rx["force_rest"].search(masked)
		if fm != null:
			res["force"] = fm.get_string(1)
		if not mentions.is_empty():
			res["place"] = mentions[0]
		out["reserve"] = res
		return

	var verb := _first_verb(masked)
	if verb.is_empty():
		out["not_understood"].append(clause.strip_edges())
		return
	if verb["task"] == "report":
		out["report"] = true
		return
	var step := {"task": verb["task"], "verb": verb["verb"], "objective": null, "via": [], "force": "",
		"partial": false, "timing": "", "direction": "", "condition": condition}
	var touch_at := touch.get_start(0) if touch != null else -1
	var direction = null
	var stream = null
	for mn in mentions:
		if condition != "" and int(mn["s"]) > until_at:
			continue
		if mn["role"] == "via":
			step["via"].append(mn)
			continue
		if touch_at >= 0:
			if int(mn["s"]) > touch_at:
				step["objective"] = mn
			elif mn["kind"] == "direction":
				direction = mn
			elif step["objective"] == null:
				step["objective"] = mn
			continue
		if step["objective"] == null:
			step["objective"] = mn
			if mn["kind"] == "stream":
				stream = mn
		elif stream != null and step["objective"] == stream and mn["located"] and int(mn["s"]) - int(stream["e"]) <= 12:
			# "cross the Bistritz at Sadowa": the place fixes where on the river.
			var joined: Dictionary = mn.duplicate()
			joined["label"] = "%s at %s" % [stream["label"], mn["label"]]
			step["objective"] = joined
			stream = null
		elif verb["task"] == "support" and mn["kind"] == "formation" and step["objective"]["kind"] != "formation":
			step["objective"] = mn
	if direction != null:
		step["direction"] = direction["label"]
		if step["objective"] == null:
			step["objective"] = direction
	if step["objective"] == null and not step["via"].is_empty():
		step["objective"] = step["via"].pop_back()       # "march through Benatek" = march to Benatek
	var f: RegExMatch = _rx["force_part"].search(masked)
	if f != null:
		step["force"] = "with " + f.get_string(1)
		step["partial"] = true
	else:
		f = _rx["force_all"].search(masked)
		if f != null:
			step["force"] = f.get_string(0).strip_edges()
	var t: RegExMatch = _rx["timing"].search(masked)
	if t != null:
		step["timing"] = t.get_string(1)
		if step["timing"].begins_with("at ") and not ["at once", "at the earliest"].has(step["timing"]):
			_note_once(out, "a clock time is written into the order, but timed plans are not modelled yet")
	if condition != "":
		_note_once(out, "\"%s\" is a condition, and conditional orders are not modelled yet" % condition)
	out["steps"].append(step)


func _note_once(out: Dictionary, text: String) -> void:
	if not out["notes"].has(text):
		out["notes"].append(text)


# ------------------------------------------------------------- references ----

## Everything in the clause that names a place, a formation or a position.
## Returns {"mentions": Array sorted by position, "masked": the clause with those names blanked}.
func _mentions(n: String, state: Dictionary, plain: bool) -> Dictionary:
	var ctx: Dictionary = state["ctx"]
	var me = state["me"]
	var found: Array = []
	var masked := n

	# The point the player marked on the map.
	for m: RegExMatch in _rx["marked"].search_all(masked):
		var marked = ctx.get("marked", null)
		if marked == null:
			state["out"]["problems"].append("No point is marked on the map. Right-click the map to mark one.")
		found.append(_mention(m.get_start(0), m.get_end(0), "the point marked on the map", marked, "marked", marked != null))
	masked = _blank(masked, found)

	# The enemy's flanks, centre and rear, worked out from where his troops stand.
	for key in ["enemy_flank_a", "enemy_flank_b"]:
		for m: RegExMatch in _rx[key].search_all(masked):
			var part: String = m.get_string(1) if key == "enemy_flank_a" else m.get_string(2)
			var nation: String = m.get_string(2) if key == "enemy_flank_a" else m.get_string(1)
			found.append(_enemy_part(m.get_start(0), m.get_end(0), part, nation, ctx, me))
		masked = _blank(masked, found)
	for m: RegExMatch in _rx["enemy_front"].search_all(masked):
		found.append(_toward(m.get_start(0), m.get_end(0), "enemy", m.get_string(1), ctx, me))
	masked = _blank(masked, found)
	for m: RegExMatch in _rx["feature_dir"].search_all(masked):
		found.append(_toward(m.get_start(0), m.get_end(0), m.get_string(1), m.get_string(2), ctx, me))
	masked = _blank(masked, found)

	# Places by name, longest names first.
	for g in gazetteer:
		for at in _occurrences(masked, g["norm"]):
			found.append(_place_mention(at, at + str(g["norm"]).length(), g, me))
		masked = _blank(masked, found)

	# Formations and commanders by name.
	var aliases: Array = ctx.get("alias_order", [])
	for a in aliases:
		for at in _occurrences(masked, a):
			var e := _resolve_entity(a, ctx, false)
			if e.is_empty():
				continue
			if e.has("ambiguous"):
				state["out"]["problems"].append("\"%s\" could be %s. Say which." % [a, e["ambiguous"]])
				continue
			var mn := _mention(at, at + str(a).length(), e["label"], e["pos"], "formation", false)
			mn["entity"] = e
			found.append(mn)
		masked = _blank(masked, found)

	# "the village", "the wood": the last one named, or failing that the nearest.
	for m: RegExMatch in _rx["anaphor"].search_all(masked):
		var kinds: Array = KIND_GROUPS[m.get_string(1)]
		var g := {}
		for h in state["history"]:
			if kinds.has(h["kind"]):
				g = h
		var note := ""
		if g.is_empty() and me != null:
			g = _nearest_of(kinds, me["pos"])
			if not g.is_empty():
				note = "\"the %s\" taken to be %s" % [m.get_string(1), g["name"]]
		if g.is_empty():
			state["out"]["problems"].append("Which %s do you mean?" % m.get_string(1))
			continue
		var mn := _place_mention(m.get_start(0), m.get_end(0), g, me)
		if note != "":
			state["out"]["notes"].append(note)
		found.append(mn)
	masked = _blank(masked, found)

	# Bare directions and the bare enemy.
	for key in ["your_dir", "the_dir"]:
		for m: RegExMatch in _rx[key].search_all(masked):
			found.append(_direction(m.get_start(0), m.get_end(0), m.get_string(1), me))
		masked = _blank(masked, found)
	for m: RegExMatch in _rx["enemy"].search_all(masked):
		var prev := masked.substr(0, m.get_start(0)).strip_edges()
		found.append(_enemy_part(m.get_start(0), m.get_end(0), "nearest", m.get_string(1), ctx, me))
	masked = _blank(masked, found)

	# Units that sound real but are not in the order of battle.
	for m: RegExMatch in _rx["unit_like"].search_all(masked):
		if not state["out"]["unknown"].has(m.get_string(1)):
			state["out"]["unknown"].append(m.get_string(1))

	found.sort_custom(func(a, b): return int(a["s"]) < int(b["s"]))
	for mn in found:
		_modify(mn, n, masked, state, plain)
		if mn.has("gaz"):
			state["history"].append(mn["gaz"])
	# A friendly formation's flank: "the Crown Prince's right", "right of the 7th Division".
	return {"mentions": found, "masked": masked}


func _mention(s: int, e: int, label: String, at, kind: String, located: bool) -> Dictionary:
	return {"s": s, "e": e, "label": label, "at": at, "kind": kind, "located": located, "role": "", "note": ""}


func _blank(masked: String, found: Array) -> String:
	var t := masked
	for mn in found:
		var s: int = mn["s"]
		var e: int = mn["e"]
		if t.substr(s, e - s).contains("#"):
			continue
		t = t.substr(0, s) + "#".repeat(e - s) + t.substr(e)
	return t


## Whole-word occurrences of a phrase that have not been blanked already.
func _occurrences(masked: String, phrase: String) -> Array:
	var out: Array = []
	var from := 0
	while true:
		var at := masked.find(phrase, from)
		if at < 0:
			break
		var end := at + phrase.length()
		var left_ok := at == 0 or masked[at - 1] == " "
		var right_ok := end == masked.length() or masked[end] == " "
		if left_ok and right_ok:
			out.append(at)
		from = end
	return out


func _place_label(g: Dictionary) -> String:
	if g["kind"] == "wood" or g["kind"] == "stream" or g["kind"] == "works" or (g["kind"] == "hill" and not str(g["norm"]).begins_with("heights of")):
		return "the " + str(g["name"])
	return str(g["name"])


func _place_mention(s: int, e: int, g: Dictionary, me) -> Dictionary:
	var at: Vector2 = g["at"]
	if g["kind"] == "stream":
		at = _nearest_on_line(g["line"], me["pos"] if me != null else at)
	var mn := _mention(s, e, _place_label(g), at, "stream" if g["kind"] == "stream" else "place", true)
	mn["gaz"] = g
	return mn


func _nearest_on_line(line: PackedVector2Array, p: Vector2) -> Vector2:
	var best := line[0]
	var best_d := INF
	for i in line.size() - 1:
		var q := Geometry2D.get_closest_point_to_segment(p, line[i], line[i + 1])
		var d := p.distance_to(q)
		if d < best_d:
			best_d = d
			best = q
	return best


func _nearest_of(kinds: Array, p: Vector2) -> Dictionary:
	var best := {}
	var best_d := INF
	for g in gazetteer:
		if not kinds.has(g["kind"]):
			continue
		var at: Vector2 = g["at"] if g["kind"] != "stream" else _nearest_on_line(g["line"], p)
		var d := p.distance_to(at)
		if d < best_d:
			best_d = d
			best = g
	return best


## Name of the nearest village, town or wood, for telling the player where a point is.
func near_name(p: Vector2) -> String:
	var g := _nearest_of(["village", "town", "fortress", "wood"], p)
	if g.is_empty():
		return ""
	return str(g["name"])


## The gazetteer entry under a map position, if the player clicked on or near one.
func place_at(p: Vector2, reach: float = 5.0) -> Dictionary:
	var best := {}
	var best_d := INF
	for g in gazetteer:
		if g["kind"] == "hill" or g["kind"] == "works":
			continue
		var at: Vector2 = g["at"] if g["kind"] != "stream" else _nearest_on_line(g["line"], p)
		var d := p.distance_to(at)
		var r: float = maxf(float(g["rx"]), float(g["ry"]))
		var limit := maxf(reach, r) if g["kind"] != "stream" else 2.0
		if d <= limit and d < best_d:
			best_d = d
			best = g
	return best


## Places a hurried reader could take this one for: the same sort of feature within 3 km,
## or one whose name looks alike. Nearest and most alike first, three at most.
func confusable(g: Dictionary) -> Array:
	var kinds: Array = [g["kind"]]
	if ["village", "town", "fortress"].has(g["kind"]):
		kinds = ["village", "town"]
	var scored: Array = []
	for other in gazetteer:
		if other["norm"] == g["norm"] or not kinds.has(other["kind"]) or other["kind"] == "stream":
			continue
		var d: float = Vector2(other["at"]).distance_to(g["at"])
		var alike := _edit_distance(str(other["norm"]), str(g["norm"]))
		if d <= 30.0 or alike <= 3:
			scored.append([d - (20.0 if alike <= 3 else 0.0), other])
	scored.sort_custom(func(a, b): return float(a[0]) < float(b[0]))
	var out: Array = []
	for i in mini(3, scored.size()):
		out.append(scored[i][1])
	return out


func _right_of(f: Vector2) -> Vector2:
	return Vector2(-f.y, f.x)


func _enemy_part(s: int, e: int, part: String, nation: String, ctx: Dictionary, me) -> Dictionary:
	var who := "enemy"
	if nation.begins_with("austrian"):
		who = "Austrian"
	elif nation.begins_with("saxon"):
		who = "Saxon"
	elif nation.begins_with("prussian"):
		who = "Prussian"
	var units: Array = []
	for u in ctx.get("enemy", []):
		if who != "Saxon" or u["side"] == "saxony":
			units.append(u)
	if units.is_empty():
		return _mention(s, e, "the %s" % who.to_lower(), null, "enemy", false)
	if part == "nearest":
		var from: Vector2 = me["pos"] if me != null else units[0]["pos"]
		var best: Vector2 = units[0]["pos"]
		for u in units:
			if from.distance_to(u["pos"]) < from.distance_to(best):
				best = u["pos"]
		var mn := _mention(s, e, "the %s" % ("enemy" if who == "enemy" else who + "s"), best, "enemy", false)
		mn["label"] += " (nearest by %s)" % near_name(best)
		return mn
	var mid := Vector2.ZERO
	var face := Vector2.ZERO
	for u in units:
		mid += u["pos"]
		face += u["facing"]
	mid /= float(units.size())
	face = face.normalized() if face.length() > 0.01 else Vector2(-1, 0)
	var at := mid
	var word := "centre"
	if part == "rear":
		at = mid - face * 20.0
		word = "rear"
	elif part == "right" or part == "left" or part == "flank":
		var axis := _right_of(face) * (1.0 if part == "right" else -1.0)
		if part == "flank" and me != null:
			# "the enemy flank" with no side given: the one nearer the recipient.
			var mine: Vector2 = me["pos"]
			axis = _right_of(face) * (1.0 if (mine - mid).dot(_right_of(face)) > 0.0 else -1.0)
		units.sort_custom(func(a, b): return (a["pos"] - mid).dot(axis) > (b["pos"] - mid).dot(axis))
		var take := maxi(1, int(ceil(units.size() * 0.15)))
		at = Vector2.ZERO
		for i in take:
			at += units[i]["pos"]
		at /= float(take)
		word = "flank" if part == "flank" else part + " flank"
	return _mention(s, e, "the %s %s, around %s" % [who if who != "enemy" else "enemy", word, near_name(at)], at, "enemy", true)


func _dir_vector(word: String, me) -> Vector2:
	if COMPASS.has(word):
		return COMPASS[word]
	if me == null:
		return Vector2.ZERO
	var f: Vector2 = me["facing"]
	match word:
		"front":
			return f
		"rear":
			return -f
		"right":
			return _right_of(f)
		"left":
			return -_right_of(f)
	return Vector2.ZERO


## "the wood to your front", "the enemy on your left": the nearest one in that direction.
func _toward(s: int, e: int, what: String, where: String, ctx: Dictionary, me) -> Dictionary:
	var phrase := "the %s to your %s" % [what, where]
	if me == null:
		return _mention(s, e, phrase, null, "direction", false)
	var dir := _dir_vector(where, me)
	var from: Vector2 = me["pos"]
	if what == "enemy":
		var best = null
		for u in ctx.get("enemy", []):
			var d: Vector2 = u["pos"] - from
			if d.length() > 0.1 and d.normalized().dot(dir) > 0.5 and (best == null or d.length() < from.distance_to(best)):
				best = u["pos"]
		if best == null:
			return _mention(s, e, phrase + " (none known there)", null, "enemy", false)
		return _mention(s, e, "%s (by %s)" % [phrase, near_name(best)], best, "enemy", true)
	var kinds: Array = KIND_GROUPS[what]
	var pick := {}
	var pick_d := INF
	for g in gazetteer:
		if not kinds.has(g["kind"]):
			continue
		var at: Vector2 = g["at"] if g["kind"] != "stream" else _nearest_on_line(g["line"], from)
		var d: Vector2 = at - from
		if d.length() > 0.1 and d.normalized().dot(dir) > 0.5 and d.length() < pick_d:
			pick_d = d.length()
			pick = g
	if pick.is_empty():
		return _mention(s, e, phrase + " (none on the map)", null, "direction", false)
	var mn := _place_mention(s, e, pick, me)
	mn["note"] = "%s = %s" % [phrase, pick["name"]]
	return mn


func _direction(s: int, e: int, word: String, me) -> Dictionary:
	var dir := _dir_vector(word, me)
	var label := "to your %s" % word if not COMPASS.has(word) else "to the %s" % word
	if me == null or dir == Vector2.ZERO:
		return _mention(s, e, label, null, "direction", false)
	var from: Vector2 = me["pos"]
	var at := from + dir * 15.0
	# Name the nearest village in that direction so the read-back says where "left" is.
	var pick := ""
	var pick_d := INF
	for g in gazetteer:
		if not ["village", "town", "fortress"].has(g["kind"]):
			continue
		var d: Vector2 = g["at"] - from
		if d.length() > 2.0 and d.normalized().dot(dir) > 0.7 and d.length() < pick_d:
			pick_d = d.length()
			pick = str(g["name"])
	var mn := _mention(s, e, label, at, "direction", false)
	if pick != "":
		mn["note"] = "%s = %s, towards %s" % [label.trim_prefix("to "), _compass_word(dir), pick]
	else:
		mn["note"] = "%s = %s" % [label.trim_prefix("to "), _compass_word(dir)]
	mn["dir"] = dir
	return mn


func _compass_word(d: Vector2) -> String:
	var names := ["east", "south-east", "south", "south-west", "west", "north-west", "north", "north-east"]
	var a := fposmod(atan2(d.y, d.x), TAU)
	return names[int(round(a / (TAU / 8.0))) % 8]


## Apply the words around a reference: "north edge of", "south of", "behind", "through", and
## a friendly formation's flank ("the Crown Prince's right").
func _modify(mn: Dictionary, n: String, masked: String, state: Dictionary, plain: bool) -> void:
	var me = state["me"]
	var before := masked.substr(0, mn["s"])
	var after := masked.substr(mn["e"])
	if mn["kind"] == "formation":
		var e: Dictionary = mn["entity"]
		var side := ""
		var fm: RegExMatch = _rx["flank_after"].search(after)
		if fm != null:
			side = fm.get_string(1)
		else:
			fm = _rx["flank_before"].search(before)
			if fm != null:
				side = fm.get_string(1)
		if side != "":
			var f: Vector2 = e["facing"]
			var axis := f
			if side == "right":
				axis = _right_of(f)
			elif side == "left":
				axis = -_right_of(f)
			elif side == "rear":
				axis = -f
			var best: Vector2 = e["pos"]
			for p in e.get("spread", []):
				if (p - e["pos"]).dot(axis) > (best - e["pos"]).dot(axis):
					best = p
			mn["at"] = best
			mn["label"] = "%s's %s, by %s" % [e["label"], side, near_name(best)]
			mn["located"] = true
			mn["kind"] = "flank"
		return
	if mn["at"] == null or not mn.has("gaz"):
		if _rx["via_before"].search(before) != null and mn["at"] != null:
			mn["role"] = "via"
		return
	var g: Dictionary = mn["gaz"]
	var at: Vector2 = mn["at"]
	var em: RegExMatch = _rx["edge_before"].search(before)
	if em == null:
		em = _rx["edge_after"].search(after)
	if em != null:
		var c: Vector2 = COMPASS[em.get_string(1)]
		mn["at"] = at + Vector2(c.x * float(g["rx"]), c.y * float(g["ry"]))
		mn["label"] = "the %s edge of %s" % [em.get_string(1), mn["label"]]
		return
	var cm: RegExMatch = _rx["compass_before"].search(before)
	if cm != null:
		var c: Vector2 = COMPASS[cm.get_string(1)]
		mn["at"] = at + Vector2(c.x * (float(g["rx"]) + 3.0), c.y * (float(g["ry"]) + 3.0))
		mn["label"] = "%s of %s" % [cm.get_string(1), mn["label"]]
		return
	var rm: RegExMatch = _rx["rel_before"].search(before)
	if rm != null:
		var word := rm.get_string(1)
		if plain:
			return                                   # in a limit the place itself is the line
		if me != null:
			var from: Vector2 = me["pos"]
			var d := (at - from).normalized() if at.distance_to(from) > 0.5 else Vector2.ZERO
			var r: float = maxf(float(g["rx"]), float(g["ry"])) + 3.0
			var far := word == "beyond" or word == "past"
			mn["at"] = at + d * r * (1.0 if far else -1.0)
		mn["label"] = "%s %s" % [word, mn["label"]]
		return
	if _rx["via_before"].search(before) != null and g["kind"] != "stream":
		mn["role"] = "via"


## Match a name to a formation or commander. Friends win over enemies, formations over single
## brigades, senior over junior. Returns {} if nobody, {"ambiguous": text} if it cannot choose.
func _resolve_entity(alias: String, ctx: Dictionary, friendly_only: bool) -> Dictionary:
	var a := alias.strip_edges()
	if a.begins_with("the "):
		a = a.substr(4)
	var hits: Array = []
	for e in ctx.get("entities", []):
		if friendly_only and not e["friendly"]:
			continue
		if e["aliases"].has(a):
			hits.append(e)
	if hits.is_empty():
		return {}
	hits.sort_custom(func(x, y): return _rank(x) < _rank(y))
	if hits.size() > 1 and _rank(hits[0]) == _rank(hits[1]):
		return {"ambiguous": "%s or %s" % [hits[0]["label"], hits[1]["label"]]}
	return hits[0]


func _rank(e: Dictionary) -> int:
	return (0 if e["friendly"] else 100) + (10 if e["is_unit"] else 0) + int(e["depth"])


## Spelling slips: a capitalised word one letter away from a place name is read as that place.
func _fuzzy(sentence: String, n: String, ctx: Dictionary, out: Dictionary) -> String:
	var result := n
	for m: RegExMatch in _rx["word"].search_all(sentence):
		var raw := m.get_string(0)
		if raw.length() < 5 or raw[0] == raw[0].to_lower():
			continue
		var w := norm(raw)
		if w.contains(" ") or _known_words.has(w) or COMMON.has(w) or _verb_task.has(w) or ctx.get("alias_words", {}).has(w):
			continue
		var best := ""
		var ties := 0
		var allowed := 1 if w.length() < 8 else 2
		for g in gazetteer:
			var gn: String = g["norm"]
			if gn.contains(" ") or absi(gn.length() - w.length()) > allowed:
				continue
			if _edit_distance(w, gn) <= allowed:
				if best != gn:
					ties += 1
				best = gn
		if ties == 1:
			result = (" " + result + " ").replace(" " + w + " ", " " + best + " ").strip_edges()
			out["notes"].append("\"%s\" read as %s" % [raw, _find_place(best)["name"]])
	return result


func _edit_distance(a: String, b: String) -> int:
	var prev: Array = range(b.length() + 1)
	for i in a.length():
		var cur: Array = [i + 1]
		for j in b.length():
			var cost := 0 if a[i] == b[j] else 1
			cur.append(mini(mini(int(prev[j + 1]) + 1, int(cur[j]) + 1), int(prev[j]) + cost))
		prev = cur
	return int(prev[b.length()])


## Capitalised words in mid-sentence that are neither a place, a name nor ordinary vocabulary.
func _flag_unknown(sentence: String, n: String, ctx: Dictionary, out: Dictionary) -> void:
	var first := true
	var alias_words: Dictionary = ctx.get("alias_words", {})
	for m: RegExMatch in _rx["word"].search_all(sentence):
		var raw := m.get_string(0)
		var was_first := first
		first = false
		if raw.length() < 3 or raw[0] == raw[0].to_lower():
			continue
		var w := norm(raw)
		if w == "" or was_first:
			continue
		var ok := true
		for part in w.split(" ", false):
			if not (_known_words.has(part) or alias_words.has(part) or COMMON.has(part) or _verb_task.has(part) \
					or part.is_valid_int() or part.length() < 3):
				ok = false
		# A word the spelling check has already replaced is fine.
		if not ok and not (" " + n + " ").contains(" " + w + " "):
			ok = true
		if not ok and not out["unknown"].has(raw):
			out["unknown"].append(raw)


# ------------------------------------------------------------ conclusions ----

func _merge_steps(out: Dictionary) -> void:
	var steps: Array = out["steps"]
	# "Halt, hold the bridge": a bare halt first means stop what you are doing.
	if steps.size() > 1 and steps[0]["task"] == "hold" and steps[0]["objective"] == null:
		out["halt_first"] = true
		steps.remove_at(0)
	# "Advance against X and attack": one task, not two.
	var i := 1
	while i < steps.size():
		var a: Dictionary = steps[i - 1]
		var b: Dictionary = steps[i]
		if b["objective"] == null and a["objective"] != null and a["task"] == "advance" and (b["task"] == "attack" or b["task"] == "pin"):
			a["task"] = b["task"]
			a["verb"] = b["verb"]
			if b["timing"] != "":
				a["timing"] = b["timing"]
			if b["force"] != "":
				a["force"] = b["force"]
				a["partial"] = a["partial"] or b["partial"]
			steps.remove_at(i)
		else:
			i += 1


func _infer_level(out: Dictionary, free: bool, strict: bool) -> void:
	var steps: Array = out["steps"]
	var reasons := PackedStringArray()
	var restrictions := 0
	if not out["limits"].is_empty():
		restrictions += out["limits"].size()
		reasons.append("%d limit%s" % [out["limits"].size(), "" if out["limits"].size() == 1 else "s"])
	if not out["reserve"].is_empty():
		restrictions += 1
		reasons.append("a reserve laid down")
	var routes := 0
	var parts := 0
	for s in steps:
		if not s["via"].is_empty():
			routes += 1
		if s["partial"]:
			parts += 1
	if routes > 0:
		restrictions += routes
		reasons.append("the route laid down")
	if parts > 0:
		restrictions += parts
		reasons.append("the force for a task laid down")
	if steps.size() > 1:
		reasons.insert(0, "%d steps in sequence" % steps.size())
	var detail: int = maxi(0, steps.size() - 1) + restrictions
	var level := 3
	var why := ""
	if free:
		level = 5
		why = "you left it to his judgement"
	elif strict:
		level = 1
		why = "you asked for it to be done exactly"
	elif steps.is_empty():
		level = 5 if out["intent"] != "" else 2
		why = "an intent and no task" if out["intent"] != "" else "limits only"
	elif detail >= 3:
		level = 1
		why = ", ".join(reasons)
	elif detail >= 1:
		level = 2
		why = ", ".join(reasons)
	else:
		var obj = steps[0]["objective"]
		if obj == null or not obj["located"]:
			level = 4
			why = "a task with no objective on the ground"
		elif out["intent"] != "":
			level = 3
			why = "one task, one objective and your intent"
		else:
			level = 2
			why = "one task and one objective, no intent given"
	out["level"] = level
	out["level_why"] = why


## What the troops can act on today: one task and one point on the map.
func _pick_main(out: Dictionary, intents: PackedStringArray, state: Dictionary) -> void:
	var steps: Array = out["steps"]
	var task := "hold"
	var target = null
	var label := ""
	for s in steps:
		var obj = s["objective"]
		if obj != null and obj["at"] != null:
			target = obj["at"]
			label = obj["label"]
			task = s["task"]
		elif target == null:
			task = s["task"]
	out["main_target"] = target
	if ["attack"].has(task):
		out["main_task"] = "attack"
	elif task == "hold" and target == null:
		out["main_task"] = "hold"
	else:
		out["main_task"] = "advance"
	if steps.is_empty():
		out["main_task"] = "hold"
		out["summary"] = "report" if out["report"] else "no task"
	else:
		out["summary"] = _step_text(steps[steps.size() - 1])
		if steps.size() > 1:
			out["summary"] = "%d steps, ending: %s" % [steps.size(), out["summary"]]


func _loc(label: String, prep: String) -> String:
	for start in ["north of", "south of", "east of", "west of", "behind", "beyond", "past", "in front of",
			"short of", "before", "to your", "to the north", "to the south", "to the east", "to the west"]:
		if label.begins_with(start):
			return label
	return "%s %s" % [prep, label] if prep != "" else label


func _step_text(s: Dictionary) -> String:
	var obj = s["objective"]
	var name: String = obj["label"] if obj != null else ""
	var t := ""
	match s["task"]:
		"attack":
			t = "attack " + name if name != "" else "attack"
		"advance":
			t = "advance " + _loc(name, "to") if name != "" else "advance"
		"hold":
			t = "hold " + name if name != "" else "hold your present position"
		"support":
			t = "support " + name if name != "" else "give support"
		"screen":
			t = "screen " + name if name != "" else "screen"
		"withdraw":
			t = "withdraw " + _loc(name, "to") if name != "" else "withdraw"
		"pin":
			t = "pin " + name if name != "" else "pin the enemy"
		"form":
			t = "form up " + _loc(name, "at") if name != "" else "form up"
		"extend":
			t = "extend"
			if s["direction"] != "":
				t += " " + s["direction"]
			if name != "" and name != s["direction"]:
				t += " as far as " + name
	if s["force"] != "":
		t += " " + s["force"]
	if not s["via"].is_empty():
		var names := PackedStringArray()
		for v in s["via"]:
			names.append(v["label"])
		t += " by way of " + " and ".join(names)
	if s["timing"] != "":
		t += ", " + s["timing"]
	return t.strip_edges()


func _readback(out: Dictionary) -> String:
	var lines := PackedStringArray()
	var me = out["recipient"]
	if me != null:
		var who: String = me["label"]
		if str(me.get("commander", "")) != "":
			who += " (%s)" % me["commander"]
		lines.append(who + ".")
	var steps: Array = out["steps"]
	if out["halt_first"]:
		lines.append("Stop what you are doing.")
	if steps.size() == 1:
		var s: Dictionary = steps[0]
		var obj = s["objective"]
		var task_word: String = s["task"]
		var extra := PackedStringArray()
		if s["force"] != "":
			extra.append(s["force"])
		if not s["via"].is_empty():
			extra.append("by way of " + s["via"][0]["label"])
		if s["timing"] != "":
			extra.append(s["timing"])
		var line := "Task: %s%s." % [task_word, (" " + ", ".join(extra)) if not extra.is_empty() else ""]
		if s["task"] == "extend" and s["direction"] != "":
			line = "Task: extend %s." % s["direction"]
		line += " Objective: %s." % (obj["label"] if obj != null else "none stated")
		lines.append(line)
	elif steps.size() > 1:
		var parts := PackedStringArray()
		for i in steps.size():
			parts.append("%d %s" % [i + 1, _step_text(steps[i])])
		lines.append("Steps: %s." % "; ".join(parts))
	if out["report"]:
		lines.append("Report your situation to me.")
	if not out["reserve"].is_empty():
		var r: Dictionary = out["reserve"]
		var place = r["place"]
		lines.append("Reserve: %s%s." % [
			r["force"] if r["force"] != "" else "part of the force",
			(" " + _loc(place["label"], "at")) if place != null else ""])
	for l in out["limits"]:
		var place = l["place"]
		var text := ""
		match l["kind"]:
			"not_beyond":
				text = "do not go beyond %s" % (place["label"] if place != null else "(no place named)")
			"no_attack":
				text = "do not attack%s" % ((" " + place["label"]) if place != null else "")
			_:
				text = l["text"]
		if l["condition"] != "":
			text += " (%s)" % l["condition"]
		lines.append("Limit: %s." % text)
	if steps.size() > 0 or not out["limits"].is_empty() or out["intent"] != "":
		lines.append("Freedom: %d, %s (%s)." % [out["level"], LEVEL_WORDS[out["level"]], out["level_why"]])
	if out["intent"] != "":
		lines.append("Intent: \"%s\"" % out["intent"])
	elif steps.size() > 0:
		lines.append("No intent given.")
	var notes := PackedStringArray()
	for s in steps:
		_collect_notes(s["objective"], notes)
		for v in s["via"]:
			_collect_notes(v, notes)
	for l in out["limits"]:
		_collect_notes(l["place"], notes)
	if not out["reserve"].is_empty():
		_collect_notes(out["reserve"]["place"], notes)
	for nt in out["notes"]:
		if not notes.has(nt):
			notes.append(nt)
	if not notes.is_empty():
		lines.append("Read as: %s." % "; ".join(notes))
	for nu in out["not_understood"]:
		lines.append("I can make nothing of: \"%s\"." % nu)
	for p in out["problems"]:
		lines.append("CANNOT SEND: " + p)
	return "\n".join(lines)


func _collect_notes(mn, notes: PackedStringArray) -> void:
	if mn != null and str(mn["note"]) != "" and not notes.has(mn["note"]):
		notes.append(mn["note"])
