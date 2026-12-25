extends Node
## How each fight is going, as the player has last been told: a bar on the map, his side against
## the enemy's, with a word (winning, even, losing) and the hour the news was written.
##
## One bar for each formation of his that is in close action, at the lowest level under him that has a
## commander of its own: a division for Moltke, a corps for Benedek, a brigade for a corps
## commander without divisions. The man on the spot judges it and may be wrong: how he sees it goes
## by his character and his staff. He sends a line when the fight begins, when his view of it
## changes, and otherwise every quarter to half hour; a rider brings it, so the bar is as old as the ride.
## These lines are not dispatches: they move the bar and nothing else. In the true view the bars are
## the umpire's own reckoning, of every fight, now.
##
## Display only: it reads the battle and changes nothing, and has dice of its own.
## Every number here is a first guess, not taken from a source.

const Counter := preload("res://scripts/counter.gd")
const Look := preload("res://scripts/look.gd")
const Combat := preload("res://scripts/combat.gd")

const LOOK_BACK := 10               # pulses (30 minutes) of losses that count
const REACH := 12.0                 # fire from further off than 1,200 m is a cannonade, not a fight
const STAYS := 3                    # pulses without fire or blows before a fight is over
const LOSS_WEIGHT := 5.0            # losing a fifth of its men in that time weighs as much as being routed
const STATE_WEIGHT := [0.0, 0.35, 0.8, 1.0]     # steady, shaken, retreating, routed
const STEEP := 1.4
const WINNING := 0.58               # share of the bar
const LOSING := 0.42
const STICKS := 0.03                # he does not change his word for less than this
const HOPE := 0.015                 # by each point his aggression exceeds his caution he sees it brighter
const BLUR := 0.012                 # and by each point his staff is short of 10 he may be out, either way
const WRITE_AGAIN := 360.0          # seconds between two lines at the least
const FRESH := 900.0                # up to this age the bar is drawn in full
const STALE := 3600.0               # and from this age at its faintest
const OURS_BLUE := Color(0.27, 0.47, 0.84)
const WORDS := ["Losing", "Even", "Winning"]
const TONES := [Color(0.74, 0.10, 0.08), Color(0.70, 0.47, 0.04), Color(0.13, 0.48, 0.17)]
const BAR := Vector2(118.0, 13.0)

var game = null
var shown := true                   # N, or the View menu
var known := {}                     # formation key -> the last news of its fight that has reached the player
var riding: Array = []              # news on its way
var live := {}                      # formation key -> the fight as the umpire knows it
var placed: Array = []              # what was last drawn: {"rect", "at", "news", "more"}
var _men := {}                      # counter -> its strength at each of the last pulses
var _links := {}                    # counter -> {enemy counter: pulse they last fought}
var _wrote := {}                    # formation key -> {"at": time, "band": 0..2, "slip": -1..1}
var _rng := RandomNumberGenerator.new()
var _pad: Control
var _nudge := {}                    # formation key -> where the bar was moved to, off the cards
var _due := 0.0


class Pad extends Control:
	var host

	func _draw() -> void:
		host.paint(self)


func _init(p_game) -> void:
	game = p_game
	_rng.randomize()


func _ready() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 0                                 # over the field, under the panels
	add_child(layer)
	_pad = Pad.new()
	_pad.host = self
	_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pad.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_pad)


func clear() -> void:
	for d in [known, live, _men, _links, _wrote, _nudge]:
		d.clear()
	riding.clear()


# ------------------------------------------------------------------- the fights ----

## Called after every pulse: who has fought whom, how it stands, and who writes about it.
func note_pulse() -> void:
	arrivals()
	var pulse: int = game.combat.pulse
	for c in _men.keys():
		if not is_instance_valid(c) or not c.active:
			_men.erase(c)
			_links.erase(c)
	for c in game.counters:
		if not c.active or c.kind == "hq":
			continue
		if not _men.has(c):
			_men[c] = [c.men_start if pulse <= 1 else c.men]
		_men[c].append(c.men)
		if _men[c].size() > LOOK_BACK + 1:
			_men[c].pop_front()
		if c.firing and c.fire_on != null and is_instance_valid(c.fire_on) and game.combat.gap(c, c.fire_on) <= REACH:
			_link(c, c.fire_on, pulse)
		if c.in_melee and c.melee_with != null and is_instance_valid(c.melee_with):
			_link(c, c.melee_with, pulse)
	live = _fights(pulse)
	_write_news()


