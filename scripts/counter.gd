extends MeshInstance3D
## An elastic NATO-style counter draped on the terrain.
## Its rectangle is the unit's real footprint: frontage (across the facing)
## by depth (along the facing). In elastic mode the footprint area is kept
## constant, so stretching the frontage thins the depth and vice versa.
## Frontage and depth are the TRUE footprint and are what combat uses. A line
## only a few metres deep would be invisible, so the counter is drawn (and
## clicked) at least DRAW_MIN_DEPTH deep: a display floor, not a real size.

const Terrain := preload("res://scripts/terrain.gd")
const Troops := preload("res://scripts/troops.gd")

const LIFT := 0.15
## Seen from far off a unit is a block standing on the board: a slab this thick (map units,
## by the unit's size), its top carrying the unit's sign, its sides shaded, a shadow beside it.
const BLOCK_MIN := 0.22
const BLOCK_MAX := 0.8
const BLOCK_SHARE := 0.2          # thickness as a share of the block's shorter side
const BEVEL_SHARE := 0.5          # the bevel as a share of the block's thickness
const BAND_SHARE := 0.28          # the strip along the front edge that carries the size mark
const BAND_MIN_DEPTH := 0.9       # blocks shallower than this (90 m) have no room for the strip
const LINE_W := 0.16
const MIN_FRONTAGE := 0.4
const MIN_DEPTH := 0.2
const DRAW_MIN_DEPTH := 0.25     # 25 m display floor (Chris, 12 Dec 2026)
const MARKER_MIN := 0.45         # combat markers stay readable on small counters
const MARKER_MAX := 1.3
const SMOKE := Color(0.84, 0.84, 0.82, 0.85)
const FLASH := Color(1.0, 0.72, 0.1, 0.95)
const MELEE := Color(0.75, 0.05, 0.05)
const INK := Color(0.08, 0.08, 0.1)
const HANDLE := Color(1.0, 0.85, 0.1)
## Sustained rates on open ground, km/h, from the unit stats workbook (Movement sheet):
## infantry road march, cavalry walk, foot artillery walk.
const SPEED_KMH := {"infantry": 4.0, "cavalry": 6.0, "artillery": 4.8, "hq": 8.0}
## Formed cavalry at the trot: 600 paces in a two-minute move, the gallop 800 (Reisswitz 1824,
## the scale of marches; the pace taken at 0.73 m).
const TROT_KMH := 13.0
const GALLOP_OVER_TROT := 800.0 / 600.0
const TURN_DEG_PER_MIN := 30.0

var terrain: Terrain
var info := {}
var kind := "infantry"
var fill := Color.WHITE
var center := Vector2.ZERO      # world x, z
var bearing := 0.0              # compass degrees, 0 = north
var frontage := 10.0            # world units (x100 m)
var depth := 5.0
var area := 50.0
var selected := false
var in_group := false            # part of the selected formation
var active := true               # false while broken down into sub-units
var path: Array = []             # chain of command above this unit, army first
var formation_key := ""
var parent_counter = null         # the brigade this battalion belongs to, if any
var sub_counters: Array = []
var handle_size := 0.6
var has_order := false
# --- fighting state, set up and changed by combat.gd ---
var uid := 0
var rating := {}                 # fire, ranges, melee, morale from the unit stats workbook
var men := 0
var men_start := 0
var guns := 0
var gun_damage := 0.0
var morale_state := 0            # 0 steady, 1 shaken, 2 retreating, 3 routed
var disordered := false
var stance := "advance"          # "advance" halts and fires on meeting the enemy, "attack" assaults
var blocked := false             # halted by an enemy in contact
var fire_run := 0                # pulses it has been in the same standing fire fight
var withdrawing := false         # its order is to get away: in contact it tests to break off
var via = null                   # a point to pass on the way to order_target (breaking off round an enemy)
var speed_mult := 1.0
var quiet := 0                   # pulses since last under fire
var smoke := false               # it fired in the last pulse: its own powder smoke hangs in front of it
var lost_pulse := 0
var routs := 0
var intermixed := false          # its disorder comes from a fight it won or drew, not from being thrown back
var missing := 0
var trot := false                # cavalry drawing off out of fire rides at the trot until it halts
var gave_up := false             # a part of it has laid down its arms since it last broke
var overrun := 0                 # pulses enemy infantry has spent taking prisoners from this unit
var strays := 0                  # stragglers from the present rout, some of whom come back
var prisoners := 0
var firing := false
var fire_at := Vector2.ZERO
# for the map only (fighting.gd): whom it fires on and with what, and whom it fought hand to hand
var fire_on = null
var fire_rifles := false
var fire_guns := false
var melee_with = null
var melee_steel := false         # blades were crossed; false when one side went before that
var fought_at := Vector2.INF
var fight_sign := 0              # Fighting.QUIET, UNDER_FIRE, FIRING or HAND_TO_HAND
var dirty := false
var gun_rating := {}             # fire and ranges of the unit's own guns
var leader := {}                 # the brigade commander: name, traits and any ratings of his own
var lance := 0.0                 # share of the regiments that carry lances
var under_fire := false          # it lost 1% or more to fire in the last pulse
var fatigue := 0.0               # 0 fresh to 100; Tired at 40, Exhausted at 75
var blown := 0                   # pulses until the horses have their wind back after a charge
var rounds := 0.0                # cartridges a man in the pouches
var rounds_full := 0.0
var reserve_rounds := 0.0        # cartridges a man still in the battalion carts
var shells := 0.0                # rounds a gun in the limbers
var shells_full := 0.0
var reserve_shells := 0.0        # rounds a gun still in the wagons
var in_melee := false
var close_mind := {}             # what its commander last decided about storming the enemy in front
var guns_taken := 0
var guns_left := 0               # guns standing in the position with their teams shot down by rifle fire
var to_front := false            # a battery that has moved and not yet fronted the enemy
var limbered := false            # a battery that has limbered up under rifle fire and is driving off
var broken := false              # a brigade that failed its break test
var break_tested := false
var pursued := 0                 # pulses cavalry has spent riding this unit down since it broke
var charge_note := false
var unseen := false              # an enemy the player's side cannot see now (main.gd hides it in the reported view)
const STATE_INK := [Color(0.08, 0.08, 0.1), Color(0.95, 0.55, 0.1), Color(0.85, 0.1, 0.1), Color(0.85, 0.1, 0.1)]
var deploy_ratio := 0.0          # if set, re-form to this frontage:depth ratio on arrival
var order_target := Vector2.ZERO
var _built_at := Vector2.INF
var _built_bearing := 0.0

## True while units are shown as figures (the 3D view): the counter is then only an outline on
## the ground under them, hidden by hills like everything else.
static var as_figures := false
var troops: Troops

## True while the map is seen from far off: a unit is then only its card (below) and the ground it
## holds; nearer in the card stands over its figures or its block.
static var as_tiles := false

## At every zoom a unit carries a board-game counter: a square card with its sign, its names and
## two numbers (see _draw_tile), standing on a staff over the unit's middle and facing the viewer.
static var tile_side := 4.0                 # the card's side in map units at the point looked at; grows with the zoom
static var eye := Transform3D.IDENTITY      # the camera, set by main whenever the view changes
static var eye_far := 100.0                 # its distance from the point looked at
static var eye_flat := false                # the map table: the camera draws without perspective
static var edge_zoom := 20.0               # the zoom the edges of the tinted ground are drawn for (goes in steps)
const TILE_THICK := 0.07          # of the card's side
const TILE_BEVEL := 0.035
const CARD_UP := 1.2              # the card's middle stands this many sides above the unit, up the screen
const STRIP := 0.32               # height of the strip of signs under the card, in sides
const NEAR_BIG := 0.6             # cards nearer and further than the point looked at grow and shrink by less than
                                  # perspective would have it: 1 would make them all one size on the screen
