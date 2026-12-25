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
var label: Label3D
var plate: MeshInstance3D        # the banner's cloth behind the label, in the side's colour
var banner_words := ""            # second line of the banner: the unit's state in words (set by main)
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
	label = Label3D.new()
	label.text = ("%s  %s" % [unit["echelon"], unit["name"]]).strip_edges()
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font = preload("res://scripts/look.gd").font(600)
	label.no_depth_test = true
	label.render_priority = 3
	label.outline_render_priority = 2
	label.font_size = 28
	label.outline_size = 8
	label.modulate = Color.WHITE
	label.outline_modulate = Color(0, 0, 0, 0.9)
	label.add_to_group("map_labels")
	add_child(label)
	plate = MeshInstance3D.new()
	plate.mesh = QuadMesh.new()
	var cloth := StandardMaterial3D.new()
	cloth.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cloth.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cloth.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	cloth.no_depth_test = true
	cloth.render_priority = 1
	plate.material_override = cloth
	plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(plate)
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
	# A garrison stands by the houses, not in its footprint, so the box is drawn round it only
	# when the unit is picked; its banner still names it and tells its state.
	var housed: bool = as_figures and troops != null and not selected and not in_group and troops.holds_village()
	var band := 0.0                                 # depth of the size-mark strip
	if as_figures:
		if not housed:
			var body := fill
			body.a = 0.22
			_patch(-hf, -hd, hf, hd, body, 0.0)
	else:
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
		lw = minf(lw, 0.015)                        # under figures only a fine outline is wanted
	if firing:
		var aim := to_uv(fire_at)
		_line(0.0, 0.0, aim.x, aim.y, 0.012 if as_figures else 0.05, Color(1.0, 0.25, 0.1, 0.3 if as_figures else 0.55))
	var ink: Color = HANDLE if (selected or in_group) else STATE_INK[morale_state]
	var w := lw * (1.6 if selected else 1.0)
	if not housed:
		_line(-hf, -hd, hf, -hd, w, ink)
		_line(hf, -hd, hf, hd, w, ink)
		_line(hf, hd, -hf, hd, w * 2.2, ink)      # heavier front edge shows the facing
		_line(-hf, hd, -hf, -hd, w, ink)
	# The unit's sign fills the box behind the strip: crossed belts for foot, one belt for
	# horse, a shot for guns (the standard military symbols; headquarters carry a staff).
	var box_top := hd - band
	if band > 0.0 and not as_figures:
		_line(-hf, box_top, hf, box_top, lw * 0.7, ink)
	match kind if not as_figures else "":
		"infantry":
			_line(-hf, -hd, hf, box_top, lw, INK)
			_line(-hf, box_top, hf, -hd, lw, INK)
		"cavalry":
			_line(-hf, -hd, hf, box_top, lw, INK)
		"artillery":
			_disc(0.0, (box_top - hd) * 0.5, minf(hf, (box_top + hd) * 0.5) * 0.42, INK)
	if band == 0.0 and not as_figures and kind != "hq":
		_sign_card(block_height())                  # a line too thin to carry its sign flies it on a card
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
		var hs := handle_size
		_patch(hf - hs, -hs, hf + hs, hs, HANDLE, 0.02)
		_patch(-hs, hd - hs, hs, hd + hs, HANDLE, 0.02)
		_line(0.0, hd, 0.0, hd + hs * 5.0, lw, HANDLE)
		_disc(0.0, hd + hs * 5.0, hs * 1.2, HANDLE)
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
	var top := terrain.point(center.x, center.y, 0.0)
	label.position = top + Vector3(0.0, maxf(frontage, draw_depth()) * 0.35 + 0.6, 0.0)
	hang_banner()


## The banner: the unit's name and, under it, its state in words, on cloth of its side's colour.
## Called when the label moves, changes size or changes words.
func hang_banner() -> void:
	var title := ("%s  %s" % [info["echelon"], info["name"]]).strip_edges()
	var text := title if banner_words == "" else "%s\n%s" % [title, banner_words]
	if label.text != text:
		label.text = text
	plate.visible = label.visible
	if not plate.visible:
		return
	var lines := 1 if banner_words == "" else 2
	var longest := maxi(title.length(), banner_words.length())
	var px := label.pixel_size
	var size := Vector2((longest * 0.50 + 1.6) * label.font_size * px, (lines * 1.30 + 0.4) * label.font_size * px)
	(plate.mesh as QuadMesh).size = size
	plate.position = label.position
	var cloth: StandardMaterial3D = plate.material_override
	cloth.albedo_color = Color(fill.darkened(0.45), 0.80)


