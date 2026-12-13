extends RefCounted
## Orders and obedience, after the rules design doc (v0.1).
## An order reaches a commander by courier. He then passes three checks:
##   1. Understanding  - is the order read as intended?
##   2. Response       - comply, use judgement, exceed, query, delay, commit part,
##                       substitute his own plan, or ignore it
##   3. Tempo          - minutes before his troops actually move
## Dice are Reisswitz style: 2d6 against a target, and a weighted draw for the response.
## Every number in this file is a first guess for playtesting.

const ATTRS := ["skill", "initiative", "aggression", "caution", "loyalty", "energy", "staff", "leadership"]
const LEVEL_NAMES := [
	"", "1  Detailed steps (Befehl)", "2  Directed task", "3  Mission (Auftrag)",
	"4  Directive (Direktive)", "5  Free hand"]
const RESPONSES := [
	"comply", "judgement", "exceed", "query", "delay", "partial", "substitute", "ignore"]
const RESPONSE_NAMES := {
	"comply": "Comply", "judgement": "Comply with judgement", "exceed": "Exceed",
	"query": "Query", "delay": "Delay", "partial": "Partial", "substitute": "Substitute",
	"ignore": "Ignore"}
## Minutes to decide, by depth in the chain: 1 army, 2 corps, 3 division, 4 brigade.
const DECISION_MIN := {1: 30.0, 2: 20.0, 3: 10.0, 4: 5.0}
const HOP_MIN := 5.0            # each level the order must be passed down to reach the brigades
const UNDERSTAND_TARGET := 8

var commanders := {}
var nations := {}
var rng := RandomNumberGenerator.new()


func _init(scenario: Dictionary) -> void:
	commanders = scenario["commanders"]
	nations = scenario["nations"]
	rng.randomize()


func dice2() -> int:
	return rng.randi_range(1, 6) + rng.randi_range(1, 6)


static func key_of(prefix: Array) -> String:
	var parts := PackedStringArray()
	for p in prefix:
		parts.append(str(p))
	return "|".join(parts)


static func _trimmed(prefix: Array) -> Array:
	var p := prefix.duplicate()
	while p.size() > 0 and str(p.back()) == "":
		p.pop_back()
	return p


func _filled(entry: Dictionary, key: String, depth: int, side: String) -> Dictionary:
	var c: Dictionary = nations[side]["defaults"].duplicate()
	for k in entry:
		c[k] = entry[k]
	c["key"] = key
	c["depth"] = depth
	c["side"] = side
	return c


## The commander responsible for a formation. Where a level has no commander of its
## own (a Prussian corps without a corps HQ, say) the next one up answers for it.
func commander_for(prefix: Array, side: String) -> Dictionary:
	var p := _trimmed(prefix)
	while p.size() > 0:
		var key := key_of(p)
		if commanders.has(key):
			return _filled(commanders[key], key, p.size(), side)
		p.pop_back()
		p = _trimmed(p)
	return _filled({"name": "The commander", "traits": [], "rated": false}, "", 1, side)


## A brigade (or other single unit) commander: named in the order of battle, not yet rated.
## `leader` is the record combat keeps of him: a wound lowers his Energy, and if he falls
## his successor's ratings replace the national defaults.
func unit_commander(info: Dictionary, leader: Dictionary = {}) -> Dictionary:
	var who := str(info["commander"])
	if who == "":
		who = "The commander of %s" % info["name"]
	var entry := {"name": who, "traits": [], "rated": false}
	for k in leader:
		entry[k] = leader[k]
	return _filled(entry, "", 4, info["side"])


## How many commanders stand between the sender and this formation and were bypassed.
func levels_skipped(prefix: Array, own_key: String, sender_key: String) -> int:
	var count := 0
	var p := _trimmed(prefix)
	while p.size() > 0:
		var key := key_of(p)
		if commanders.has(key) and key != own_key and key != sender_key:
			count += 1
		p.pop_back()
		p = _trimmed(p)
	return count


## The commanders between the sender and this formation who were bypassed: name and key.
func skipped_names(prefix: Array, own_key: String, sender_key: String) -> Array:
	var out: Array = []
	var p := _trimmed(prefix)
	while p.size() > 0:
		var key := key_of(p)
		if commanders.has(key) and key != own_key and key != sender_key:
			out.append({"key": key, "name": str(commanders[key]["name"])})
		p.pop_back()
		p = _trimmed(p)
	return out


## Does a subordinate take in an order as his superior retells it? The same understanding
## check as for an order from the player.
func relay_check(cmd: Dictionary, clauses: int, intent: bool) -> Dictionary:
	var nation: Dictionary = nations[cmd["side"]]
	var bonus := int((int(cmd["staff"]) + int(nation["staff_mod"])) / 2.0) + int(nation["understanding_mod"])
	if intent:
		bonus += 2
	bonus -= maxi(0, clauses - 2) / 2
	var roll := dice2()
	return {"understood": roll + bonus >= UNDERSTAND_TARGET, "roll": roll, "bonus": bonus}


func comfort_band(cmd: Dictionary) -> Array:
	var raw: Array = nations[cmd["side"]]["comfort"]
	var band := [int(raw[0]), int(raw[1])]
	if cmd["traits"].has("By the book"):
		band[1] = mini(band[1], 2)
		band[0] = mini(band[0], band[1])
	return band