const CARD_PULL := 0.25           # drawn this far along the way from the eye to the unit, and as much smaller: it looks
                                  # the same, and no hill, wood or house can stand in front of it
const TINT := 0.30                # how strongly the ground a unit holds is coloured
var card_side := 4.0              # this card's own side, in map units where the unit stands
var ground: MeshInstance3D        # the ground the unit holds, tinted in its side's colour (see draw_ground)
# the signs on the strip under the card (sight.gd sets them)
var cover_sign := ""              # "", "wood", "village" or "works"
var rise_sign := 0                # 1 on a rise, -1 in a hollow, 0 on level ground
var sees_count := -1              # enemy units it can see; -1 where the player is not told
var dimmed := false               # the unit picked cannot see this one, while the map shows what it sees
var tile: Node3D
var tile_body: MeshInstance3D
var tile_texts := {}             # the card's lettering: "numbers", "left", "right", "badge"
var tile_numbers := ""            # the two numbers along the bottom, as the player may know them (set by main)
var tile_named := true             # false for an enemy the player knows only by sight: the card gives no names
var stack_top = null              # the counter whose card lies on top of this one; null when its own card shows
var stack: Array = []             # the counters under this card
var _tile_sig := ""
var _tv := PackedVector3Array()
var _tc := PackedColorArray()

var block: MeshInstance3D         # the solid body of the block, lit by the sun and casting a shadow
var _bv := PackedVector3Array()
var _bn := PackedVector3Array()
var _bc := PackedColorArray()
var _raise := 0.0                # height of the block's top face while its sign is drawn
var _v := PackedVector3Array()
var _c := PackedColorArray()


func setup(p_terrain: Terrain, unit: Dictionary, sides: Dictionary) -> void:
	terrain = p_terrain
	info = unit
	kind = unit["kind"]
	fill = Color.html(str(sides[unit["side"]]["colour"]))
	path = unit["path"]
	formation_key = "%s|%s|%s" % [unit["side"], path[0], path[1]]
	if unit.has("at"):
		center = Vector2(float(unit["at"][0]) * 10.0, terrain.size.y - float(unit["at"][1]) * 10.0)
	bearing = float(unit["bearing"])
	frontage = float(unit["frontage_m"]) / Terrain.M_PER_UNIT
	depth = float(unit["depth_m"]) / Terrain.M_PER_UNIT
	area = frontage * depth
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.no_depth_test = true
	mat.render_priority = 1
	material_override = mat
	block = MeshInstance3D.new()
	var wood := StandardMaterial3D.new()
	wood.vertex_color_use_as_albedo = true
	wood.roughness = 0.75
	wood.cull_mode = BaseMaterial3D.CULL_DISABLED
	block.material_override = wood
	block.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(block)
	ground = MeshInstance3D.new()
	var tint := StandardMaterial3D.new()
	tint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tint.vertex_color_use_as_albedo = true
	tint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tint.cull_mode = BaseMaterial3D.CULL_DISABLED
	tint.disable_fog = true
	tint.render_priority = -1
	ground.material_override = tint
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ground)
	if terrain.material != null:
		troops = Troops.new()
		add_child(troops)
		troops.setup(self, terrain)
	rebuild()


func forward() -> Vector2:
	var a := deg_to_rad(bearing)
	return Vector2(sin(a), -cos(a))


func right() -> Vector2:
	var a := deg_to_rad(bearing)
	return Vector2(cos(a), sin(a))


## World (x, z) to local (u along frontage, v along facing).
func to_uv(p: Vector2) -> Vector2:
	var d := p - center
	return Vector2(d.dot(right()), d.dot(forward()))


func from_uv(u: float, v: float) -> Vector2:
	return center + right() * u + forward() * v


## Whether a point of the map lies on the ground the unit holds.
func contains(p: Vector2) -> bool:
	var q := to_uv(p)
	return absf(q.x) <= frontage * 0.5 and absf(q.y) <= draw_depth() * 0.5


## Depth as drawn on the map: the true depth, but never thinner than the display floor.
func draw_depth() -> float:
	return maxf(depth, DRAW_MIN_DEPTH)


func handles() -> Dictionary:
	return {
		"frontage": from_uv(frontage * 0.5, 0.0),
		"depth": from_uv(0.0, draw_depth() * 0.5),
		"rotate": from_uv(0.0, draw_depth() * 0.5 + handle_size * 5.0),
	}


func set_frontage(f: float, elastic: bool) -> void:
	frontage = maxf(f, MIN_FRONTAGE)
	if elastic:
		frontage = minf(frontage, area / MIN_DEPTH)
		depth = area / frontage
	else:
		area = frontage * depth
	rebuild()


func set_depth(d: float, elastic: bool) -> void:
	depth = maxf(d, MIN_DEPTH)
	if elastic:
		depth = minf(depth, area / MIN_FRONTAGE)
		frontage = area / depth
	else:
		area = frontage * depth
	rebuild()


## Formation presets keep the footprint area and change its shape.
func set_shape(frontage_to_depth: float) -> void:
	frontage = sqrt(area * frontage_to_depth)
	depth = area / frontage
	rebuild()


func order_march(target: Vector2) -> void:
	has_order = true
	via = null
	order_target = target
	rebuild()


func halt() -> void:
	has_order = false
	trot = false
	rebuild()


func distance_to_go() -> float:
	return center.distance_to(order_target) if has_order else 0.0


## Length of an infantryman's pace in cm on a slope, every 5 degrees from 0 to 30 (Rziha's
## measurements, in Balck, Tactics I; research/height-effects-1866.md). Going down shortens
## the pace more than going up.
const PACE_UP_CM := [77.0, 74.0, 72.0, 70.0, 67.0, 60.0, 50.0]
const PACE_DOWN_CM := [77.0, 70.0, 62.0, 56.0, 50.0, 45.0, 30.0]


## Share of the level march rate kept on a slope, from the rise in metres over the next
## 100 m (negative going down). Infantry keeps the share of its pace length; for cavalry and
## guns there is no measurement and the old rough guess stands.
func slope_factor(rise: float) -> float:
	if kind != "infantry":
		return clampf(1.0 - 4.0 * absf(rise) / Terrain.M_PER_UNIT, 0.4, 1.0)
	var table: Array = PACE_UP_CM if rise >= 0.0 else PACE_DOWN_CM
	var steps: float = minf(rad_to_deg(atan(absf(rise) / Terrain.M_PER_UNIT)) / 5.0, 6.0)
	var i: int = mini(int(steps), 5)
	return lerpf(table[i], table[i + 1], steps - float(i)) / 77.0


## World units per game second. Slower in a deployed line (a rough guess) and on slopes.
## Infantry in columns, a brigade in two lines of battalion columns included, marches at the
## full rate: 200 paces in two minutes in Reisswitz, and 3.4 to 4.4 km/h across country under
## fire on 3 July 1866 (research/march-rates-and-retreat-losses-1866.md).
func march_speed() -> float:
	var kmh: float = SPEED_KMH.get(kind, 4.0)
	var ratio := frontage / depth
	var formation := 1.0
	if ratio >= 4.0:
		formation = 0.5
	elif ratio >= 1.0 and kind != "infantry":
		formation = 0.75
	var ahead := center + forward()
	var rise := terrain.metres_at(ahead.x, ahead.y) - terrain.metres_at(center.x, center.y)
	var slope := slope_factor(rise)
	var weary := 1.0                # tired men march slower; men running for their lives do not
	if speed_mult <= 1.0:
		if fatigue >= 75.0:
			weary = 0.65
		elif fatigue >= 40.0:
			weary = 0.85
	# Cavalry in action does not walk: going in to attack, drawing off out of fire, ordered
	# back or beaten, it trots, and breaks into a gallop when it runs.
	if kind == "cavalry" and (trot or withdrawing or morale_state >= 2 or stance == "attack"):
		return TROT_KMH * 1000.0 / 3600.0 / Terrain.M_PER_UNIT * slope * minf(speed_mult, GALLOP_OVER_TROT) * weary
	return kmh * 1000.0 / 3600.0 / Terrain.M_PER_UNIT * formation * slope * speed_mult * weary