## Placeholder signs that the unit is fighting, until there are proper graphics:
## powder smoke along the front of troops firing small arms, a muzzle flash and a
## bigger cloud in front of guns, crossed bayonets over a unit in a mêlée.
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
	if in_melee:
		var s := clampf(maxf(frontage, draw_depth()) * 0.22, MARKER_MIN * 2.0, MARKER_MAX * 1.6)
		_disc(0.0, 0.0, s * 1.05, Color(1.0, 1.0, 1.0, 0.92), 0.09)
		_line(-s * 0.7, -s * 0.7, s * 0.7, s * 0.7, s * 0.14, MELEE, 0.1)
		_line(-s * 0.7, s * 0.7, s * 0.7, -s * 0.7, s * 0.14, MELEE, 0.1)
		# Hilts: a short cross-piece near the lower end of each blade.
		_line(-s * 0.62, -s * 0.28, -s * 0.28, -s * 0.62, s * 0.11, MELEE, 0.1)
		_line(s * 0.62, -s * 0.28, s * 0.28, -s * 0.62, s * 0.11, MELEE, 0.1)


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


## A unit standing in a thin line (guns, horse, a deployed battalion) has no room on its top for
## a sign, so the sign stands over its middle on an upright card: frame, sign, size mark above.
func _sign_card(thick: float) -> void:
	var wide := clampf(frontage * 0.3, 1.1, 2.6)
	var tall := wide * 2.0 / 3.0
	var post := tall * 0.45
	var base := terrain.point(center.x, center.y, LIFT + thick)
	var r2 := right()
	var across := Vector3(r2.x, 0.0, r2.y)
	var f2 := forward()
	var face := Vector3(f2.x, 0.0, f2.y)
	var paper := fill.lightened(0.25) if fill.get_luminance() < 0.6 else fill
	paper.a = 1.0
	var lw := wide * 0.045
	# the post, then the card, then the ink a hair in front of each face
	_card_line(base, across, face * 0.0, 0.0, 0.0, 0.0, post, lw, INK)
	_quad(base + across * (-wide * 0.5) + Vector3.UP * post, base + across * (wide * 0.5) + Vector3.UP * post,
		base + across * (wide * 0.5) + Vector3.UP * (post + tall), base + across * (-wide * 0.5) + Vector3.UP * (post + tall), paper)
	for side in [-1.0, 1.0]:
		var off: Vector3 = face * (0.012 * side)
		var x := wide * 0.5
		var y0 := post
		var y1 := post + tall
		for edge in [[-x, y0, x, y0], [x, y0, x, y1], [x, y1, -x, y1], [-x, y1, -x, y0]]:
			_card_line(base, across, off, edge[0], edge[1], edge[2], edge[3], lw, INK)
		match kind:
			"infantry":
				_card_line(base, across, off, -x, y0, x, y1, lw, INK)
				_card_line(base, across, off, -x, y1, x, y0, lw, INK)
			"cavalry":
				_card_line(base, across, off, -x, y0, x, y1, lw, INK)
			"artillery":
				var mid := base + off + Vector3.UP * (post + tall * 0.5)
				var rad := tall * 0.2
				for i in 14:
					var a0 := TAU * i / 14.0
					var a1 := TAU * (i + 1) / 14.0
					_tri(mid, mid + across * cos(a0) * rad + Vector3.UP * sin(a0) * rad, mid + across * cos(a1) * rad + Vector3.UP * sin(a1) * rad, INK)
		var mark := size_mark()
		var h := tall * 0.28
		var step := h * (0.95 if mark.begins_with("X") else 0.5)
		var yc := y1 + h * 0.85
		for i in mark.length():
			var u := (float(i) - (mark.length() - 1) * 0.5) * step
			if mark[i] == "X":
				_card_line(base, across, off, u - h * 0.36, yc - h * 0.5, u + h * 0.36, yc + h * 0.5, lw * 0.9, INK)
				_card_line(base, across, off, u - h * 0.36, yc + h * 0.5, u + h * 0.36, yc - h * 0.5, lw * 0.9, INK)
			else:
				_card_line(base, across, off, u, yc - h * 0.5, u, yc + h * 0.5, lw * 0.9, INK)


## A stroke on the upright card: from (x0, y0) to (x1, y1), x across the card and y up it.
func _card_line(base: Vector3, across: Vector3, off: Vector3, x0: float, y0: float, x1: float, y1: float, width: float, col: Color) -> void:
	var a := Vector2(x0, y0)
	var b := Vector2(x1, y1)
	var dir := (b - a).normalized()
	a -= dir * width * 0.5
	b += dir * width * 0.5
	var n := Vector2(-dir.y, dir.x) * width * 0.5
	var pts: Array = []
	for q in [a - n, b - n, b + n, a + n]:
		pts.append(base + off + across * q.x + Vector3.UP * q.y)
	_quad(pts[0], pts[1], pts[2], pts[3], col)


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
