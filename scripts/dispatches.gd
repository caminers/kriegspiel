extends RefCounted
## What each dispatch is about, and how to get there: the report book's way back to the map.
## main.gd notes the subject of a message as it is written (about_...); a click on the dispatch
## (battle_ui.gd) calls go_to, which selects those troops and brings them into view.
##
## A subject is {"prefix", "side"} for a formation or {"uid", "up"} for one unit ("up" is the
## brigade a battalion came from, in case it has been re-formed since), with "at", the place it
## was written from. Units are noted by number, not by reference: a battalion can be gone by the
## time its report is read.
##
## A subject also carries what kind of message it is ("kind") and, for a commander's report, the
## facts he wrote ("facts", from main.gd _situation). From these trays() ranks what has come in:
## what needs the player now, what is worth knowing, and routine. News of single brigades is
## folded into one line for the formation of his they belong to, and state() keeps the last word
## of each of those formations. Both know only what the riders have brought in.

const FLIGHT := 0.45            # seconds the view takes to get there, so the eye can follow
const NEAREST := 14.0           # the closest view a click gives, in units of 100 m
const WIDEST := 60.0            # a single body is not looked at from further off than this

const ROUTINE := 0
const KNOW := 1
const NOW := 2
const ONE_LINE := ["state", "met", "done", "pressed", "broken", "cannot", "attacks", "supports", "alarm", "back"]
const KNOW_SECONDS := 2700.0    # after three quarters of an hour a thing worth knowing is old news
const STALE_SECONDS := 5400.0   # an hour and a half without a word: the slowest writers send one in 95 minutes
## What single units report. In a line of its own for a unit that answers to the player himself;
## otherwise folded: one unit, several units. The last two are how it ranks: his own unit, another's.
const BAD_NEWS := ["pressed", "broken", "cannot"]
const UNIT_NEWS := {
	"pressed": ["%s is hard pressed", "%d %s are hard pressed", NOW, KNOW],
	"broken": ["%s is broken", "%d %s are broken", NOW, KNOW],
	"cannot": ["%s cannot carry out its order", "%d %s cannot carry out their orders", NOW, KNOW],
	"attacks": ["%s attacks on its own initiative", "%d %s attack on their own initiative", KNOW, ROUTINE],
	"supports": ["%s goes to a neighbour's support", "%d %s go to a neighbour's support", KNOW, ROUTINE],
	"alarm": ["The enemy is advancing on %s", "The enemy is advancing on %d %s", KNOW, ROUTINE],
	"back": ["%s has drawn back", "%d %s have drawn back", KNOW, ROUTINE],
}

var game = null
var flight := {}                # the move under way: {"from", "to", "zoom_from", "zoom_to", "t"}


func _init(p_game) -> void:
	game = p_game


# -------------------------------------------------------------- subjects ----

func about_unit(u) -> Dictionary:
	if u == null or not is_instance_valid(u):
		return {}
	if u.kind == "hq" and str(u.info.get("hq_of", "")) != "":
		return about_formation(Array(str(u.info["hq_of"]).split("|")), str(u.info["side"]), u.center)
	return {"uid": u.uid, "up": u.parent_counter.uid if u.parent_counter != null else -1, "at": u.center,
		"chain": u.path + [u.info["name"]], "name": game.short_name(str(u.info["name"])), "side": str(u.info["side"])}


func about_formation(prefix: Array, side: String, at: Vector2) -> Dictionary:
	var chain := prefix.duplicate()
	while chain.size() > 1 and str(chain.back()) == "":
		chain.pop_back()
	return {"prefix": prefix.duplicate(), "side": side, "at": at, "chain": chain, "name": game.short_name(str(chain.back()))}


## The formation or brigade an order was addressed to: his reports are about his command.
func about_order(o: Dictionary) -> Dictionary:
	if o.has("unit"):
		return about_unit(o["unit"])
	var dest = o.get("dest", null)
	if dest == null or not is_instance_valid(dest):
		return {}
	return about_formation(o["prefix"], str(dest.info["side"]), dest.center)


## An order the player has sent. It answers whatever its recipient had asked, and the call for
## help of anybody it sends him to support.
func about_sent(o: Dictionary) -> Dictionary:
	var about := about_order(o)
	var answers: Array = [about["chain"]] if about.has("chain") else []
	for st in o["parsed"]["steps"]:
		var e = st.get("entity", null)
		if e == null and st.get("objective", null) != null:
			e = st["objective"].get("entity", null)
		if e == null:
			continue
		answers.append(e["unit"].path + [e["unit"].info["name"]] if e["is_unit"] else about_formation(e["prefix"], "", Vector2.ZERO)["chain"])
	return about.merged({"kind": "sent", "answers": answers})