## Where the unit is heading this moment.
func march_aim() -> Vector2:
	return via if via != null else order_target


## Carry out the current order for dt game seconds: wheel to face the target, then march.
func advance(dt: float) -> void:
	if not has_order or blocked or dt <= 0.0:
		return
	if via != null and center.distance_to(via) < 0.3:
		via = null
	var to := march_aim() - center
	var dist := to.length()
	if dist < 0.05:
		has_order = false
		# Troops that have gone back in hand halt and front to the enemy again ("halted and
		# fronted", as below); men who run do not.
		if (withdrawing and morale_state < 2) or morale_state == 2:
			bearing = fposmod(bearing + 180.0, 360.0)
		if deploy_ratio > 0.0:
			var ratio := deploy_ratio
			deploy_ratio = 0.0
			set_shape(ratio)
		else:
			rebuild()
		return
	var want := fposmod(rad_to_deg(atan2(to.x, -to.y)), 360.0)
	var diff := fposmod(want - bearing + 180.0, 360.0) - 180.0
	# Troops going back face about where they stand; they do not wheel the brigade round.
	# ("Their columns halted and faced about", "halted and fronted": Prussian staff history,
	# Schweinschädel and p. 263; research/losses-of-broken-troops-1866.md.)
	if absf(diff) > 90.0 and (withdrawing or morale_state >= 2):
		bearing = fposmod(bearing + 180.0, 360.0)
		diff = fposmod(want - bearing + 180.0, 360.0) - 180.0
	if absf(diff) > 1.0:
		var max_turn := TURN_DEG_PER_MIN * dt / 60.0
		bearing = fposmod(bearing + clampf(diff, -max_turn, max_turn), 360.0)
	else:
		bearing = want
		center += to / dist * minf(dist, march_speed() * dt)
	if center.distance_to(_built_at) > 0.1 or absf(bearing - _built_bearing) > 1.0:
		rebuild()
	elif troops != null and as_figures:
		troops.place()


func rebuild() -> void:
	_v = PackedVector3Array()
	_c = PackedColorArray()
	_built_at = center
	_built_bearing = bearing
	var hf := frontage * 0.5
	var hd := draw_depth() * 0.5
	if has_order:
		var t := to_uv(order_target)
		# A broad arrow lying on the ground from the unit to where it is ordered: red for an
		# attack, green for any other march (colours of this game, no period convention).
		var route := Color(0.72, 0.13, 0.10, 0.62) if stance == "attack" else Color(0.22, 0.62, 0.20, 0.62)
		_arrow(t, 0.10 if as_figures else 0.30, route)
	var mat: StandardMaterial3D = material_override
	# Blocks stand on the ground and are hidden by it like anything else; the faint footprint
	# under figures keeps its own depth test as before.
	mat.no_depth_test = false
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_raise = 0.0
	_bv = PackedVector3Array()
	_bn = PackedVector3Array()
	_bc = PackedColorArray()
	# A garrison stands by the houses, not in its footprint, so close to the ground is tinted
	# only when the unit is picked; its card still stands over it.
	var housed: bool = as_figures and troops != null and not selected and not in_group and troops.holds_village()
	if as_tiles:
		_rebuild_under_tile(hf, hd)
		return
	var band := 0.0                                 # depth of the size-mark strip
	if not as_figures:
		# The body is a solid lit by the sun: walls, a bevel round the top, and the top face.
		# The sign is inked on the face, inside the bevel.
		var thick := block_height()
		var bevel := minf(thick * BEVEL_SHARE, minf(hf, hd) * 0.5)
		if draw_depth() - bevel * 2.0 >= BAND_MIN_DEPTH:
			band = (draw_depth() - bevel * 2.0) * BAND_SHARE
		_block_body(hf, hd, thick, bevel, band)
		hf -= bevel
		hd -= bevel
		_raise = thick
		if band > 0.0:
			_size_mark(hf, hd - band * 0.5, band)
	block.visible = not as_figures
	# On the flat map table nothing else is lit, so the blocks keep their plain colours there.
	(block.material_override as StandardMaterial3D).shading_mode = (
		BaseMaterial3D.SHADING_MODE_UNSHADED if terrain.style == 2 else BaseMaterial3D.SHADING_MODE_PER_PIXEL)
	# Lines thin out on small counters so the symbol stays readable.
	var lw := clampf(minf(frontage, draw_depth()) * 0.07, 0.025, LINE_W)
	if as_figures:
		lw = minf(lw, 0.015)
	var edge: Color = HANDLE if (selected or in_group) else STATE_INK[morale_state]
	var w := lw * (1.6 if selected else 1.0)
	if not as_figures:                              # under figures the tinted ground has its own edge
		_line(-hf, -hd, hf, -hd, w, edge)
		_line(hf, -hd, hf, hd, w, edge)
		_line(hf, hd, -hf, hd, w * 2.2, edge)      # heavier front edge shows the facing
		_line(-hf, hd, -hf, -hd, w, edge)
	# The unit's sign fills the box behind the strip: crossed belts for foot, one belt for
	# horse, a shot for guns (the standard military symbols; headquarters carry a staff).
	var box_top := hd - band
	if band > 0.0 and not as_figures:
		_line(-hf, box_top, hf, box_top, lw * 0.7, edge)
	match kind if not as_figures else "":
		"infantry":
			_line(-hf, -hd, hf, box_top, lw, INK)
			_line(-hf, box_top, hf, -hd, lw, INK)
		"cavalry":
			_line(-hf, -hd, hf, box_top, lw, INK)
		"artillery":
			_disc(0.0, (box_top - hd) * 0.5, minf(hf, (box_top + hd) * 0.5) * 0.42, INK)
	_combat_markers(hf, hd)
	if troops != null:
		troops.visible = as_figures
		if as_figures:
			troops.refresh()
	if men_start > 0 and kind != "hq" and not housed:
		# Strength bar behind the rear edge: full width at full strength.
		var left := float(men) / float(men_start) * frontage
		_line(-hf, -hd - lw * 2.0, -hf + left, -hd - lw * 2.0, lw * 1.5, Color(0.1, 0.75, 0.2))
		if left < frontage:
			_line(-hf + left, -hd - lw * 2.0, hf, -hd - lw * 2.0, lw * 1.5, Color(0.75, 0.1, 0.1))
	match kind:
		"hq":
			_line(-hf, -hd, -hf, -hd * 4.0, lw, INK)          # headquarters staff
	_raise = 0.0
	if selected:
		_draw_handles(hf, hd, lw)
	_commit()
	refresh_tile()


func _draw_handles(hf: float, hd: float, lw: float) -> void:
	var hs := handle_size
	_patch(hf - hs, -hs, hf + hs, hs, HANDLE, 0.02)
	_patch(-hs, hd - hs, hs, hd + hs, HANDLE, 0.02)
	_line(0.0, hd, 0.0, hd + hs * 5.0, lw, HANDLE)
	_disc(0.0, hd + hs * 5.0, hs * 1.2, HANDLE)