func _link(a, b, pulse: int) -> void:
	var ours = a if _ours(a) else b
	var foe = b if ours == a else a
	if not _ours(ours) or _ours(foe):
		return
	if not _links.has(ours):
		_links[ours] = {}
	_links[ours][foe] = pulse


func _ours(c) -> bool:
	return game._command_side(c.info["side"]) == game.player_side


## The formation whose commander answers for this unit's fight: {"key", "prefix"} or the unit itself.
func _answers_for(c) -> Dictionary:
	var seat: String = str(game.seat_hq[game.player_side].info["hq_of"])
	var path: Array = c.path
	for n in range(path.size(), 0, -1):
		if str(path[n - 1]) == "":
			continue
		var key: String = game.command.key_of(path.slice(0, n))
		if key == seat or seat.begins_with(key + "|"):
			break
		if game.scenario["commanders"].has(key):
			return {"key": key, "prefix": path.slice(0, n)}
	var top = c.parent_counter if c.parent_counter != null else c
	return {"key": "unit %d" % top.uid, "unit": top}


func _fights(pulse: int) -> Dictionary:
	var out := {}
	for c in _links.keys():
		for foe in _links[c].keys():
			if not is_instance_valid(foe) or not foe.active or pulse - int(_links[c][foe]) >= STAYS:
				_links[c].erase(foe)
		if _links[c].is_empty():
			continue
		var who := _answers_for(c)
		if not out.has(who["key"]):
			who["ours"] = []
			who["foes"] = []
			who["commanded"] = game.commands(c)
			out[who["key"]] = who
		var f: Dictionary = out[who["key"]]
		f["ours"].append(c)
		for foe in _links[c]:
			if not f["foes"].has(foe):
				f["foes"].append(foe)
	for key in out:
		var f: Dictionary = out[key]
		f["share"] = 0.5 + 0.5 * tanh(STEEP * (strain(f["foes"]) - strain(f["ours"])))
		f["mid"] = _middle(f["ours"])
		f["at"] = f["mid"].lerp(_middle(f["foes"]), 0.5)
		if f.has("unit"):
			f["name"] = str(f["unit"].info["name"])
		else:
			f["name"] = str(f["prefix"].back()).get_slice(" (", 0)
	return out


## How hard a body of troops has been used: its losses over the last half hour and the state of
## its men, by numbers. 0 is fresh and unhurt; 1 is routed, or a fifth of its men gone.
func strain(units: Array) -> float:
	var had := 0.0
	var lost := 0.0
	var state := 0.0
	for u in units:
		var then: float = maxf(1.0, _men[u][0] if _men.has(u) else u.men)
		had += then
		lost += maxf(0.0, then - u.men)
		state += STATE_WEIGHT[u.morale_state] * then
	return (LOSS_WEIGHT * lost + state) / maxf(1.0, had)


func _middle(units: Array) -> Vector2:
	var mid := Vector2.ZERO
	var men := 0.0
	for u in units:
		mid += u.center * maxf(1.0, u.men)
		men += maxf(1.0, u.men)
	return mid / maxf(1.0, men)


static func band(share: float) -> int:
	return 2 if share > WINNING else (0 if share < LOSING else 1)


# --------------------------------------------------------------------- the news ----

func _commander(f: Dictionary) -> Dictionary:
	if f.has("unit"):
		return game.command.unit_commander(f["unit"].info, f["unit"].leader)
	return game.command.commander_for(f["prefix"], f["ours"][0].info["side"])


## The share of the bar as the man on the spot sees it. `slip` is how far out his staff is in
## this fight, -1 to 1; it stays the same through the fight, so that his word does not flicker.
func judged(share: float, cmd: Dictionary, slip: float) -> float:
	var hope := (float(cmd["aggression"]) - float(cmd["caution"])) * HOPE
	return clampf(share + hope + (10.0 - float(cmd["staff"])) * BLUR * slip, 0.04, 0.96)