## What an event of the fighting is about (combat.gd and reactions.gd), and its kind.
func about_event(e: Dictionary) -> Dictionary:
	var unit = e["unit"]
	var kind := ""
	if e.has("leader_lost"):
		kind = "fallen"
	elif e.has("limbered") or e.has("drew_off"):
		kind = "back"
	elif e.has("order_dead"):
		unit = e["order_dead"]                      # a broken brigade, not the battalion that began it
		kind = "broken" if unit != e["unit"] else "cannot"
	elif e.has("alarm"):
		kind = "alarm"
	elif e.has("reaction"):
		kind = {"ask": "pressed", "counter": "attacks", "support": "supports", "draw_back": "back"}.get(str(e["reaction"]), "")
		if kind == "pressed":
			unit = e.get("friend", unit)            # his neighbour is in trouble, not he
	return about_unit(unit).merged({"kind": kind})


## Several units at once: the smallest formation that holds them all.
func about_units(units: Array) -> Dictionary:
	var them := units.filter(func(u): return is_instance_valid(u))
	if them.size() == 1:
		return about_unit(them[0])
	if them.is_empty():
		return {}
	var shared: Array = them[0].path.duplicate()
	var mid := Vector2.ZERO
	for u in them:
		mid += u.center
		while not shared.is_empty() and (u.path.size() < shared.size() or u.path.slice(0, shared.size()) != shared):
			shared.pop_back()
	while shared.size() > 1 and str(shared.back()) == "":
		shared.pop_back()
	if shared.is_empty():
		return {}
	return about_formation(shared, str(them[0].info["side"]), mid / float(them.size()))


# --------------------------------------------------------------- the way ----

## The units on the map a subject stands for now: none if they have left the field.
func units_of(about: Dictionary) -> Array:
	var out: Array = []
	if about.has("prefix"):
		for c in game.counters:
			if c.active and c.visible and c.kind != "hq" and str(c.info["side"]) == str(about["side"]) \
					and game._under(c, about["prefix"]):
				out.append(c)
		return out
	for wanted in [int(about.get("uid", -1)), int(about.get("up", -1))]:
		for c in game.counters:
			if wanted < 0 or c.uid != wanted:
				continue
			if c.active and c.visible:
				return [c]
			for b in c.sub_counters:                # a brigade that has since deployed its battalions
				if b.active and b.visible:
					out.append(b)
			if not out.is_empty():
				return out
	return out


## The subject in a few words, for the hint under the mouse.
func name_of(about: Dictionary) -> String:
	if about.has("prefix"):
		return game.short_name(str(about["prefix"].back()))
	var units := units_of(about)
	if units.is_empty():
		return "the place it was written from"
	return str(units[0].info["name"] if units.size() == 1 else units[0].parent_counter.info["name"])


## Select what the dispatch is about and bring it into view. While an order is being written
## the selection is left alone, for the order is addressed to it; only the view moves.
func go_to(about: Dictionary) -> void:
	if about.is_empty():
		return
	var units := units_of(about)
	if units.is_empty():
		_fly(about["at"], 0.0)
		return
	if not game.order_panel.visible:
		if about.has("prefix"):
			game.select_formation(about["prefix"], str(about["side"]))
		else:
			game._select(units[0])
			game.set_scope(1 if units.size() > 1 else 0)
	var box := Rect2(units[0].center, Vector2.ZERO)
	for c in units:
		box = box.expand(c.center)
	_fly(box.get_center(), maxf(box.size.x, box.size.y))


## Move the view there, coming closer or going further off only as far as it takes to show a
## body of troops this wide (in units of 100 m).
func _fly(to: Vector2, wide: float) -> void:
	var least := clampf(wide * 1.5, NEAREST, game.ZOOM_MAX)
	var most := maxf(least * 1.6, WIDEST)
	flight = {"from": Vector2(game.rig.position.x, game.rig.position.z), "to": to,
		"zoom_from": game.cam.size, "zoom_to": clampf(game.cam.size, minf(least, most), most), "t": 0.0}