## What lies on the ground while the unit is only a card: its march arrow, and handles for the unit
## picked. The ground it holds is draw_ground's.
func _rebuild_under_tile(hf: float, hd: float) -> void:
	block.visible = false
	if troops != null:
		troops.visible = false
	var lw := clampf(tile_side * 0.02, 0.03, LINE_W * 2.0)
	if selected:
		_draw_handles(hf, hd, lw)
	_commit()
	refresh_tile()


func _commit() -> void:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _v
	arrays[Mesh.ARRAY_COLOR] = _c
	var m := ArrayMesh.new()
	if _v.size() > 0:
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh = m
	var solid := ArrayMesh.new()
	if _bv.size() > 0:
		var body_arrays := []
		body_arrays.resize(Mesh.ARRAY_MAX)
		body_arrays[Mesh.ARRAY_VERTEX] = _bv
		body_arrays[Mesh.ARRAY_NORMAL] = _bn
		body_arrays[Mesh.ARRAY_COLOR] = _bc
		solid.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, body_arrays)
	block.mesh = solid
	draw_ground()


## The colour the unit's ground is tinted in: its side's, strengthened so that it tells on fields.
func side_tint() -> Color:
	if fill.get_luminance() > 0.7:
		return Color(1.0, 1.0, 0.97)
	return Color.from_hsv(fill.h, minf(1.0, fill.s * 1.7), clampf(fill.v, 0.55, 0.85))


## Tints the ground the unit holds: its true frontage and depth, with an edge, a heavy bar along
## the front and a point showing which way it faces. Where it stands among trees or houses the
## colour shows through them, so that a brigade in a wood can be found.
func draw_ground() -> void:
	var housed: bool = as_figures and troops != null and not selected and not in_group and troops.holds_village()
	ground.visible = active and kind != "hq" and (as_figures or as_tiles) and not housed
	if not ground.visible:
		ground.mesh = null
		return
	(ground.material_override as StandardMaterial3D).no_depth_test = as_figures and _among_trees_or_houses()
	var hf := frontage * 0.5
	var hd := maxf(draw_depth() * 0.5, edge_zoom * 0.003)
	var lift := 0.0 if as_figures else 0.15
	var step := 0.5 if as_figures else 1.0
	var nu := clampi(int(ceil(hf * 2.0 / step)), 1, 60)
	var nv := clampi(int(ceil(hd * 2.0 / step)), 1, 60)
	var verts := PackedVector3Array()
	var cols := PackedColorArray()
	var picks := PackedInt32Array()
	var tint := side_tint()
	var body := Color(tint, TINT)
	for j in nv + 1:
		for i in nu + 1:
			verts.append(_at(lerpf(-hf, hf, float(i) / nu), lerpf(-hd, hd, float(j) / nv), lift))
			cols.append(body)
	for j in nv:
		for i in nu:
			var a := j * (nu + 1) + i
			picks.append_array([a, a + 1, a + nu + 2, a, a + nu + 2, a + nu + 1])
	var edge: Color = HANDLE if selected or in_group else (tint.darkened(0.15) if tint.get_luminance() < 0.8 else Color(0.98, 0.97, 0.90))
	var w := edge_zoom * 0.0028
	var bar := w * 3.0
	_band(verts, cols, picks, Vector2(-hf - w, -hd - w), Vector2(hf + w, -hd - w), Vector2(0.0, w), nu, edge, lift)
	_band(verts, cols, picks, Vector2(-hf - w, hd), Vector2(hf + w, hd), Vector2(0.0, bar), nu, edge, lift)
	_band(verts, cols, picks, Vector2(-hf - w, -hd), Vector2(-hf - w, hd), Vector2(w, 0.0), nv, edge, lift)
	_band(verts, cols, picks, Vector2(hf, -hd), Vector2(hf, hd), Vector2(w, 0.0), nv, edge, lift)
	var at := verts.size()
	verts.append_array([_at(-bar * 1.6, hd + bar, lift), _at(bar * 1.6, hd + bar, lift), _at(0.0, hd + bar * 2.8, lift)])
	cols.append_array([edge, edge, edge])
	picks.append_array([at, at + 1, at + 2])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_COLOR] = cols
	arrays[Mesh.ARRAY_INDEX] = picks
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	ground.mesh = m


## One edge of the tinted ground, from a to b and `across` wide, cut into n pieces to follow the relief.
func _band(verts: PackedVector3Array, cols: PackedColorArray, picks: PackedInt32Array, a: Vector2, b: Vector2, across: Vector2, n: int, col: Color, lift: float) -> void:
	var at := verts.size()
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		verts.append(_at(p.x, p.y, lift))
		verts.append(_at(p.x + across.x, p.y + across.y, lift))
		cols.append(col)
		cols.append(col)
	for i in n:
		var k := at + i * 2
		picks.append_array([k, k + 1, k + 3, k, k + 3, k + 2])


## Any of the ground it holds (corners, sides, middle) under trees or among houses.
func _among_trees_or_houses() -> bool:
	if Troops.combat == null:
		return false
	for u in [-0.5, 0.0, 0.5]:
		for v in [-0.5, 0.0, 0.5]:
			if Troops.combat.place_at(from_uv(u * frontage, v * depth)) != "":
				return true
	return false


# --- the board-game counter over every unit ------------------------------------------------

## Shows, hides, redraws and places the card as the view and the unit's state require.
func refresh_tile() -> void:
	if not (active and stack_top == null):
		if tile != null:
			tile.visible = false
		return
	if tile == null:
		_make_tile()
	tile.visible = true
	var sig := "%s|%s|%d|%d|%s|%s|%d|%s|%d|%s|%d|%d|%s" % [tile_numbers, tile_named, morale_state, stack.size(), selected, in_group,
		stack_sign(), tile_own(), guns, cover_sign, rise_sign, sees_count, dimmed]
	if sig != _tile_sig:
		_tile_sig = sig
		_draw_tile()
	place_tile()


## Where the middle of the card stands, in the world, for the present view; also works out its size.
func card_at() -> Vector3:
	var foot := terrain.point(center.x, center.y)
	card_side = tile_side
	if not eye_flat:
		var off := (foot - eye.origin).dot(-eye.basis.z)
		card_side *= pow(clampf(off / eye_far, 0.2, 10.0), NEAR_BIG)
	return foot + eye.basis.y * card_side * CARD_UP


## Stands the card over the unit, facing the viewer. Units behind the viewer show none.
func place_tile() -> void:
	if tile == null or not (active and stack_top == null):
		return
	var mid := card_at()
	tile.visible = eye_flat or (mid - eye.origin).dot(-eye.basis.z) > 0.05
	var s := card_side
	mid += eye.basis.z * float(uid % 16) * 0.002 * s
	if eye_flat:
		mid += eye.basis.z * (tile_side * 10.0 + 20.0)
	else:
		mid = eye.origin + (mid - eye.origin) * CARD_PULL
		s *= CARD_PULL
	tile.transform = Transform3D(Basis(eye.basis.x * s, eye.basis.z * s, -eye.basis.y * s), mid)