func _write_news() -> void:
	var now: float = game.game_seconds
	var seat = game.seat_hq[game.player_side]
	for key in live:
		var f: Dictionary = live[key]
		if not f["commanded"]:
			continue                                # another man's fight: nobody writes to the player about it
		var cmd := _commander(f)
		var w: Dictionary = _wrote.get(key, {"at": -INF, "band": -1, "slip": _rng.randf_range(-1.0, 1.0), "every": 0.0})
		_wrote[key] = w
		var share := judged(f["share"], cmd, w["slip"])
		var says := band(share)
		if int(w["band"]) >= 0 and says != int(w["band"]) \
				and says == band(share + (STICKS if says < int(w["band"]) else -STICKS)):
			pass                                    # he has changed his mind
		elif int(w["band"]) >= 0:
			says = int(w["band"])
		var since: float = now - float(w["at"])
		if int(w["band"]) >= 0 and (since < WRITE_AGAIN or (says == int(w["band"]) and since < float(w["every"]))):
			continue
		w["at"] = now
		w["band"] = says
		w["every"] = (35.0 - 2.0 * float(cmd["energy"])) * 60.0       # 15 to 33 minutes
		_ride({"key": key, "share": share, "band": says, "at": f["at"], "who": cmd["name"], "name": f["name"], "written": now, "over": false},
			f["mid"], seat)
	for key in _wrote.keys():
		if not live.has(key):
			# The fight is over; that has to reach the player as well before the bar goes.
			_wrote.erase(key)
			var last = known.get(key, null)
			for n in riding:
				if n["key"] == key:
					last = n
			if last != null:
				_ride({"key": key, "written": now, "over": true}, last["at"], seat)


func _ride(news: Dictionary, from: Vector2, seat) -> void:
	news["arrives"] = game.game_seconds + from.distance_to(seat.center) / game.COURIER_SPEED
	riding.append(news)


## Brings in what has arrived by now.
func arrivals() -> void:
	for n in riding.duplicate():
		if float(n["arrives"]) > game.game_seconds:
			continue
		riding.erase(n)
		var had = known.get(n["key"], null)
		if had != null and float(had["written"]) > float(n["written"]):
			continue                                # a later line overtook it
		if n["over"]:
			known.erase(n["key"])
		else:
			known[n["key"]] = n


## What the bars show now: the news the player has, or in the true view every fight as it is.
func showing() -> Array:
	if game.battle_on and not game.true_view:
		return known.values()
	var out: Array = []
	for key in live:
		var f: Dictionary = live[key]
		out.append({"key": key, "share": f["share"], "band": band(f["share"]), "at": f["at"], "who": "", "name": f["name"],
			"written": game.game_seconds, "over": false})
	return out


# ---------------------------------------------------------------------- the bars ----

func _process(delta: float) -> void:
	arrivals()
	_due -= delta
	if _due <= 0.0:
		_due = 0.5
		_find_room()
	_pad.queue_redraw()


func _screen(at: Vector2) -> Vector2:
	return game.cam.unproject_position(game.terrain.point(at.x, at.y, 0.3))


func _in_view(at: Vector2) -> bool:
	return not game.cam.is_position_behind(game.terrain.point(at.x, at.y, 0.3)) and _pad.get_rect().grow(40.0).has_point(_screen(at))


func _box(mid: Vector2) -> Rect2:
	return Rect2(mid - Vector2(BAR.x * 0.5 + 4.0, BAR.y * 0.5 + 4.0), Vector2(BAR.x + 8.0, BAR.y + 30.0))


## Moves each bar aside from the cards near it, no further than it must.
func _find_room() -> void:
	var cards: Array = []
	if Counter.as_tiles:
		var half: float = Counter.tile_side / game.cam.size * _pad.size.y * 0.5
		for c in game.counters:
			if c.active and c.visible and c.stack_top == null and _in_view(c.center):
				cards.append(Rect2(_screen(c.center) - Vector2(half, half), Vector2(half, half) * 2.0))
	for n in showing():
		if not _in_view(n["at"]):
			continue
		var from := _screen(n["at"])
		var best := INF
		var was: Vector2 = _nudge.get(n["key"], Vector2.ZERO)
		var pick := Vector2.ZERO
		for ring in 4:
			for i in (1 if ring == 0 else 8):
				var by := Vector2.from_angle(TAU * i / 8.0) * Vector2(52.0, 34.0) * ring
				var box := _box(from + by)
				var cost := by.length() * 12.0 - (500.0 if by.is_equal_approx(was) else 0.0)
				for r in cards:
					cost += box.intersection(r).get_area() if box.intersects(r) else 0.0
				if cost < best:
					best = cost
					pick = by
		_nudge[n["key"]] = pick