## Called every frame. A hand on the map (keys, drag or wheel) ends the move where it is.
func tick(delta: float) -> void:
	if flight.is_empty():
		return
	flight["t"] = minf(1.0, float(flight["t"]) + delta / FLIGHT)
	var k := smoothstep(0.0, 1.0, float(flight["t"]))
	var to_size: float = lerpf(flight["zoom_from"], flight["zoom_to"], k)
	if absf(to_size - game.cam.size) > 0.001:
		game._zoom(to_size / game.cam.size)
	game.look_at_point(flight["from"].lerp(flight["to"], k))
	if float(flight["t"]) >= 1.0:
		flight = {}


func stop() -> void:
	flight = {}


# ------------------------------------------------------------- the trays ----

## True when `a` is the formation `b` or stands above it.
static func _holds(a: Array, b: Array) -> bool:
	return a.size() <= b.size() and b.slice(0, a.size()) == a


## The formation (or unit) directly under the player that a subject belongs to: its key in
## `groups`, or "" for none.
func _direct(about: Dictionary, groups: Dictionary) -> String:
	if not about.has("chain"):
		return ""
	for key in groups:
		var g: Dictionary = groups[key]
		if g["unit"] != null:
			if int(about.get("uid", -1)) == g["unit"].uid or int(about.get("up", -1)) == g["unit"].uid:
				return key
		elif str(g["side"]) == str(about["side"]) and _holds(g["prefix"], about["chain"]):
			return key
	return ""


## What has come in, ranked: {"now", "know", "routine"}. The first two hold lines
## {"head", "detail", "time", "at", "ids", "goes"}, newest first; "goes" is the message a click
## goes to and "ids" all it stands for. "routine" holds the numbers of all the rest, newest first.
func trays() -> Dictionary:
	var now: float = game.game_seconds
	var groups: Dictionary = game.direct_groups()
	var come: Array = []
	for i in game.messages.size():
		if float(game.messages[i]["visible_at"]) <= now:
			come.append(i)
	come.sort_custom(func(a, b):
		var ta := float(game.messages[a]["visible_at"])
		var tb := float(game.messages[b]["visible_at"])
		return a < b if ta == tb else ta < tb)
	var sent: Array = []                            # [when, whom it answers]
	var lines := {}                                 # what a line is about -> the line
	for i in come:
		var m: Dictionary = game.messages[i]
		var about: Dictionary = m["about"]
		var kind := str(about.get("kind", ""))
		var at := float(m["visible_at"])
		if kind == "sent":
			for chain in about["answers"]:
				sent.append([at, chain])
			continue
		if UNIT_NEWS.has(kind):
			var direct := _direct(about, groups)
			if direct == "":
				continue
			var own: bool = groups[direct]["unit"] != null
			var rank: int = UNIT_NEWS[kind][2 if own else 3]
			if rank == ROUTINE or now - at > KNOW_SECONDS or m.has("seen"):
				continue
			var key := "%s|%s" % [kind, direct]
			if not lines.has(key):
				lines[key] = {"rank": rank, "kind": kind, "units": {}, "ids": [], "own": own,
					"of": game.short_name(str(groups[direct]["prefix"].back())) if not own else ""}
			var unit := "u%d" % int(about.get("uid", -1))
			for bad in BAD_NEWS:                    # the same trouble told twice is told once, as it was told last
				if kind in BAD_NEWS and lines.has("%s|%s" % [bad, direct]):
					lines["%s|%s" % [bad, direct]]["units"].erase(unit)
			lines[key]["units"][unit] = [str(about["name"]), about["chain"], at, i]
			continue
		var one := _line(i, kind, about, now)
		if one.is_empty():
			continue
		# A commander's newer account takes the place of his older one, by the hour he wrote it:
		# riders overtake each other.
		var slot := str(one["slot"])
		if not lines.has(slot) or float(lines[slot]["written"]) <= float(one["written"]):
			lines[slot] = one
	var left: Array = []
	var own_units := {}                             # a unit of the player's own -> the one line it gets
	var orders: Array = []                          # orders from above that have waited a while
	for key in lines:
		var line: Dictionary = lines[key]
		if line.has("units"):
			line = _folded(line, sent)
		elif _answered(sent, line["chain"], float(line["at"]), line["kind"] == "order") or game.messages[line["goes"]].has("seen"):
			continue
		if line.is_empty() or int(line["rank"]) == ROUTINE:
			continue
		if line["kind"] == "order" and now - float(line["at"]) > KNOW_SECONDS:
			orders.append(line)
			continue
		var whose: Dictionary = game.messages[line["goes"]]["about"]
		if whose.has("uid") and line["kind"] in ONE_LINE and groups.has("u%d" % int(whose["uid"])):
			var uid := int(whose["uid"])
			var was: Dictionary = own_units.get(uid, {})
			if was.is_empty() or int(line["rank"]) > int(was["rank"]) \
					or (int(line["rank"]) == int(was["rank"]) and float(line["at"]) > float(was["at"])):
				own_units[uid] = line
			continue
		left.append(line)
	left.append_array(own_units.values())
	if orders.size() == 1:
		orders[0]["rank"] = KNOW
		orders[0]["keep"] = true
		left.append(orders[0])
	elif not orders.is_empty():
		left.append(_old_orders(orders))
	var out := {"now": [], "know": [], "routine": []}
	var held := {}
	for line in left:
		for id in line["ids"]:
			held[id] = true
		out["now" if int(line["rank"]) == NOW else "know"].append(line)
	for tray in ["now", "know"]:
		out[tray].sort_custom(func(a, b): return a["goes"] > b["goes"] if a["at"] == b["at"] else a["at"] > b["at"])
	for k in range(come.size() - 1, -1, -1):
		if not held.has(come[k]):
			out["routine"].append(come[k])
	return out