func _make_tile() -> void:
	tile = Node3D.new()
	add_child(tile)
	tile_body = MeshInstance3D.new()
	var card := StandardMaterial3D.new()
	card.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	card.vertex_color_use_as_albedo = true
	card.cull_mode = BaseMaterial3D.CULL_DISABLED
	# drawn after the tinted ground and the shade over unseen ground, yet hiding what lies behind it
	card.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	card.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_ALWAYS
	card.render_priority = 6
	card.disable_fog = true
	tile_body.material_override = card
	tile_body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tile.add_child(tile_body)
	var look := preload("res://scripts/look.gd")
	for key in ["numbers", "left", "right", "badge", "sees"]:
		var t := Label3D.new()
		t.font = look.font(800 if key in ["numbers", "badge", "sees"] else 600)
		t.font_size = 96
		t.outline_size = 0
		t.shaded = false
		t.double_sided = true
		t.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		t.modulate = INK
		t.render_priority = 7
		t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# lying on the card and read from the bottom edge; the names at the sides run up and down it
		var turn := Basis(Vector3.RIGHT, -PI * 0.5)
		if key == "left":
			turn = Basis(Vector3.UP, PI * 0.5) * turn
		elif key == "right":
			turn = Basis(Vector3.UP, -PI * 0.5) * turn
		t.basis = turn
		tile.add_child(t)
		tile_texts[key] = t


## The card's own colour: the side's, lightened where black ink would not read on it.
func tile_colour() -> Color:
	var col := fill
	if col.get_luminance() < 0.45:
		col = col.lerp(Color.WHITE, 0.3)
	col.a = 1.0
	return col


## Short forms for the names at the card's sides.
const SHORT := [["Headquarters", "HQ"], ["Division troops", "Div art"], ["Division", "Div"], ["Brigade", ""],
	["Bataillon", "Btl"], ["Battalion", "Btl"], ["Infantry", "Inf"], ["Cavalry", "Cav"], ["cavalry", "Cav"],
	["Artillery", "Art"], ["artillery", "Art"], ["Reserve", "Res"], ["reserve", "Res"], ["Heavy", "Hvy"],
	["Light", "Lt"], ["Guard", "Gd"], ["Battery", "Bty"], ["-pounder", "-pdr"], ["Landwehr", "Ldw"],
	["Fusilier", "Fus"], ["Combined", "Comb"], ["Archduke", "Erzh"], ["Saxon", "Sax"], ["troops", "trps"],
	["Second", "2nd"], ["First", "1st"], ["Royal", "Royal"]]


static func short_name(full: String) -> String:
	var t := full
	var cut := t.find(" (")
	if cut >= 0:
		t = t.substr(0, cut)
	cut = t.find(": ")
	if cut >= 0:
		t = t.substr(cut + 2)
	t = t.trim_prefix("HQ ")
	for pair in SHORT:
		t = t.replace(pair[0], pair[1])
	if t.ends_with(" Corps") or t.ends_with(" Army"):
		t = t.substr(0, t.rfind(" "))
	t = t.trim_prefix("Corps ")
	while t.contains("  "):
		t = t.replace("  ", " ")
	return t.strip_edges()


## The formation the unit belongs to, for the left side of its card.
func tile_parent() -> String:
	var own := str(info.get("name", ""))
	if parent_counter != null:
		return short_name(str(parent_counter.info["name"]))
	for i in [2, 1, 0]:
		var part := str(path[i]) if path.size() > i else ""
		if part == "" or part.begins_with("Army troops") or part.begins_with("Army headquarters"):
			continue
		if own.begins_with(part) or (kind == "hq" and i > 0):
			continue                                # division troops and headquarters name the next formation up
		if kind == "hq" and short_name(part) == short_name(own):
			return ""
		return short_name(part)
	return ""


## The unit's own name, for the right side of its card; a headquarters gives its commander's.
func tile_own() -> String:
	if kind == "hq":
		var who := str(info.get("commander", ""))
		var cut := who.find(" (")
		if cut >= 0:
			who = who.substr(0, cut)
		if who.length() > 12 and who.contains(" "):
			who = who.substr(who.rfind(" ") + 1)
		return who
	return short_name(str(info.get("name", "")))


## Draws the card, in its own frame: one unit square, x to the right, -z up the card, y off the map.
## Laid out as a cardboard counter of a board wargame: the unit's sign in a frame in the upper
## middle with its size mark above; its formation up the left side and its own name down the
## right; two large numbers along the bottom (strength and morale); and, where several units
## lie under one card, their number on a white tab at the corner. Below hangs a strip of signs: the
## cover it has (none drawn: none), a rise or a hollow (none drawn: level), and how many of the enemy it sees.
func _draw_tile() -> void:
	_tv = PackedVector3Array()
	_tc = PackedColorArray()
	var face := tile_colour()
	var base := 0.0
	# the staff, from the unit's place on the ground up to the card
	_rect(-0.022, -CARD_UP, 0.022, -0.5, 0.0, INK)
	_dot(0.0, -CARD_UP, 0.05, INK, 0.0)
	if not stack.is_empty():
		# the cards underneath show at two edges
		_slab(0.07, 0.07, 0.0, face.darkened(0.12))
		base = TILE_THICK
	_slab(0.0, 0.0, base, face)
	var top := base + TILE_THICK
	var y1 := top + 0.004
	var y2 := top + 0.008
	if selected or in_group:
		var w := 0.05 if selected else 0.028
		_frame(0.0, 0.0, 0.5 - w * 0.5, 0.5 - w * 0.5, w, HANDLE, y2)
	# the sign: a frame on paper, standing in the upper middle
	var bw := 0.21
	var bh := 0.135
	var bv := 0.13
	_rect(-bw, bv - bh, bw, bv + bh, y1, face.lerp(Color.WHITE, 0.7))
	var lw := 0.022
	_frame(0.0, bv, bw, bh, lw, INK, y2)
	match kind:
		"infantry":
			_stroke(-bw, bv - bh, bw, bv + bh, lw, INK, y2)
			_stroke(-bw, bv + bh, bw, bv - bh, lw, INK, y2)
		"cavalry":
			_stroke(-bw, bv - bh, bw, bv + bh, lw, INK, y2)
		"artillery":
			_dot(0.0, bv, 0.055, INK, y2)
		"hq":
			_stroke(-bw, bv - bh, -bw, bv - bh - 0.2, lw, INK, y2)       # the staff of a headquarters
	if kind != "hq" and kind != "artillery" and guns > 0:
		_dot(0.0, bv - bh * 0.55, 0.026, INK, y2)                       # guns of its own with the brigade
	# the size mark above the frame
	var mark := size_mark()
	var mh := 0.085
	var step := mh * (0.95 if mark.begins_with("X") else 0.5)
	var mv := bv + bh + 0.035 + mh * 0.5
	for i in mark.length():
		var u := (float(i) - (mark.length() - 1) * 0.5) * step
		if mark[i] == "X":
			_stroke(u - mh * 0.36, mv - mh * 0.5, u + mh * 0.36, mv + mh * 0.5, 0.017, INK, y2)
			_stroke(u - mh * 0.36, mv + mh * 0.5, u + mh * 0.36, mv - mh * 0.5, 0.017, INK, y2)
		else:
			_stroke(u, mv - mh * 0.5, u, mv + mh * 0.5, 0.017, INK, y2)
	# fighting: a tab at the upper left with the weightiest sign of the units under this card
	var fight := stack_sign()
	if fight > 0:
		_sign_tab(fight, top + 0.03)
	# the lettering
	var bottom := tile_numbers
	if kind == "hq":
		bottom = short_name(str(info.get("name", ""))) if tile_named else ""
	var ink: Color = STATE_INK[morale_state] if morale_state == 0 else STATE_INK[morale_state].darkened(0.25)
	_letter("numbers", bottom, Vector3(0.0, y2, 0.27), 0.46 if kind != "hq" else 0.30, 0.88, ink)
	_letter("left", tile_parent() if tile_named else "", Vector3(-0.36, y2, -0.11 if fight == 0 else -0.03), 0.16, 0.44 if fight == 0 else 0.36, INK)
	_letter("right", tile_own() if tile_named else "", Vector3(0.355, y2, -0.08 if stack.is_empty() else -0.03), 0.16, 0.48 if stack.is_empty() else 0.36, INK)
	if stack.is_empty():
		tile_texts["badge"].visible = false
	else:
		var y3 := top + 0.03
		_rect(0.25, 0.25, 0.53, 0.53, y3, INK)
		_rect(0.27, 0.27, 0.51, 0.51, y3 + 0.004, Color.WHITE)
		_letter("badge", str(stack.size() + 1), Vector3(0.39, y3 + 0.008, -0.385), 0.3, 0.2, INK)
	_draw_strip()
	if dimmed:
		for i in _tc.size():
			_tc[i] = _tc[i].lerp(DIM, 0.62)
		for key in tile_texts:
			tile_texts[key].modulate = (tile_texts[key].modulate as Color).lerp(DIM, 0.3)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _tv
	arrays[Mesh.ARRAY_COLOR] = _tc
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	tile_body.mesh = m


