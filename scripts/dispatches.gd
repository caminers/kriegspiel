extends RefCounted
## What each dispatch is about, and how to get there: the report book's way back to the map.
## main.gd notes the subject of a message as it is written (about_...); a click on the dispatch
## (battle_ui.gd) calls go_to, which selects those troops and brings them into view.
##
## A subject is {"prefix", "side"} for a formation or {"uid", "up"} for one unit ("up" is the
## brigade a battalion came from, in case it has been re-formed since), with "at", the place it
## was written from. Units are noted by number, not by reference: a battalion can be gone by the
## time its report is read.

const FLIGHT := 0.45            # seconds the view takes to get there, so the eye can follow
const NEAREST := 14.0           # the closest view a click gives, in units of 100 m
const WIDEST := 60.0            # a single body is not looked at from further off than this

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
	return {"uid": u.uid, "up": u.parent_counter.uid if u.parent_counter != null else -1, "at": u.center}


func about_formation(prefix: Array, side: String, at: Vector2) -> Dictionary:
	return {"prefix": prefix.duplicate(), "side": side, "at": at}


## The formation or brigade an order was addressed to: his reports are about his command.
func about_order(o: Dictionary) -> Dictionary:
	if o.has("unit"):
		return about_unit(o["unit"])
	var dest = o.get("dest", null)
	if dest == null or not is_instance_valid(dest):
		return {}
	return about_formation(o["prefix"], str(dest.info["side"]), dest.center)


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