## Run the three checks. Returns the outcome and a plain-language explanation for the umpire log.
func receive(order: Dictionary) -> Dictionary:
	var cmd: Dictionary = order["to"]
	var nation: Dictionary = nations[cmd["side"]]
	var level: int = order["level"]
	var skipped: int = order["skipped"]
	var why := PackedStringArray()

	# Check 1: understanding.
	var bonus := int((int(cmd["staff"]) + int(nation["staff_mod"])) / 2.0) + int(nation["understanding_mod"])
	if order["intent"]:
		bonus += 2
	if level == 1:
		bonus -= 1                                   # long lists of steps are easier to garble
	# Every clause is one more thing to lose: short orders are misread less.
	bonus -= maxi(0, int(order.get("clauses", 1)) - 2) / 2
	var roll := dice2()
	var understood := roll + bonus >= UNDERSTAND_TARGET
	why.append("Understanding 2d6=%d %+d against %d: %s." % [
		roll, bonus, UNDERSTAND_TARGET, "understood" if understood else "MISREAD"])
	var offset := Vector2.ZERO
	if not understood:
		offset = Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(10.0, 25.0)

	# Check 2: response. Weights from his attributes, his nation's doctrine and the freedom given.
	var band := comfort_band(cmd)
	var above: bool = level > int(band[1])
	var below: bool = level < int(band[0])
	var sk := float(cmd["skill"])
	var ini := float(cmd["initiative"])
	var ag := float(cmd["aggression"])
	var ca := float(cmd["caution"])
	var lo := float(cmd["loyalty"])
	var en := float(cmd["energy"])
	var w := {
		"comply": 4.0 + lo * 0.6 + (3.0 if level <= 2 else 0.0) + (1.0 if below else 0.0),
		"judgement": 2.0 + sk * 0.5 if level >= 3 else 0.0,
		"exceed": maxf(0.0, ag + ini - 11.0) * 0.8 if level >= 3 else 0.0,
		"query": maxf(0.0, 7.0 - ini) * 0.6 + (2.0 if above else 0.0),
		"delay": maxf(0.0, ca - en) * 0.6 + maxf(0.0, 5.0 - en) * 0.4,
		"partial": maxf(0.0, ca - 5.0) * 0.5,
		"substitute": maxf(0.0, ini - lo) * 0.9 + (1.0 if level >= 4 else 0.0),
		"ignore": maxf(0.0, 4.0 - lo) * 0.5,
	}
	var doctrine: Dictionary = nation["weights"]
	for k in doctrine:
		if float(w[k]) > 0.0 or k == "query":
			w[k] = float(w[k]) + float(doctrine[k])
	w["query"] = float(w["query"]) + skipped * float(nation.get("skip_query", 0.5))
	if cmd["traits"].has("Lion"):
		w["exceed"] = float(w["exceed"]) + (3.0 if level >= 2 else 0.0)
		w["query"] = 0.0
	if cmd["traits"].has("Substitutes own judgement"):
		w["substitute"] = float(w["substitute"]) + 3.0
	if level == 1:
		w["substitute"] = float(w["substitute"]) * 0.5
	if order["confirmed"]:                           # he asked, and the order was repeated
		w["comply"] = float(w["comply"]) + 6.0
		w["query"] = 0.0
	var total := 0.0
	for k in RESPONSES:
		w[k] = maxf(0.0, float(w[k]))
		total += float(w[k])
	var pick := rng.randf() * total
	var response := "comply"
	for k in RESPONSES:
		pick -= float(w[k])
		if pick <= 0.0:
			response = k
			break
	var chance := int(round(100.0 * float(w[response]) / total))
	var comfort := "within his comfort band"
	if above:
		comfort = "ABOVE his comfort band %d to %d, overloaded" % [band[0], band[1]]
	elif below:
		comfort = "below his comfort band %d to %d, obeys but frustrated" % [band[0], band[1]]
	why.append("Response: %s (%d%% chance). Freedom level %d is %s." % [
		RESPONSE_NAMES[response], chance, level, comfort])
	why.append("Skill %d Initiative %d Aggression %d Caution %d Loyalty %d Energy %d Staff %d Leadership %d%s." % [
		int(sk), int(ini), int(ag), int(ca), int(lo), int(en), int(cmd["staff"]), int(cmd.get("leadership", 5)),
		"" if cmd["rated"] else " (national defaults, not yet rated)"])
	if skipped > 0:
		why.append("%d commander(s) above him were bypassed." % skipped)

	# Check 3: tempo.
	var depth: int = cmd["depth"]
	var mult := float(nation["delay_mult"]) * (1.6 - en * 0.1)
	if above:
		mult *= 1.5
	if response == "delay":
		mult *= 3.0
	var hops := maxi(0, int(nation.get("levels_to_brigade", {}).get(str(depth), 4 - depth)))
	var minutes: float = DECISION_MIN[depth] * mult + hops * HOP_MIN * float(nation["delay_mult"])
	why.append("Tempo: %d min to decide and pass the order down %d level(s)." % [int(round(minutes)), hops])

	return {
		"understood": understood, "response": response, "delay_min": minutes,
		"misread_offset": offset, "explain": " ".join(why)}


## What the commander sends back to the sender. Empty when he sends nothing.
func report_text(order: Dictionary, result: Dictionary) -> String:
	var who: String = order["to"]["name"]
	match result["response"]:
		"query":
			return "%s asks for the order to be confirmed before he acts." % who
		"substitute":
			return "%s reports that he judges it better to hold where he is." % who
		"partial":
			return "%s acknowledges, and will act with part of his force." % who
		"ignore":
			return ""
	return "%s acknowledges the order." % who