const DIM := Color(0.05, 0.07, 0.12)
const PAPER := Color(0.96, 0.93, 0.84)
const SIGN_WOOD := Color(0.10, 0.42, 0.14)
const SIGN_HOUSE := Color(0.60, 0.20, 0.12)
const SIGN_EARTH := Color(0.45, 0.28, 0.10)
const SIGN_RISE := Color(0.72, 0.38, 0.05)
const SIGN_HOLLOW := Color(0.10, 0.35, 0.65)


## The strip under the card. Left, its cover: a tree, a house, the bank of a field work, or a thin
## line for open ground. Middle, how the ground lies: a peak for a rise, a peak turned down for a
## hollow, a bar for level ground. Right, for the player's own troops, an eye and the number of
## enemy units they see.
func _draw_strip() -> void:
	tile_texts["sees"].visible = false
	if kind == "hq" or (sees_count < 0 and cover_sign == "" and rise_sign == 0):
		return                                      # in the open on level ground: nothing to say
	var top := -0.5
	var low := top - STRIP
	var mid := top - STRIP * 0.5
	var wide := 0.5 if sees_count >= 0 else 0.09
	var y := TILE_THICK
	_rect(-0.5, low, wide, top, y, INK)
	_rect(-0.48, low + 0.02, wide - 0.02, top, y + 0.01, PAPER)
	y += 0.02
	match cover_sign:
		"wood":
			_rect(-0.35, mid - 0.13, -0.31, mid - 0.06, y, SIGN_EARTH)
			_peak(-0.33, mid - 0.07, 0.12, 0.13, SIGN_WOOD, y)
			_peak(-0.33, mid, 0.09, 0.13, SIGN_WOOD, y)
		"village":
			_rect(-0.43, mid - 0.12, -0.23, mid + 0.01, y, SIGN_HOUSE)
			_peak(-0.33, mid, 0.14, 0.13, SIGN_HOUSE, y)
		"works":
			_tquad(_tp(-0.47, mid - 0.09, y), _tp(-0.19, mid - 0.09, y), _tp(-0.26, mid + 0.08, y), _tp(-0.40, mid + 0.08, y), SIGN_EARTH)
	if rise_sign > 0:
		_peak(-0.07, mid - 0.11, 0.11, 0.23, SIGN_RISE, y)
	elif rise_sign < 0:
		_peak(-0.07, mid + 0.11, 0.11, -0.23, SIGN_HOLLOW, y)
	if sees_count >= 0:
		var eye_ink := INK if sees_count > 0 else Color(0.5, 0.5, 0.48)
		for i in 20:                                # a long eye with its pupil
			var a := Vector2.from_angle(TAU * i / 20.0)
			var b := Vector2.from_angle(TAU * (i + 1) / 20.0)
			_tv.append_array([_tp(0.14, mid, y), _tp(0.14 + a.x * 0.085, mid + a.y * 0.052, y), _tp(0.14 + b.x * 0.085, mid + b.y * 0.052, y)])
			_tc.append_array([eye_ink, eye_ink, eye_ink])
		_dot(0.14, mid, 0.032, Color.WHITE, y + 0.01)
		_letter("sees", str(sees_count), Vector3(0.355, y + 0.01, -mid), 0.30, 0.21, eye_ink)


## A triangle standing on (u, v), `half` wide to either side and `tall` high (below nought: pointing down).
func _peak(u: float, v: float, half: float, tall: float, col: Color, y: float) -> void:
	_tv.append_array([_tp(u - half, v, y), _tp(u + half, v, y), _tp(u, v + tall, y)])
	_tc.append_array([col, col, col])


## The weightiest sign among the units lying under this card, itself included.
func stack_sign() -> int:
	var out := fight_sign
	for c in stack:
		if is_instance_valid(c):
			out = maxi(out, c.fight_sign)
	return out


## The sign on the card: crossed blades on red, hand to hand; a burst on orange, firing; an open
## burst on paper, under fire and not firing back. Shape and colour both tell them apart.
func _sign_tab(fight: int, y: float) -> void:
	var c := Vector2(-0.39, 0.39)
	var r := 0.15
	_rect(c.x - r, c.y - r, c.x + r, c.y + r, y, INK)
	var face: Color = [Color.WHITE, Color(0.96, 0.92, 0.82), Color(0.95, 0.45, 0.05), MELEE][fight]
	r -= 0.02
	_rect(c.x - r, c.y - r, c.x + r, c.y + r, y + 0.004, face)
	if fight == 3:
		for s in [-1.0, 1.0]:
			_stroke(c.x - 0.085 * s, c.y - 0.085, c.x + 0.095 * s, c.y + 0.095, 0.034, Color.WHITE, y + 0.008)
			_stroke(c.x - 0.085 * s, c.y - 0.025, c.x - 0.025 * s, c.y - 0.085, 0.028, Color.WHITE, y + 0.008)
		return
	var ray: Color = Color.WHITE if fight == 2 else Color(0.80, 0.30, 0.02)
	for i in 8:
		var way := Vector2.from_angle(TAU * i / 8.0 + PI / 8.0)
		_stroke(c.x + way.x * 0.02, c.y + way.y * 0.02, c.x + way.x * 0.112, c.y + way.y * 0.112, 0.030, ray, y + 0.008)
	_dot(c.x, c.y, 0.058, ray, y + 0.010)
	if fight == 1:
		_dot(c.x, c.y, 0.036, face, y + 0.012)


## Called by fighting.gd when what the unit is seen to be doing changes.
func show_sign(to: int) -> void:
	if to == fight_sign:
		return
	fight_sign = to
	show_card()


## Brings the card up to date after a change in what it shows: its own, or the one it lies under.
func show_card() -> void:
	(stack_top if stack_top != null and is_instance_valid(stack_top) else self).refresh_tile()


## Sets one piece of the card's lettering: `tall` is the height of a line, `room` the length it may take.
func _letter(key: String, text: String, at: Vector3, tall: float, room: float, col: Color) -> void:
	var t: Label3D = tile_texts[key]
	t.visible = text != ""
	if text == "":
		return
	t.text = text
	t.modulate = col
	t.position = at
	var px := tall / float(t.font_size)
	var wide := t.font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, t.font_size).x * px
	if wide > room:
		px *= room / wide
	t.pixel_size = px


func _tp(u: float, v: float, y: float) -> Vector3:
	return Vector3(u, y, -v)


func _tquad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
	_tv.append_array([a, b, c, a, c, d])
	_tc.append_array([col, col, col, col, col, col])


func _rect(u0: float, v0: float, u1: float, v1: float, y: float, col: Color) -> void:
	_tquad(_tp(u0, v0, y), _tp(u1, v0, y), _tp(u1, v1, y), _tp(u0, v1, y), col)