## The player has written to the man, or to someone above him, since this came in. An order from
## above (`part`) is also acted on by writing to a part of the troops it names.
func _answered(sent: Array, chain: Array, at: float, part: bool = false) -> bool:
	for s in sent:
		if float(s[0]) >= at and not chain.is_empty() and (_holds(s[1], chain) or (part and _holds(chain, s[1]))):
			return true
	return false


## Orders from above that the player has neither acted on nor put away, in one line.
func _old_orders(orders: Array) -> Dictionary:
	orders.sort_custom(func(a, b): return a["at"] < b["at"])
	var ids: Array = []
	var said := PackedStringArray()
	for o in orders:
		ids.append_array(o["ids"])
		said.append("%s  %s" % [o["time"], o["detail"]])
	var last: Dictionary = orders.back()
	return {"rank": KNOW, "kind": "order", "head": "%d earlier orders from above not acted on" % orders.size(), "detail": "\n".join(said),
		"at": last["at"], "time": last["time"], "ids": ids, "goes": last["goes"], "keep": true}


## The line a single message makes, or {} if it is routine whatever comes after it.
func _line(i: int, kind: String, about: Dictionary, now: float) -> Dictionary:
	var m: Dictionary = game.messages[i]
	var at := float(m["visible_at"])
	var who := str(about.get("who", ""))
	var chain: Array = about.get("chain", [])
	var line := {"rank": KNOW, "kind": kind, "head": "", "detail": str(about.get("body", "")), "at": at, "written": float(m["at"]),
		"time": game._clock(at), "ids": [i], "goes": i, "chain": chain, "slot": "%s|%s" % [kind, "|".join(PackedStringArray(chain))]}
	match kind:
		"question":
			var q: Dictionary = game.queries.get(about["query"], {})
			if q.is_empty() or str(q["question"]) != str(m["text"]):
				return {}                               # answered, or he has made up his own mind
			line["rank"] = NOW
			line["head"] = "%s asks a question" % who
			line["detail"] = _sentence(str(m["text"]).trim_prefix(who + " asks: "))
		"order":
			line["rank"] = NOW
			line["head"] = "Order from %s" % who
		"fallen":
			var cut := str(m["text"]).find(". ")
			line["head"] = str(m["text"]).substr(0, cut)
			line["detail"] = str(m["text"]).substr(cut + 2)
			line["slot"] = "m%d" % i
		"own_way", "late":
			line["head"] = "%s goes his own way" % who if kind == "own_way" else "The order to %s could not be called back" % who
			if line["detail"] == "":
				line["detail"] = str(m["text"])
			line["slot"] = "m%d" % i
		"word":
			line["head"] = str(m["text"])
			line["slot"] = "m%d" % i
		"state", "met", "done":
			line["slot"] = "state|" + "|".join(PackedStringArray(chain))
			var f: Dictionary = about["facts"]
			var name := str(about["name"])
			line["rank"] = ROUTINE
			line["detail"] = _account("" if who.contains(name) else who, f)
			if not f.is_empty():
				if f["need"]:
					line["rank"] = NOW
					line["head"] = "%s asks for support" % name
				elif kind == "done":
					line["rank"] = KNOW
					line["head"] = "%s has carried out your order" % name
				elif f["engaged"]:
					line["rank"] = KNOW
					line["head"] = "%s %s near %s" % [name, "has met the enemy" if kind == "met" else
						("is engaged" if str(f["foe"]) != "" else "is under fire"), f["where"]]
		_:
			return {}
	if int(line["rank"]) == KNOW and now - at > KNOW_SECONDS:
		line["rank"] = ROUTINE                          # kept, so that it still stands for an older account
	return line