## Bars that would lie on one another become one: the fight that is going worst, and a count.
func arrange() -> void:
	placed = []
	var all := showing()
	all.sort_custom(func(a, b) -> bool: return a["share"] < b["share"])
	for n in all:
		if not _in_view(n["at"]):
			continue
		var at := _screen(n["at"])
		var box := _box(at + _nudge.get(n["key"], Vector2.ZERO))
		var over := false
		for p in placed:
			if p["rect"].intersects(box):
				p["more"].append(n)
				over = true
				break
		if not over:
			placed.append({"rect": box, "at": at, "news": n, "more": []})


func paint(pad: Control) -> void:
	placed = []
	if not shown or game.battle_over:
		return
	arrange()
	var hover := pad.get_local_mouse_position()
	var told = null
	for p in placed:
		_bar(pad, p)
		if p["rect"].has_point(hover):
			told = p
	if told != null:
		_tell(pad, told)


func _bar(pad: Control, p: Dictionary) -> void:
	var n: Dictionary = p["news"]
	var age: float = game.game_seconds - float(n["written"])
	var clear := lerpf(1.0, 0.45, clampf((age - FRESH) / (STALE - FRESH), 0.0, 1.0))
	var box: Rect2 = p["rect"]
	var bar := Rect2(box.position + Vector2(4.0, 4.0), BAR)
	var mid := bar.get_center()
	if mid.distance_to(p["at"]) > 24.0:             # moved off the cards: a thread to where the fight is
		pad.draw_line(mid, p["at"], Color(0.08, 0.07, 0.06, 0.75 * clear), 3.0, true)
		pad.draw_circle(p["at"], 4.0, Color(0.08, 0.07, 0.06, 0.85 * clear))
	pad.draw_rect(bar.grow(3.0), Color(0.08, 0.07, 0.06, 0.95 * clear))
	var ours: Color = game.seat_hq[game.player_side].fill if game.player_side == "austria" else OURS_BLUE
	var theirs: Color = OURS_BLUE if game.player_side == "austria" else Color(0.94, 0.93, 0.89)
	var cut: float = BAR.x * float(n["share"])
	pad.draw_rect(Rect2(bar.position, Vector2(cut, BAR.y)), Color(ours, clear))
	pad.draw_rect(Rect2(bar.position + Vector2(cut, 0.0), Vector2(BAR.x - cut, BAR.y)), Color(theirs, clear))
	pad.draw_line(Vector2(mid.x, bar.position.y - 3.0), Vector2(mid.x, bar.end.y + 3.0), Color(0.95, 0.74, 0.20), 2.0)
	var words: String = WORDS[int(n["band"])]
	if game.battle_on and not game.true_view:
		words += ", %s" % game._clock(float(n["written"]))
	if not p["more"].is_empty():
		words += "  +%d" % p["more"].size()
	var font := Look.font(700)
	var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	var tag := Rect2(Vector2(mid.x - wide * 0.5 - 6.0, bar.end.y + 3.0), Vector2(wide + 12.0, 19.0))
	pad.draw_rect(tag, Color(TONES[int(n["band"])], maxf(0.75, clear)))
	pad.draw_string(font, tag.position + Vector2(6.0, 14.5), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.WHITE)


## Under the mouse: whose word it is, how old, and the other fights the bar stands for.
func _tell(pad: Control, p: Dictionary) -> void:
	var lines := PackedStringArray()
	for n in [p["news"]] + p["more"]:
		if n["who"] == "":
			lines.append("%s: %s" % [n["name"], WORDS[int(n["band"])].to_lower()])
		else:
			lines.append("%s, %s: %s, written %s, %d minutes ago" % [n["who"], n["name"], WORDS[int(n["band"])].to_lower(),
				game._clock(float(n["written"])), int((game.game_seconds - float(n["written"])) / 60.0)])
	var font := Look.font(500)
	var wide := 0.0
	for l in lines:
		wide = maxf(wide, font.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x)
	var size := Vector2(wide + 20.0, lines.size() * 21.0 + 12.0)
	var at: Vector2 = p["rect"].position + Vector2(0.0, p["rect"].size.y + 6.0)
	at.x = clampf(at.x, 4.0, maxf(4.0, pad.size.x - size.x - 4.0))
	if at.y + size.y > pad.size.y:
		at.y = p["rect"].position.y - size.y - 6.0
	pad.draw_rect(Rect2(at, size), Look.PANEL)
	pad.draw_rect(Rect2(at, size), Look.BRASS, false, 1.0)
	for i in lines.size():
		pad.draw_string(font, at + Vector2(10.0, 22.0 + i * 21.0), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Look.INK)