## A rectangular frame about (u, v), `hw` by `hh` to the middle of its strokes.
func _frame(u: float, v: float, hw: float, hh: float, w: float, col: Color, y: float) -> void:
	var k := w * 0.5
	_rect(u - hw - k, v - hh - k, u + hw + k, v - hh + k, y, col)
	_rect(u - hw - k, v + hh - k, u + hw + k, v + hh + k, y, col)
	_rect(u - hw - k, v - hh + k, u - hw + k, v + hh - k, y, col)
	_rect(u + hw - k, v - hh + k, u + hw + k, v + hh - k, y, col)


func _stroke(u0: float, v0: float, u1: float, v1: float, w: float, col: Color, y: float) -> void:
	var a := Vector2(u0, v0)
	var b := Vector2(u1, v1)
	var n := (b - a).normalized().orthogonal() * w * 0.5
	_tquad(_tp(a.x - n.x, a.y - n.y, y), _tp(b.x - n.x, b.y - n.y, y), _tp(b.x + n.x, b.y + n.y, y), _tp(a.x + n.x, a.y + n.y, y), col)


func _dot(u: float, v: float, radius: float, col: Color, y: float) -> void:
	for i in 20:
		var a0 := TAU * i / 20.0
		var a1 := TAU * (i + 1) / 20.0
		_tv.append_array([_tp(u, v, y), _tp(u + cos(a0) * radius, v + sin(a0) * radius, y), _tp(u + cos(a1) * radius, v + sin(a1) * radius, y)])
		_tc.append_array([col, col, col])


## One card as a solid: walls, a raised edge that is light above and to the left and dark below
## and to the right (painted, as the card always lies squared to the viewer), and its face.
func _slab(du: float, dv: float, y0: float, face: Color) -> void:
	var y1 := y0 + TILE_THICK
	var b := TILE_BEVEL
	var o := [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]
	var edge := [face.darkened(0.3), face.darkened(0.2), face.lightened(0.45), face.lightened(0.3)]
	for i in 4:
		var p: Vector2 = o[i] + Vector2(du, dv)
		var q: Vector2 = o[(i + 1) % 4] + Vector2(du, dv)
		var pi: Vector2 = o[i] * (1.0 - b * 2.0) + Vector2(du, dv)
		var qi: Vector2 = o[(i + 1) % 4] * (1.0 - b * 2.0) + Vector2(du, dv)
		_tquad(_tp(p.x, p.y, y0 - 0.05), _tp(q.x, q.y, y0 - 0.05), _tp(q.x, q.y, y1 - b * 0.5), _tp(p.x, p.y, y1 - b * 0.5), face.darkened(0.4))
		_tquad(_tp(p.x, p.y, y1 - b * 0.5), _tp(q.x, q.y, y1 - b * 0.5), _tp(qi.x, qi.y, y1), _tp(pi.x, pi.y, y1), edge[i])
	var h := 0.5 - b
	_rect(du - h, dv - h, du + h, dv + h, y1, face)


## Placeholder signs that a block is fighting: powder smoke along the front of troops firing
## small arms, a muzzle flash and a bigger cloud in front of guns. The fire itself, the shells
## and a mêlée are drawn by fighting.gd.
func _combat_markers(hf: float, hd: float) -> void:
	var size := clampf(frontage * 0.12, MARKER_MIN, MARKER_MAX)
	if firing and not as_figures:                   # as figures, the smoke is real smoke (troops.gd)
		if kind == "infantry" and men > 0:
			var puffs := clampi(int(round(frontage / (size * 1.6))), 2, 14)
			for i in puffs:
				# Uneven spacing and size so the smoke does not look ruled.
				var wob := sin(float(uid * 7 + i * 13)) * 0.5 + 0.5
				var u := lerpf(-hf, hf, (float(i) + 0.5) / puffs)
				_disc(u, hd + size * (0.45 + 0.35 * wob), size * (0.38 + 0.22 * wob), SMOKE)
		if guns > 0:
			var blasts := 1 if kind != "artillery" else clampi(int(round(frontage / (size * 3.0))), 1, 5)
			for i in blasts:
				var u := 0.0 if blasts == 1 else lerpf(-hf, hf, (float(i) + 0.5) / blasts)
				var v := hd + size * 0.2
				_flash(u, v, size)
				_disc(u - size * 0.35, v + size * 1.9, size * 0.6, SMOKE)
				_disc(u + size * 0.3, v + size * 2.2, size * 0.75, SMOKE)


## Muzzle flash: a yellow wedge thrown forward from the gun line with a hot core.
func _flash(u: float, v: float, size: float) -> void:
	_tri(_at(u - size * 0.45, v, 0.08), _at(u + size * 0.45, v, 0.08), _at(u, v + size * 1.8, 0.08), FLASH)
	_tri(_at(u - size * 0.9, v + size * 0.5, 0.08), _at(u, v + size * 0.15, 0.08), _at(u, v + size * 0.75, 0.08), FLASH)
	_tri(_at(u + size * 0.9, v + size * 0.5, 0.08), _at(u, v + size * 0.15, 0.08), _at(u, v + size * 0.75, 0.08), FLASH)
	_disc(u, v + size * 0.35, size * 0.3, Color(1.0, 0.97, 0.8), 0.09)


func _at(u: float, v: float, lift: float) -> Vector3:
	var p := from_uv(u, v)
	return terrain.point(p.x, p.y, (0.04 if as_figures else LIFT) + _raise + lift * (0.3 if as_figures else 1.0))


func block_height() -> float:
	return clampf(minf(frontage, draw_depth()) * BLOCK_SHARE, BLOCK_MIN, BLOCK_MAX)


## The size mark of the unit: I a battery or company, II a battalion (or a group of
## batteries), III a regiment, X a brigade, XX a division, XXX a corps, XXXX an army.
func size_mark() -> String:
	var mark := str(info.get("echelon", ""))
	if mark == "" and kind == "artillery":
		# the scenario gives guns no mark: one battery, a group of batteries, or a reserve of several groups
		mark = "I" if guns <= 8 else ("II" if guns <= 32 else "III")
	return mark


func _size_mark(hf: float, v: float, band: float) -> void:
	var mark := size_mark()
	if mark == "":
		return
	var h := band * 0.62
	var step := h * (0.95 if mark.begins_with("X") else 0.5)
	var wide := step * mark.length()
	if wide > hf * 1.7:
		h *= hf * 1.7 / wide
		step *= hf * 1.7 / wide
	var w := clampf(h * 0.16, 0.012, LINE_W * 0.8)
	for i in mark.length():
		var u := (float(i) - (mark.length() - 1) * 0.5) * step
		if mark[i] == "X":
			_line(u - h * 0.36, v - h * 0.5, u + h * 0.36, v + h * 0.5, w, INK, 0.05)
			_line(u - h * 0.36, v + h * 0.5, u + h * 0.36, v - h * 0.5, w, INK, 0.05)
		else:
			_line(u, v - h * 0.5, u, v + h * 0.5, w, INK, 0.05)