static func _sentence(s: String) -> String:
	return s.substr(0, 1).to_upper() + s.substr(1)


## A commander's report in a line: who, where, and what matters in it.
func _account(who: String, f: Dictionary) -> String:
	if f.is_empty():
		return ""
	var out := "%s, near %s." % [who, f["where"]] if who != "" else "Near %s." % f["where"]
	if str(f["foe"]) != "":
		out += " About %s enemy by %s." % [f["foe"], f["foe_near"]]
	if int(f["gone"]) > 0:
		out += " %d of %d %s out of the fight." % [f["gone"], f["of"], f["bodies"]] if int(f["of"]) > 1 else " Out of the fight."
	elif int(f["shaken"]) > 0:
		out += " %d of %d %s shaken." % [f["shaken"], f["of"], f["bodies"]] if int(f["of"]) > 1 else " Shaken."
	if f["dry"]:
		out += " Ammunition short."
	return out


## One line for the same news of several units of one formation.
func _folded(line: Dictionary, sent: Array) -> Dictionary:
	var names := PackedStringArray()
	var ids: Array = []
	var last := -1.0
	var goes := -1
	for key in line["units"]:
		var u: Array = line["units"][key]
		if _answered(sent, u[1], float(u[2])):
			continue
		names.append(u[0])
		ids.append(u[3])
		if float(u[2]) >= last:
			last = float(u[2])
			goes = u[3]
	if ids.is_empty():
		return {}
	var words: Array = UNIT_NEWS[line["kind"]]
	var head := str(words[0]) % names[0]
	if names.size() > 1:
		var all_brigades := true
		for n in names:
			all_brigades = all_brigades and n.contains("Brigade")
		head = str(words[1]) % [names.size(), "brigades" if all_brigades else "units"]
	if str(line["of"]) != "":
		head = "%s: %s" % [line["of"], head.replace("The enemy", "the enemy")]
	var detail := ", ".join(names) + "."
	if names.size() == 1:                           # his own words, but not the umpire's dice
		detail = "" if line["kind"] == "broken" else str(game.messages[goes]["text"])
	return {"rank": line["rank"], "kind": line["kind"], "head": head, "detail": detail,
		"at": last, "time": game._clock(last), "ids": ids, "goes": goes}


## The player has read it and wants it out of the way.
func dismiss(line: Dictionary) -> void:
	for id in line["ids"]:
		game.messages[id]["seen"] = true


# ----------------------------------------------------- the state of the army ----