## The solid body of the block: four walls, a bevel round the top edge, and the top face with
## its lighter strip for the size mark. Real geometry with normals, so the sun shades it by the
## hour and it throws a shadow on the ground.
func _block_body(hf: float, hd: float, thick: float, bevel: float, band: float) -> void:
	var wall := fill.darkened(0.12)
	wall.a = 1.0
	var edge := fill.lightened(0.18)                # the bevel catches the light
	edge.a = 1.0
	var corners := [Vector2(-hf, -hd), Vector2(hf, -hd), Vector2(hf, hd), Vector2(-hf, hd)]
	var inner := [Vector2(-hf + bevel, -hd + bevel), Vector2(hf - bevel, -hd + bevel),
		Vector2(hf - bevel, hd - bevel), Vector2(-hf + bevel, hd - bevel)]
	for i in 4:
		var a: Vector2 = corners[i]
		var b: Vector2 = corners[(i + 1) % 4]
		var ai: Vector2 = inner[i]
		var bi: Vector2 = inner[(i + 1) % 4]
		var out2 := (from_uv((a.x + b.x) * 0.5, (a.y + b.y) * 0.5) - center).normalized()
		var out := Vector3(out2.x, 0.0, out2.y)
		var n := clampi(int(ceil(a.distance_to(b) / 0.5)), 1, 60)
		for k in n:
			var p: Vector2 = a.lerp(b, float(k) / n)
			var q: Vector2 = a.lerp(b, float(k + 1) / n)
			var pi: Vector2 = ai.lerp(bi, float(k) / n)
			var qi: Vector2 = ai.lerp(bi, float(k + 1) / n)
			_solid(_on(p, -LIFT), _on(q, -LIFT), _on(q, thick - bevel), _on(p, thick - bevel), wall, out)
			_solid(_on(p, thick - bevel), _on(q, thick - bevel), _on(qi, thick), _on(pi, thick), edge, out + Vector3.UP)
	var face := fill
	face.a = 1.0
	var strip := fill.lightened(0.45) if fill.get_luminance() < 0.6 else fill.darkened(0.14)
	strip.a = 1.0
	_solid_patch(-hf + bevel, -hd + bevel, hf - bevel, hd - bevel - band, thick, face)
	if band > 0.0:
		_solid_patch(-hf + bevel, hd - bevel - band, hf - bevel, hd - bevel, thick, strip)


## A point of the block: (u, v) in the unit's frame, h above the counter's resting height.
func _on(uv: Vector2, h: float) -> Vector3:
	var p := from_uv(uv.x, uv.y)
	return terrain.point(p.x, p.y, LIFT + h)


## A flat four-cornered face of the block, wound and given a normal so that it faces `towards`.
func _solid(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, towards: Vector3) -> void:
	var normal := (a - c).cross(a - b)
	if normal.length() < 0.000001:
		return
	normal = normal.normalized()
	var pts := [a, b, c, a, c, d]
	if normal.dot(towards) < 0.0:
		normal = -normal
		pts = [a, c, b, a, d, c]
	for p in pts:
		_bv.append(p)
		_bn.append(normal)
		_bc.append(col)


func _solid_patch(u0: float, v0: float, u1: float, v1: float, h: float, col: Color) -> void:
	if u1 <= u0 or v1 <= v0:
		return
	var nu := clampi(int(ceil((u1 - u0) / 0.5)), 1, 60)
	var nv := clampi(int(ceil((v1 - v0) / 0.5)), 1, 60)
	for i in nu:
		for j in nv:
			var ua: float = lerpf(u0, u1, float(i) / nu)
			var ub: float = lerpf(u0, u1, float(i + 1) / nu)
			var va: float = lerpf(v0, v1, float(j) / nv)
			var vb: float = lerpf(v0, v1, float(j + 1) / nv)
			_solid(_on(Vector2(ua, va), h), _on(Vector2(ub, va), h), _on(Vector2(ub, vb), h), _on(Vector2(ua, vb), h), col, Vector3.UP)


func _tri(a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	_v.append(a)
	_v.append(b)
	_v.append(c)
	_c.append(col)
	_c.append(col)
	_c.append(col)


func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
	_tri(a, b, c, col)
	_tri(a, c, d, col)


## Filled rectangle in local coordinates, subdivided so it follows the ground.
func _patch(u0: float, v0: float, u1: float, v1: float, col: Color, lift: float) -> void:
	var nu := clampi(int(ceil((u1 - u0) / 0.5)), 1, 60)
	var nv := clampi(int(ceil((v1 - v0) / 0.5)), 1, 60)
	for i in nu:
		for j in nv:
			var ua: float = lerpf(u0, u1, float(i) / nu)
			var ub: float = lerpf(u0, u1, float(i + 1) / nu)
			var va: float = lerpf(v0, v1, float(j) / nv)
			var vb: float = lerpf(v0, v1, float(j + 1) / nv)
			_quad(_at(ua, va, lift), _at(ub, va, lift), _at(ub, vb, lift), _at(ua, vb, lift), col)


## Constant-width line in local coordinates, following the ground.
func _line(u0: float, v0: float, u1: float, v1: float, width: float, col: Color, lift: float = 0.04) -> void:
	var a := Vector2(u0, v0)
	var b := Vector2(u1, v1)
	var length := a.distance_to(b)
	if length < 0.001:
		return
	var dir := (b - a) / length
	a -= dir * width * 0.5
	b += dir * width * 0.5
	var side := Vector2(-dir.y, dir.x) * width * 0.5
	var n := clampi(int(ceil(length / 1.0)), 1, 160)
	for i in n:
		var p: Vector2 = a.lerp(b, float(i) / n)
		var q: Vector2 = a.lerp(b, float(i + 1) / n)
		_quad(
			_at(p.x - side.x, p.y - side.y, lift), _at(p.x + side.x, p.y + side.y, lift),
			_at(q.x + side.x, q.y + side.y, lift), _at(q.x - side.x, q.y - side.y, lift), col)


## A ribbon from the unit's middle to the point t, thin at the tail and swelling to a head.
func _arrow(t: Vector2, width: float, col: Color, lift: float = 0.05) -> void:
	var length := t.length()
	if length < width * 2.0:
		return
	var dir := t / length
	var side := Vector2(-dir.y, dir.x)
	var head := minf(width * 3.0, length * 0.4)
	var body := length - head
	var n := clampi(int(ceil(body / 1.0)), 1, 160)
	var edge := col.darkened(0.35)
	for i in n:
		var f0 := float(i) / n
		var f1 := float(i + 1) / n
		var w0 := width * lerpf(0.25, 1.0, f0) * 0.5
		var w1 := width * lerpf(0.25, 1.0, f1) * 0.5
		var p := dir * body * f0
		var q := dir * body * f1
		var c0 := Color(col, col.a * lerpf(0.35, 1.0, f0))
		var c1 := Color(col, col.a * lerpf(0.35, 1.0, f1))
		var a := _at(p.x - side.x * w0, p.y - side.y * w0, lift)
		var b := _at(p.x + side.x * w0, p.y + side.y * w0, lift)
		var c := _at(q.x + side.x * w1, q.y + side.y * w1, lift)
		var d := _at(q.x - side.x * w1, q.y - side.y * w1, lift)
		_v.append_array([a, b, c, a, c, d])
		_c.append_array([c0, c0, c1, c0, c1, c1])
	var neck := dir * body
	_tri(_at(neck.x - side.x * width * 1.1, neck.y - side.y * width * 1.1, lift),
		_at(neck.x + side.x * width * 1.1, neck.y + side.y * width * 1.1, lift), _at(t.x, t.y, lift), col)
	_tri(_at(neck.x - side.x * width * 1.1, neck.y - side.y * width * 1.1, lift),
		_at(neck.x - side.x * width * 0.5, neck.y - side.y * width * 0.5, lift), _at(t.x, t.y, lift), edge)


func _disc(u: float, v: float, radius: float, col: Color, lift: float = 0.05) -> void:
	var mid := _at(u, v, lift)
	var steps := 20
	for i in steps:
		var a0 := TAU * i / steps
		var a1 := TAU * (i + 1) / steps
		_tri(mid, _at(u + cos(a0) * radius, v + sin(a0) * radius, lift),
			_at(u + cos(a1) * radius, v + sin(a1) * radius, lift), col)