## One row for each formation directly under the player, worst first, from the last report its
## commander sent that has come in: {"name", "who", "state", "tone", "where", "loss", "foe",
## "asks", "news", "heard", "stale", "about", "weight"}. `loss` is -1 where he has not said.
func state() -> Array:
	var now: float = game.game_seconds
	var groups: Dictionary = game.direct_groups()
	var last := {}                                  # key -> the message with his last account
	var news := {}                                  # key -> [arrived, words]: the last bad news of one of his units
	for i in game.messages.size():
		var m: Dictionary = game.messages[i]
		if float(m["visible_at"]) > now:
			continue
		var about: Dictionary = m["about"]
		var kind := str(about.get("kind", ""))
		var key := _direct(about, groups)
		if key == "":
			continue
		if not about.get("facts", {}).is_empty():
			var g: Dictionary = groups[key]
			if g["unit"] == null and about["chain"] != about_formation(g["prefix"], "", Vector2.ZERO)["chain"]:
				continue                                # an account of a part of it only
			if not last.has(key) or float(last[key]["at"]) <= float(m["at"]):
				last[key] = m
		elif kind in ["pressed", "broken", "cannot"] and now - float(m["visible_at"]) <= KNOW_SECONDS:
			if not news.has(key) or float(news[key][0]) <= float(m["visible_at"]):
				news[key] = [float(m["visible_at"]), str(UNIT_NEWS[kind][0]) % about["name"]]
	var rows: Array = []
	for key in groups:
		var g: Dictionary = groups[key]
		var mid: Vector2 = game._mid_of(g["units"])
		var about: Dictionary = about_unit(g["unit"]) if g["unit"] != null else about_formation(g["prefix"], str(g["side"]), mid)
		var row := {"name": about["name"], "who": str(g["cmd"].get("name", "")), "state": "No word yet", "tone": "", "where": "", "loss": -1.0,
			"foe": "", "asks": "", "news": "", "heard": "", "stale": false, "about": about, "weight": 1.0}
		if g["cmd"].is_empty():
			row["state"] = "Sends no reports"
			row["where"] = game.parser.near_name(mid)       # on the map before him: his own troops are drawn where they stand
			row["weight"] = 0.0
		if last.has(key):
			var m: Dictionary = last[key]
			var f: Dictionary = m["about"]["facts"]
			row["where"] = f["where"]
			row["loss"] = f["loss"]
			row["heard"] = game._clock(float(m["visible_at"]))
			var quiet: float = now - float(m["visible_at"])
			row["stale"] = quiet > STALE_SECONDS
			if row["stale"]:
				row["heard"] += ", %.1f h ago" % (quiet / 3600.0)
			if str(f["foe"]) != "":
				row["foe"] = "%s by %s" % [f["foe"], f["foe_near"]]
			elif f["engaged"]:
				row["foe"] = "Guns he cannot place"
			else:
				row["foe"] = "None in sight"
			var asks := PackedStringArray()
			if f["need"]:
				asks.append("support")
			if f["dry"]:
				asks.append("ammunition")
			row["asks"] = _sentence(" and ".join(asks))
			var how: Array = ["In hand", "good", 2.0]
			if int(f["gone"]) >= int(f["of"]):
				how = ["Out of the fight", "bad", 7.0]
			elif f["need"]:
				how = ["Hard pressed", "bad", 6.0]
			elif f["engaged"] and str(f["foe"]) != "":
				how = ["Engaged", "warn", 5.0]
			elif f["engaged"]:
				how = ["Under fire", "warn", 4.0]
			elif str(f["foe"]) != "":
				how = ["Enemy near", "warn", 3.0]
			elif f["marching"]:
				how = ["On the march", "good", 2.5]
			row["stale"] = row["stale"] and how[1] != "good"      # a man with no enemy before him has nothing to write
			row["state"] = how[0]
			row["tone"] = how[1]
			row["weight"] = float(how[2]) + float(f["loss"])
		if news.has(key) and g["unit"] == null:
			row["news"] = news[key][1]
		rows.append(row)
	var order := {}
	for i in rows.size():
		order[rows[i]["name"]] = i
	rows.sort_custom(func(a, b): return order[a["name"]] < order[b["name"]] if a["weight"] == b["weight"] else a["weight"] > b["weight"])
	return rows


## The battle in a sentence or two, from the same reports.
func in_a_word(rows: Array) -> String:
	var need: Array = rows.filter(func(r): return r["tone"] == "bad")
	var hot: Array = rows.filter(func(r): return r["state"] in ["Engaged", "Under fire"])
	var silent: Array = rows.filter(func(r): return r["stale"])
	var out := ""
	if not need.is_empty():
		out = "%s %s hard pressed, near %s." % [_list(need, "name"), "is" if need.size() == 1 else "are", _list(need, "where", false)]
		if not hot.is_empty():
			out += " %s more %s in action." % [_count(hot.size()), "is" if hot.size() == 1 else "are"]
	elif not hot.is_empty():
		out = "%s %s in action, near %s. Nobody asks for support." % [_list(hot, "name"), "is" if hot.size() == 1 else "are", _list(hot, "where", false)]
	else:
		out = "No one has reported himself in action."
	if not silent.is_empty():
		out += " Nothing new from %s for over an hour and a half." % _list(silent, "name")
	return out


static func _count(n: int) -> String:
	return ["No", "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine"][n] if n < 10 else str(n)


## "X, Y and Z": at most four, or three and how many more.
static func _list(rows: Array, field: String, count_rest: bool = true) -> String:
	var names: Array = []
	for r in rows:
		if not names.has(str(r[field])) and str(r[field]) != "":
			names.append(str(r[field]))
	if names.size() > 4:
		names = names.slice(0, 3) + (["%d more" % (names.size() - 3)] if count_rest else [])
	if names.size() < 2:
		return "" if names.is_empty() else names[0]
	return ", ".join(PackedStringArray(names.slice(0, names.size() - 1))) + " and " + names.back()
