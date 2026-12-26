extends Node3D
## Kriegspiel prototype: isometric (orthographic 3D) view of a topo map
## with elastic NATO counters. Everything is built in code from
## data/koniggratz.json so the scenario stays plain data.

const Troops := preload("res://scripts/troops.gd")
const Grass := preload("res://scripts/grass.gd")
const Trees := preload("res://scripts/trees.gd")
const Terrain := preload("res://scripts/terrain.gd")
const Counter := preload("res://scripts/counter.gd")
const Command := preload("res://scripts/command.gd")
const Combat := preload("res://scripts/combat.gd")
const OrderParser := preload("res://scripts/order_parser.gd")
const HistoryScript := preload("res://scripts/history_script.gd")
const BattleUI := preload("res://scripts/battle_ui.gd")
const Scenery := preload("res://scripts/scenery.gd")
const Look := preload("res://scripts/look.gd")
const Staff := preload("res://scripts/staff.gd")
const HighCommand := preload("res://scripts/high_command.gd")
const Hud := preload("res://scripts/hud.gd")
const Fighting := preload("res://scripts/fighting.gd")
const Sight := preload("res://scripts/sight.gd")
const Balance := preload("res://scripts/balance.gd")
const Dispatches := preload("res://scripts/dispatches.gd")

const SCENARIO := "res://data/koniggratz.json"
const HISTORY := "res://tests/history/koniggratz_1866.json"   # what everyone did on the day
const KEY_PLACE := "Chlum"         # the place the day turned on, for the verdict
const REPORT_LINES := 200
const REPORT_WRITTEN := 300.0      # seconds a commander takes to write an account of his situation
const ORDER_WIDTH := 480.0         # of the order form, in pixels of the design size
const GHOST_SECONDS := 3600.0      # how long the mark of an enemy last seen stays on the map
const HEIGHTS := "res://data/height.bin"
const TOPO := "res://assets/topo.png"
const GROUND := "res://assets/ground.jpg"
const PITCH_DEG := 35.264       # true isometric: the tilt of the map-table view
const PITCH_3D := 28.0          # the tilt the 3D view opens at
const PITCH_MIN := 8.0
const PITCH_MAX := 85.0
const FOV_DEG := 35.0
const CAM_DISTANCE := 600.0
const ZOOM_MIN_3D := 1.5        # the 3D view may come down to a few hundred metres from the ground
const ZOOM_MIN := 6.0
const ZOOM_MAX := 340.0
const SEEN_IN_RAIN := 60.0         # the country fades out about 6 km beyond the point looked at in the rain
const RAIN_ENDS := 17.0            # o'clock: "late in the afternoon" (a guess at the hour)
const RAIN_SLANT := 12.0          # a drop falling about 8 m/s in the light air of Troops.wind (a guess)
const RAIN_THINS_OVER := 2.0       # hours over which it thins before it ends (a guess)
const FIGURES_BELOW := 26.0     # closer than this the 3D view shows troops as figures; further off, as counters
## At every zoom a unit carries a board-game counter: a card of about one size on the screen, this
## share of the height of ground in view.
const TILE_SHARE := 0.074
const TILE_STACKS_WITHIN := 0.8   # cards of one side nearer than this share of a card lie in one stack
const EDGE_STEP := 1.5            # the edges of the tinted ground are redrawn when the zoom changes by this much
const LATITUDE := 50.3          # of the field, for the height of the sun
const DECLINATION := 23.0       # of the sun on 3 July
const EXAGGERATIONS := [1.0, 3.0, 5.0, 8.0]
const LABEL_SCALE := 0.00045    # label pixel size per unit of camera size
const START_VIEW_KM := Vector2(16.0, 11.5)   # between Sadowa and Chlum
const START_SECONDS := 8.0 * 3600.0
const TIME_RATES := [1.0, 10.0, 60.0, 300.0]
## Camera size (map units visible top to bottom) below which labels appear.
const BRIGADE_LABELS_BELOW := 50.0   # further out the corps names stand alone
## The same lamps come out darker in the Forward+ renderer than in the OpenGL one: on Chris's
## machine (screenshot, 22 December 2026, the rainy morning) the ground had under half the light
## of the same view drawn in OpenGL. This makes most of that up; the rest is left as a dull day.
const FORWARD_GAIN := 1.75
const COURIER_SPEED := 12.0 * 10.0 / 3600.0   # mounted orderly, 12 km/h, in map units per second
const RECALL_SPEED := 20.0 * 10.0 / 3600.0    # a picked rider on a good horse, 20 km/h
const COUNTER_ORDER_WINDOW := 3600.0   # a change of orders within the hour costs time and order
const BREAK_OFF_MIN := 6.0             # extra minutes to break off troops who are in contact
const QUERY_PATIENCE := 1200.0         # seconds a commander waits for an answer beyond the two rides
const ANSWER_WRITTEN := 300.0   # a headquarters the computer plays takes five minutes to answer a question
const CONFIRM_WORDS := ["yes", "confirmed", "i confirm", "carry on", "carry out the order", "carry out your orders",
	"do as ordered", "proceed", "obey", "the order stands", "as ordered"]
const SUCCESSION_DELAY := 600.0   # seconds before a fallen commander's successor acts on his orders

var scenario := {}
var terrain: Terrain
var counters: Array[Counter] = []
var selected: Counter = null    # the unit under the cursor
var scope := 0                  # 0 = that unit only, 1 = its formation, 2 = the next one up...
var group: Array[Counter] = []  # everything the next order goes to
var elastic := true
var corps_labels := {}          # formation key -> Label3D

var rig: Node3D
var cam: Camera3D
var yaw_target := 45.0
var pitch := PITCH_3D
var perspective := true         # the 3D view; false = the isometric map table of the earlier builds
var tiles_due := 0.0
var figures_wanted := true      # in the 3D view, troops stand as figures (G turns them back into counters)
var scenery: Scenery
var sun: DirectionalLight3D
var sky_mat: ProceduralSkyMaterial
var rain: GPUParticles3D
var grass: Grass
var sight: Sight                  # cover, the lie of the ground, and what a unit can see
var fighting: Fighting            # gunfire, shell bursts and hand-to-hand fights on the map
var balance: Balance              # who is winning each fight, as last reported
var weather_shown := true        # the day as it was (rain and thick air); K shows the field in fair weather
var env: Environment
var light_gain := 1.0           # see FORWARD_GAIN
var hud: Label

var drag := ""                  # "", "move", "frontage", "depth", "rotate", "pan"
var drag_offset := Vector2.ZERO
var exaggeration_index := 1
var game_seconds := START_SECONDS
var rate_index := 2
var paused := true
var right_travel := 0.0
var _hud_minute := -1
var _label_timer := 0.0

# --- command: the player sits at a headquarters and sends orders by courier ---
var command: Command
var combat: Combat
var _pulse_clock := 0.0
var _contact_clock := 0.0
var _next_uid := 1
var player_side := "prussia"    # "prussia" or "austria" (which also commands the Saxons)
var umpire_mode := false        # true = move counters directly, as in the earlier builds
var true_view := false          # true = the log also shows what the umpire knows
var seat_hq := {}               # side -> the player's own headquarters counter
var hq_by_key := {}             # formation key -> headquarters counter
var couriers: Array = []        # orders on their way
var pending: Array = []         # orders received, waiting out the commander's decision time
var messages: Array = []        # {"text", "visible_at", "about"}; INF = only the umpire knows
var dispatches := Dispatches.new(self)      # what each message is about, and the way there (scripts/dispatches.gd)
var queries := {}               # recipient key -> the question he sent back and the order it was about
var missions: Array = []        # orders being carried out, step by step
var pending_order := {}
var ui_layer: CanvasLayer
var order_panel: PanelContainer
var order_title: Label
var order_heading: Label
var order_question: Label
var order_text: TextEdit
var order_readback: Label
var order_freedom: OptionButton
var order_send: Button
var order_button: Button
var order_copies: CheckBox
var report_state := {}          # recipient key -> which reports his present order has produced
var routine_state := {}         # formation key -> when its commander next writes, and what he last said
var order_estimate: Label
var parser: OrderParser
var order_ctx := {}             # entities and positions the parser reads names against
var order_base := {}            # the recipient chosen by clicking, before any "To X:" in the text
var order_parse := {}           # the staff's reading of the text as it stands
var marked_point = null         # a point marked on the map for "the point I have marked"
var marker_node: MeshInstance3D

# The battle as a game: a seat, an opponent, a clock that ends, and a result (begin_battle).
var battle_on := false          # false until the player has chosen a seat and begun
var battle_over := false
var history: HistoryScript = null   # plays everyone the player does not command
var seat_all := true            # the seat commands its whole side (Moltke, Benedek)
var seat_prefix: Array = []     # otherwise the chain of command down to the seat
var fog := false                # reported view: the enemy is drawn only where the player's side sees him
var pause_rule := "free"        # "free", "limited" (the clock runs while an order is written) or "none"
var end_seconds := INF
var end_reason := ""
var ghosts := {}                # enemy counter -> the mark left where it was last seen
var ui: BattleUI
var panels: Hud = null              # the panels round the map: top bar, order of battle, selection, small map
var topo_tex: Texture2D = null      # the map sheet, shown again on the small map
var staff: Staff = null             # the staffs of the commanders who carry out orders (scripts/staff.gd)
var high: HighCommand = null     # the army commanders and commander-in-chief the computer plays (scripts/high_command.gd)
var _reporting = null            # the order whose sender is being written to just now
var staff_on := false           # on in a battle; off on the test table unless a test turns it on


func _ready() -> void:
	scenario = JSON.parse_string(FileAccess.get_file_as_string(SCENARIO))
	command = Command.new(scenario)
	parser = OrderParser.new(scenario)
	_build_world()
	_build_camera()
	_build_hud()
	_build_order_panel()
	ui = BattleUI.new(self)
	panels = Hud.new(self)
	Look.apply(ui_layer)
	_say("You command from %s. Click a formation, then press O (or right-click the map) to write it an order." % (
		seat_hq[player_side].info["name"]))
	_place_corps_labels()
	_scale_labels()
	_update_hud()
	ui.show_start()


func _build_world() -> void:
	env = Environment.new()
	sky_mat = ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.36, 0.50, 0.70)
	sky_mat.sky_horizon_color = Color(0.74, 0.80, 0.84)
	sky_mat.ground_bottom_color = Color(0.62, 0.68, 0.70)
	sky_mat.ground_horizon_color = Color(0.74, 0.80, 0.84)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.86, 0.92, 1.0)
	env.ambient_light_energy = 0.32
	env.fog_light_color = Color(0.74, 0.80, 0.84)
	env.fog_sky_affect = 0.0
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	sun = DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.96, 0.88)
	sun.light_energy = 1.0
	sun.shadow_enabled = true
	sun.shadow_bias = 0.06
	sun.shadow_normal_bias = 1.5
	sun.directional_shadow_blend_splits = true
	sun.light_angular_distance = 0.5                # the sun's disc: shadows soften with distance
	if RenderingServer.get_current_rendering_method() != "gl_compatibility":
		# the finer light of the Forward+ and Mobile renderers: soft shade where trees and houses meet the ground
		env.ssao_enabled = true
		env.ssao_radius = 0.5
		env.ssao_intensity = 1.5
		light_gain = FORWARD_GAIN
		# a little more depth and colour, which that picture also lacked beside the OpenGL one
		env.adjustment_enabled = true
		env.adjustment_contrast = 1.05
		env.adjustment_saturation = 1.15
	add_child(sun)

	terrain = Terrain.new()
	terrain.exaggeration = EXAGGERATIONS[exaggeration_index]
	add_child(terrain)
	topo_tex = _load_texture(TOPO)
	terrain.setup(scenario["map"], HEIGHTS, _load_texture(GROUND), topo_tex)
	scenery = Scenery.new()
	add_child(scenery)
	scenery.setup(terrain, scenario, _load_texture(Trees.LEAVES))
	grass = Grass.new()
	add_child(grass)
	grass.setup(terrain, _load_texture(GROUND), scenery.bare_ground(Grass.BARE_PX))
	combat = Combat.new(scenario, terrain)
	staff = Staff.new(self)
	Troops.combat = combat
	Troops.counters = counters
	Troops.plans = scenery.village_plans
	fighting = Fighting.new(self)
	add_child(fighting)
	sight = Sight.new(self)
	add_child(sight)
	balance = Balance.new(self)
	add_child(balance)

	for place in scenario["places"]:
		var l := _make_label(place["name"], 26, Color(0.12, 0.1, 0.08), Color(1, 1, 1, 0.85))
		l.set_meta("at", _km_to_world(place["at"]))
		l.add_to_group("place_labels")
	_place_labels()

	for unit in scenario["units"]:
		var c := _add_counter(unit)
		if unit["kind"] == "hq":
			hq_by_key[unit["hq_of"]] = c
			if str(unit["seat"]) != "":
				seat_hq[unit["seat"]] = c
			continue
		if not corps_labels.has(c.formation_key):
			var title: String = unit["path"][1] if str(unit["path"][1]) != "" else unit["path"][0]
			var tint := Color.html(str(scenario["sides"][unit["side"]]["colour"]))
			var cl := _make_label(title, 34, tint.lightened(0.25), Color(0, 0, 0, 0.9))
			cl.render_priority = 4
			cl.outline_render_priority = 3
			corps_labels[c.formation_key] = cl


func _km_to_world(at: Array) -> Vector2:
	return Vector2(float(at[0]) * 10.0, terrain.size.y - float(at[1]) * 10.0)


func _make_label(text: String, font_size: int, colour: Color, outline: Color) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = Look.font(600)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.font_size = font_size
	l.outline_size = 8
	l.modulate = colour
	l.outline_modulate = outline
	l.add_to_group("map_labels")
	add_child(l)
	return l


func _add_counter(unit: Dictionary) -> Counter:
	var c := Counter.new()
	add_child(c)
	c.setup(terrain, unit, scenario["sides"])
	c.uid = _next_uid
	_next_uid += 1
	combat.equip(c)
	counters.append(c)
	if _hiding() and _command_side(unit["side"]) != player_side:
		c.unseen = true                             # not shown until the player's side sees it
		c.visible = false
	return c


func _load_texture(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path)
	# Not imported yet (project run without opening the editor first).
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _place_labels() -> void:
	for l in get_tree().get_nodes_in_group("place_labels"):
		var at: Vector2 = l.get_meta("at")
		l.position = terrain.point(at.x, at.y, 0.6)


## Corps names float over the centre of their troops when zoomed out (not over cards, which name their formation).
func _place_corps_labels() -> void:
	var sums := {}
	var counts := {}
	for c in counters:
		if not c.active or (c.unseen and _hiding()):
			continue                                # a corps the player's side cannot see is not named on the map
		sums[c.formation_key] = sums.get(c.formation_key, Vector2.ZERO) + c.center
		counts[c.formation_key] = counts.get(c.formation_key, 0) + 1
	for key in corps_labels:
		corps_labels[key].visible = counts.has(key) and cam != null and cam.size >= BRIGADE_LABELS_BELOW and not Counter.as_tiles
		if counts.has(key):
			var mid: Vector2 = sums[key] / float(counts[key])
			corps_labels[key].position = terrain.point(mid.x, mid.y, 4.0)


func _build_camera() -> void:
	var start := _km_to_world([START_VIEW_KM.x, START_VIEW_KM.y])
	rig = Node3D.new()
	rig.position = terrain.point(start.x, start.y)
	rig.rotation_degrees.y = yaw_target
	add_child(rig)
	cam = Camera3D.new()
	cam.size = 110.0
	cam.fov = FOV_DEG
	rig.add_child(cam)
	cam.make_current()
	_apply_view()
	_light_the_field()


## Places the camera for the present view, tilt and zoom. cam.size is the zoom in both views:
## the height of ground, in map units, that fills the screen at the point looked at.
func _apply_view() -> void:
	var a := deg_to_rad(pitch)
	var back := Vector3(0.0, sin(a), cos(a))
	cam.rotation.x = -a
	var map_style := terrain.style == 2
	scenery.visible = not map_style
	var figures := perspective and figures_wanted and not map_style and cam.size <= FIGURES_BELOW
	var tiles := not figures and cam.size > FIGURES_BELOW
	if figures != Counter.as_figures or tiles != Counter.as_tiles:
		Counter.as_figures = figures
		Counter.as_tiles = tiles
		Counter.edge_zoom = _edge_zoom()
		for c in counters:
			c.rebuild()
		_scale_labels()
	elif Counter.edge_zoom != _edge_zoom():
		Counter.edge_zoom = _edge_zoom()
		for c in counters:
			if c.active:
				c.draw_ground()
	sun.shadow_enabled = not map_style
	if perspective:
		cam.projection = Camera3D.PROJECTION_PERSPECTIVE
		var distance := cam.size * 0.5 / tan(deg_to_rad(FOV_DEG) * 0.5)
		cam.position = back * distance
		cam.near = maxf(0.05, distance * 0.02)
		cam.far = distance + 700.0
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
		sun.directional_shadow_max_distance = clampf(distance * 3.5, 30.0, 500.0)
		env.fog_enabled = not map_style
		env.fog_mode = Environment.FOG_MODE_DEPTH
		# In the day's rain the country fades out a few kilometres beyond the point looked at.
		var thick := _weather() if weather_shown else 0.0
		env.fog_depth_begin = distance * lerpf(1.2, 0.9, thick)
		env.fog_depth_end = distance * 1.2 + lerpf(420.0, SEEN_IN_RAIN, thick)
		env.fog_depth_curve = lerpf(0.7, 1.0, thick)
		env.fog_density = lerpf(0.80, 0.92, thick)
		_place_rain(distance, thick)
	else:
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.position = back * CAM_DISTANCE
		var reach := cam.size * 2.5 + 40.0          # how far in front of and behind the point looked at is drawn
		cam.near = maxf(1.0, CAM_DISTANCE - reach)
		cam.far = CAM_DISTANCE + reach
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		sun.directional_shadow_max_distance = cam.far
		env.fog_enabled = false
		if rain != null:
			rain.emitting = false
	_keep_above()
	_lay_tiles()
	if grass != null:
		grass.follow(Vector2(rig.position.x, rig.position.z), rig.position + rig.basis * cam.position, cam.size,
			perspective and not map_style, _weather() if weather_shown else 0.0)


func _edge_zoom() -> float:
	return pow(EDGE_STEP, roundf(log(cam.size) / log(EDGE_STEP)))


## Tells the cards where the viewer stands and how large they are to be.
func _face_tiles() -> void:
	Counter.tile_side = cam.size * TILE_SHARE
	Counter.eye = rig.transform * cam.transform
	Counter.eye_flat = not perspective
	Counter.eye_far = maxf(0.1, cam.position.length())


## Where a unit's card lies on the screen (without the strip and the staff below it).
func _card_rect(c: Counter) -> Rect2:
	var mid: Vector3 = c.card_at()
	if perspective and (mid - Counter.eye.origin).dot(-Counter.eye.basis.z) <= 0.05:
		return Rect2(-1.0e6, -1.0e6, 0.0, 0.0)      # behind the viewer
	var at := cam.unproject_position(mid)
	var tall := at.distance_to(cam.unproject_position(mid + Counter.eye.basis.y * c.card_side))
	return Rect2(at - Vector2(tall, tall) * 0.5, Vector2(tall, tall))


## Cards of one side that would lie on one another on the screen are gathered into a stack: the
## strongest (or the unit picked) on top, the rest counted on its corner tab.
func _stack_tiles() -> void:
	var order: Array = []
	for c in counters:
		c.stack_top = null
		c.stack = []
		if c.active and c.visible:
			order.append(c)
	order.sort_custom(func(a, b):
		if a.selected != b.selected:
			return a.selected
		if (a.kind == "hq") != (b.kind == "hq"):
			return b.kind == "hq"
		if a.men != b.men:
			return a.men > b.men
		return a.uid < b.uid)
	var tops: Array = []                            # [counter, side, middle of its card on the screen, size]
	for c in order:
		var side := _command_side(c.info["side"])
		var r := _card_rect(c)
		if r.size.x <= 0.0:
			continue
		var at := r.get_center()
		var under: Counter = null
		for t in tops:
			var reach: float = (r.size.x + t[3]) * 0.5 * TILE_STACKS_WITHIN
			if t[1] == side and absf(at.x - t[2].x) < reach and absf(at.y - t[2].y) < reach:
				under = t[0]
				break
		if under == null:
			tops.append([c, side, at, r.size.x])
		else:
			c.stack_top = under
			under.stack.append(c)


## Sizes, turns, stacks and redraws the cards (after the view, the troops or their state changed).
func _lay_tiles() -> void:
	if not is_inside_tree() or not cam.is_inside_tree():
		return
	_face_tiles()
	_stack_tiles()
	for c in counters:
		c.refresh_tile()


## The unit at a point of the map: the smallest footprint where they overlap.
func _counter_at(p: Vector2, seen_only: bool) -> Counter:
	var hit: Counter = null
	for c in counters:
		if not c.active or (seen_only and not c.visible) or not c.contains(p):
			continue
		if hit == null or c.area < hit.area:
			hit = c
	return hit


## The unit at a point of the screen: the card there, the nearest to the viewer where cards overlap;
## failing that, the unit on the ground there.
func _unit_at(screen: Vector2) -> Counter:
	var hit: Counter = null
	var best := INF
	for c in counters:
		if not c.active or not c.visible or c.stack_top != null:
			continue
		var r := _card_rect(c)
		r.size.y *= 1.0 + Counter.STRIP               # the strip of signs belongs to the card
		if r.size.x > 0.0 and r.has_point(screen):
			var off: float = (c.card_at() - Counter.eye.origin).dot(-Counter.eye.basis.z)
			if off < best:
				hit = c
				best = off
	return hit if hit != null else _counter_at(_ground(screen), true)


func _next_in_stack(top: Counter) -> Counter:
	var all: Array = [top] + top.stack
	all.sort_custom(func(a, b): return a.uid < b.uid)
	return all[(all.find(top) + 1) % all.size()]


## The 3D camera never goes under the ground it is looking across.
func _keep_above() -> void:
	if not perspective or cam == null:
		return
	var at := rig.position + rig.basis * cam.position
	var floor_y := terrain.y_at(clampf(at.x, 0.0, terrain.size.x), clampf(at.z, 0.0, terrain.size.y)) + 0.3
	if at.x >= 0.0 and at.x <= terrain.size.x and at.z >= 0.0 and at.z <= terrain.size.y and at.y < floor_y:
		cam.position.y += floor_y - at.y


## The sun stands where it stood at this hour on 3 July at Königgrätz (clock time taken as sun
## time). The day itself was overcast, with rain and mist in the morning: the weather is not shown.
func _light_the_field() -> void:
	var hour_angle := deg_to_rad((game_seconds / 3600.0 - 12.0) * 15.0)
	var lat := deg_to_rad(LATITUDE)
	var dec := deg_to_rad(DECLINATION)
	var up := sin(lat) * sin(dec) + cos(lat) * cos(dec) * cos(hour_angle)
	var east := -cos(dec) * sin(hour_angle)
	var north := cos(lat) * sin(dec) - sin(lat) * cos(dec) * cos(hour_angle)
	var to_sun := Vector3(east, maxf(up, 0.14), -north).normalized()      # never quite down, so the field stays lit
	sun.basis = Basis.looking_at(-to_sun, Vector3.UP)
	var low := clampf(1.0 - to_sun.y / 0.5, 0.0, 1.0)                     # warmer and weaker near the horizon
	sun.light_color = Color(1.0, 0.94, 0.82).lerp(Color(1.0, 0.76, 0.50), low)
	sun.light_energy = lerpf(0.88, 0.74, low)
	# Under the rain clouds: a grey sky, flat light, faint shadows.
	var grey := _weather() if weather_shown else 0.0
	Troops.hang = grey
	sun.light_color = sun.light_color.lerp(Color(0.86, 0.88, 0.90), grey)
	sun.light_energy *= lerpf(1.0, 0.45, grey)
	sun.shadow_opacity = lerpf(1.0, 0.3, grey)
	env.ambient_light_color = Color(0.86, 0.92, 1.0).lerp(Color(0.80, 0.82, 0.84), grey)
	env.ambient_light_energy = lerpf(0.28, 0.46, grey) * light_gain
	sun.light_energy *= light_gain
	var haze := Color(0.74, 0.79, 0.82).lerp(Color(0.56, 0.59, 0.61), grey)
	sky_mat.sky_top_color = Color(0.36, 0.50, 0.70).lerp(Color(0.40, 0.43, 0.47), grey)
	sky_mat.sky_horizon_color = haze
	sky_mat.ground_horizon_color = haze
	sky_mat.ground_bottom_color = Color(0.62, 0.68, 0.70).lerp(haze, grey)
	env.fog_light_color = haze
	if terrain != null and terrain.material != null:
		terrain.material.set_shader_parameter("wet", grey)
		terrain.material.set_shader_parameter("haze", haze)


## How much of the day's weather hangs over the field at this hour, 0 fair to 1 rain and thick
## air. A drizzle from dawn that "lasted until late in the afternoon" (Hozier); the hours it
## thinned over are a guess (README, placeholders).
func _weather() -> float:
	var hour := game_seconds / 3600.0
	return clampf((RAIN_ENDS - hour) / RAIN_THINS_OVER, 0.0, 1.0)


## The rain falls in front of the eye, wherever the camera stands.
func _place_rain(distance: float, thick: float) -> void:
	if rain == null:
		rain = GPUParticles3D.new()
		rain.amount = 900
		rain.lifetime = 0.7
		rain.local_coords = true
		rain.visibility_aabb = AABB(Vector3(-2, -2, -2), Vector3(4, 4, 4))
		var fall := ParticleProcessMaterial.new()
		fall.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		fall.emission_box_extents = Vector3(0.16, 0.10, 0.10)
		fall.spread = 2.0
		fall.initial_velocity_min = 0.22
		fall.initial_velocity_max = 0.28
		fall.gravity = Vector3.ZERO
		rain.process_material = fall
		var drop := QuadMesh.new()
		drop.size = Vector2(0.0003, 0.005)
		var wet := StandardMaterial3D.new()
		wet.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		wet.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		wet.albedo_color = Color(0.88, 0.90, 0.93, 0.20)
		wet.cull_mode = BaseMaterial3D.CULL_DISABLED
		rain.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY
		drop.material = wet
		rain.draw_pass_1 = drop
		cam.add_child(rain)
	# from high above the field single drops would be streaks a kilometre long: let them go
	var close := clampf(1.0 - (cam.size - 14.0) / 30.0, 0.0, 1.0)
	rain.emitting = thick * close > 0.05 and terrain.style != 2
	rain.amount_ratio = clampf(thick * close, 0.05, 1.0)
	rain.position = Vector3(0.0, 0.04 * distance, -0.22 * distance)
	rain.scale = Vector3.ONE * distance
	# down in the world and slanted a little on the wind, whichever way the camera is tilted
	var slant := (Vector3.DOWN + Troops.wind * RAIN_SLANT).normalized()
	(rain.process_material as ParticleProcessMaterial).direction = cam.global_transform.basis.inverse() * slant


func _build_hud() -> void:
	ui_layer = CanvasLayer.new()
	add_child(ui_layer)
	# The text block of the earlier builds. The panels (scripts/hud.gd) show all of it now; the
	# label is kept, out of sight, because the tests read it.
	var panel := PanelContainer.new()
	panel.position = Vector2(12, 12)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.visible = false
	ui_layer.add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 10)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(margin)
	hud = Label.new()
	hud.add_theme_font_size_override("font_size", 17)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(hud)


func _process(delta: float) -> void:
	if panels != null:
		panels.tick(delta)
	dispatches.tick(delta)
	var move := Vector3.ZERO
	var typing := order_text != null and order_text.has_focus()
	if typing:
		pass                                        # the keys are going into the order
	elif Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		move.z -= 1.0
	if not typing and (Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)):
		move.z += 1.0
	if not typing and (Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)):
		move.x -= 1.0
	if not typing and (Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)):
		move.x += 1.0
	if move != Vector3.ZERO:
		dispatches.stop()
		rig.position += rig.basis * move.normalized() * cam.size * 0.9 * delta
		_clamp_rig()
	var tilt := 0.0
	if not typing and Input.is_physical_key_pressed(KEY_PAGEUP):
		tilt += 1.0
	if not typing and Input.is_physical_key_pressed(KEY_PAGEDOWN):
		tilt -= 1.0
	if tilt != 0.0:
		pitch = clampf(pitch + tilt * 40.0 * delta, PITCH_MIN, PITCH_MAX)
		_apply_view()
	var yaw_was := rig.rotation_degrees.y
	rig.rotation_degrees.y = lerpf(rig.rotation_degrees.y, yaw_target, minf(1.0, delta * 8.0))
	tiles_due -= delta
	if absf(rig.rotation_degrees.y - yaw_was) > 0.01 or tiles_due <= 0.0:
		tiles_due = 0.5                             # troops on the move join and leave stacks
		_lay_tiles()
	if battle_over:
		return
	# Under the limited and no-pause rules the clock runs, at its true rate, while an order is written.
	var writing: bool = battle_on and pause_rule != "free" and order_panel.visible
	if paused and not writing:
		return
	var dt: float = delta * (1.0 if writing else TIME_RATES[rate_index])
	game_seconds += dt
	for c in counters:
		if c.active:
			c.advance(dt)
	_tick_command(dt)
	_contact_clock += dt
	if _contact_clock >= 20.0:
		_contact_clock = 0.0
		if history != null:
			history.tick()
		_check_contacts()
		_tick_missions()
	_pulse_clock += dt
	while _pulse_clock >= Combat.PULSE_MIN * 60.0:
		_pulse_clock -= Combat.PULSE_MIN * 60.0
		combat.resolve(counters)
		balance.note_pulse()
		_collect_combat_reports()
		_refresh_sight()
	if battle_on and game_seconds >= end_seconds:
		end_battle("Evening: the fighting dies down at %s." % _clock(end_seconds))
		return
	_label_timer += delta
	if _label_timer > 0.5:
		_label_timer = 0.0
		_place_corps_labels()
	var minute := int(game_seconds / 60.0)
	if minute != _hud_minute:
		_hud_minute = minute
		_light_the_field()
		_update_hud()


func _clamp_rig() -> void:
	rig.position.x = clampf(rig.position.x, 0.0, terrain.size.x)
	rig.position.z = clampf(rig.position.z, 0.0, terrain.size.y)
	rig.position.y = terrain.y_at(rig.position.x, rig.position.z)       # the view turns about a point on the ground
	if perspective:
		_apply_view()
	else:
		_lay_tiles()


func _unhandled_input(event: InputEvent) -> void:
	if ui != null and ui.blocking():
		return
	if event is InputEventMouseButton:
		_on_mouse_button(event)
	elif event is InputEventMouseMotion:
		_on_mouse_motion(event)
	elif event is InputEventKey and event.pressed and not event.echo:
		_on_key(event.physical_keycode)


func _on_mouse_button(event: InputEventMouseButton) -> void:
	dispatches.stop()                               # a hand on the map ends a move to a dispatch
	match event.button_index:
		MOUSE_BUTTON_WHEEL_UP:
			if event.pressed:
				_zoom(0.9)
		MOUSE_BUTTON_WHEEL_DOWN:
			if event.pressed:
				_zoom(1.0 / 0.9)
		MOUSE_BUTTON_MIDDLE:
			drag = "orbit" if event.pressed else ""
		MOUSE_BUTTON_RIGHT:
			if event.pressed:
				drag = "pan"
				right_travel = 0.0
			else:
				drag = ""
				# A right click without dragging is a march order.
				if right_travel < 6.0 and (selected != null or order_panel.visible):
					_right_click(event.position, event.shift_pressed)
		MOUSE_BUTTON_LEFT:
			if event.pressed:
				_press(event.position)
			else:
				drag = ""


## The whole selected formation marches, keeping its present arrangement.
func _order_march(target: Vector2, attack: bool) -> void:
	for c in group:
		if c.morale_state >= Combat.RETREATING:
			continue
		if combat.reactions != null:
			combat.reactions.note_order([c], "attack" if attack else "advance", 5)
		c.stance = "attack" if attack else "advance"
		c.blocked = false
		var t := target + (c.center - selected.center)
		t.x = clampf(t.x, 0.0, terrain.size.x)
		t.y = clampf(t.y, 0.0, terrain.size.y)
		c.order_march(t)
	_update_hud()


func _press(screen: Vector2) -> void:
	var p := _ground(screen)
	var hit := _unit_at(screen)
	if order_panel.visible:
		_insert_from_map(p, hit)                    # clicking the map fills in a name
		return
	if selected != null and umpire_mode:
		var hs: Dictionary = selected.handles()
		for key in hs:
			if p.distance_to(hs[key]) <= selected.handle_size * 2.0:
				drag = key
				return
	if hit != null and hit == selected and not hit.stack.is_empty():
		hit = _next_in_stack(hit)
	_select(hit)
	if hit != null and umpire_mode:
		drag = "move"
		drag_offset = hit.center - p


func _on_mouse_motion(event: InputEventMouseMotion) -> void:
	if drag == "":
		var under := _unit_at(event.position)
		panels.show_tag(under, event.position)
		if sight.cut_on:
			sight.aim(_ground(event.position), under)
		return
	if drag == "pan":
		right_travel += event.relative.length()
		var per_pixel := cam.size / get_viewport().get_visible_rect().size.y
		var d := Vector3(-event.relative.x, 0.0, -event.relative.y / maxf(sin(deg_to_rad(pitch)), 0.3))
		rig.position += rig.basis * d * per_pixel
		_clamp_rig()
		return
	if drag == "orbit":
		yaw_target -= event.relative.x * 0.3
		rig.rotation_degrees.y = yaw_target
		_lay_tiles()
		pitch = clampf(pitch + event.relative.y * 0.2, PITCH_MIN, PITCH_MAX)
		_apply_view()
		return
	if selected == null:
		return
	var p := _ground(event.position)
	match drag:
		"move":
			selected.center = p + drag_offset
			selected.center.x = clampf(selected.center.x, 0.0, terrain.size.x)
			selected.center.y = clampf(selected.center.y, 0.0, terrain.size.y)
			selected.rebuild()
		"frontage":
			selected.set_frontage(absf(selected.to_uv(p).x) * 2.0, elastic)
		"depth":
			selected.set_depth(absf(selected.to_uv(p).y) * 2.0, elastic)
		"rotate":
			var d := p - selected.center
			if d.length() > 0.2:
				selected.bearing = fposmod(rad_to_deg(atan2(d.x, -d.y)), 360.0)
				selected.rebuild()
	_update_hud()


func _on_key(key: Key) -> void:
	match key:
		KEY_Q:
			yaw_target -= 45.0
		KEY_E:
			yaw_target += 45.0
		KEY_L:
			elastic = not elastic
		KEY_C:
			perspective = not perspective
			pitch = PITCH_3D if perspective else PITCH_DEG
			_zoom(1.0)
		KEY_M:
			terrain.set_style(terrain.style + 1)
			_apply_view()
			for c in counters:
				c.rebuild()
		KEY_G:
			figures_wanted = not figures_wanted
			_apply_view()
		KEY_Z:
			sight.toggle_shade()
		KEY_X:
			sight.toggle_cut()
		KEY_J:
			fighting.shown = not fighting.shown
		KEY_N:
			balance.shown = not balance.shown
		KEY_K:
			weather_shown = not weather_shown
			_light_the_field()
			_apply_view()
		KEY_V:
			exaggeration_index = (exaggeration_index + 1) % EXAGGERATIONS.size()
			terrain.exaggeration = EXAGGERATIONS[exaggeration_index]
			terrain.rebuild()
			scenery.rebuild()
			grass.set_exaggeration()
			for c in counters:
				if c.troops != null:
					c.troops.set_exaggeration()
			_clamp_rig()
			_place_labels()
			_place_corps_labels()
			for c in counters:
				c.rebuild()
		KEY_1:
			if umpire_mode:
				for c in group:
					c.set_shape(8.0)             # line
		KEY_2:
			if umpire_mode:
				for c in group:
					c.set_shape(2.0)             # deployed in depth
		KEY_3:
			if umpire_mode:
				for c in group:
					c.set_shape(0.35)            # march column
		KEY_TAB:
			if selected != null:
				# Step up the chain of command, skipping levels that do not exist here.
				var before := _group_prefix() if scope > 0 else []
				for i in selected.path.size() + 1:
					scope = (scope + 1) % (selected.path.size() + 1)
					if scope == 0 or _group_prefix() != before:
						break
				_close_order_panel()
				_refresh_group()
		KEY_U:
			if not battle_on:                       # moving counters by hand is for the test table, not a battle
				umpire_mode = not umpire_mode
				_close_order_panel()
		KEY_T:
			true_view = not true_view
			_refresh_sight()
		KEY_P:
			if not battle_on:
				player_side = "austria" if player_side == "prussia" else "prussia"
				_close_order_panel()
				_say("You now command from %s." % seat_hq[player_side].info["name"])
		KEY_B:
			if not battle_on or (selected != null and commands(selected)):
				_toggle_breakdown()
		KEY_F1:
			ui.toggle_help()
		KEY_I:
			if battle_on:
				ui.board.toggle()
		KEY_F2:
			panels.toggle_all()
		KEY_F10:
			if battle_over:
				ui.show_result()
			elif battle_on:
				ui.ask_end()
		KEY_R:
			if not umpire_mode:
				_recall_courier()
		KEY_O, KEY_ENTER, KEY_KP_ENTER:
			if not umpire_mode:
				_open_order_panel("")
		KEY_SPACE:
			if battle_over:
				pass
			elif battle_on and pause_rule == "none":
				_say("There is no stopping the clock in this battle.")
			else:
				paused = not paused
		KEY_BRACKETRIGHT, KEY_EQUAL:
			rate_index = mini(rate_index + 1, TIME_RATES.size() - 1)
		KEY_BRACKETLEFT, KEY_MINUS:
			rate_index = maxi(rate_index - 1, 0)
		KEY_H:
			if umpire_mode:
				for c in group:
					c.halt()
		KEY_ESCAPE:
			if ui.board.is_open():
				ui.board.close()
				return
			_close_order_panel()
			_select(null)
	_update_hud()


func _select(c: Counter, keep_scope: bool = false) -> void:
	if selected == c:
		return
	if selected != null:
		selected.selected = false
	selected = c
	if not keep_scope:
		scope = 0
	if c != null:
		c.selected = true
		c.handle_size = cam.size * 0.007
	_refresh_group()
	_lay_tiles()
	sight.picked()
	_update_hud()


## The chain of command shared by everything in the current scope, army first.
func _group_prefix() -> Array:
	var p: Array = selected.path.slice(0, selected.path.size() - scope + 1)
	while p.size() > 1 and str(p.back()) == "":
		p.pop_back()
	return p


func _under(c: Counter, prefix: Array) -> bool:
	return c.path.size() >= prefix.size() and c.path.slice(0, prefix.size()) == prefix


## Work out which counters the current scope covers and repaint those that changed.
func _refresh_group() -> void:
	var old := group
	group = []
	if selected != null:
		if scope == 0:
			group.append(selected)
		else:
			var prefix := _group_prefix()
			for c in counters:
				if c.active and _under(c, prefix):
					group.append(c)
	for c in old:
		if is_instance_valid(c):
			c.in_group = false
	for c in group:
		c.in_group = true
	for c in old:
		if is_instance_valid(c):
			c.rebuild()
	for c in group:
		if not old.has(c):
			c.rebuild()


func _scope_name() -> String:
	if selected == null or scope == 0:
		return "this unit only"
	var names := PackedStringArray()
	for part in _group_prefix():
		if str(part) != "":
			names.append(str(part))
	return "%s (%d units)" % [" / ".join(names), group.size()]


## B on a brigade deploys its battalions; B on a battalion re-forms the brigade.
func _toggle_breakdown() -> void:
	if selected == null:
		return
	if selected.parent_counter != null:
		_regroup(selected.parent_counter)
	elif selected.info.get("battalions", []).size() > 0:
		_break_down(selected)


func _break_down(brigade: Counter, quiet: bool = false) -> void:
	var names: Array = brigade.info["battalions"]
	var foot: Array = brigade.info["battalion_footprint_m"]
	var n := names.size()
	var front_row := int(ceil(n / 2.0))
	# The scenario gives each battalion its place (metres right and forward of the brigade's
	# centre); they stretch with the brigade if the player has reshaped it.
	var layout: Array = brigade.info.get("battalion_layout", [])
	var stretch_u: float = brigade.frontage * 100.0 / maxf(1.0, float(brigade.info["frontage_m"]))
	var stretch_v: float = brigade.depth * 100.0 / maxf(1.0, float(brigade.info["depth_m"]))
	var first: Counter = null
	for i in n:
		var u := 0.0
		var v := 0.0
		if layout.size() == n:
			var place: Array = layout[i]
			u = float(place[0]) / 100.0 * stretch_u
			v = float(place[1]) / 100.0 * stretch_v
		else:
			var in_front := i < front_row
			var row_count := front_row if in_front else n - front_row
			var index := i if in_front else i - front_row
			var spacing := maxf(brigade.frontage / row_count, float(foot[0]) / 100.0 * 1.15)
			u = (index - (row_count - 1) / 2.0) * spacing
			v = brigade.depth * (0.25 if in_front else -0.25)
		# Each battalion fights with its own regiment's rating where the scenario has one.
		# The brigade's battery, if it has one, goes with the first battalion.
		var own: Array = brigade.info.get("battalion_ratings", [])
		var unit := {
			"side": brigade.info["side"], "kind": "infantry", "echelon": "II", "name": names[i],
			"type": "Infantry battalion", "commander": brigade.info["commander"], "composition": "",
			"men": brigade.men / n, "battalion_count": 1, "squadrons": 0,
			"guns": brigade.guns if i == 0 else 0,
			"path": brigade.path + [brigade.info["name"]],
			"bearing": brigade.bearing, "frontage_m": foot[0], "depth_m": foot[1],
			"rating": own[i] if own.size() == n else brigade.rating,
			"gun_rating": brigade.gun_rating,
		}
		var c := _add_counter(unit)
		c.center = brigade.from_uv(u, v)
		c.men_start = maxi(1, brigade.men_start / n)
		c.morale_state = brigade.morale_state
		c.disordered = brigade.disordered
		c.fatigue = brigade.fatigue
		c.rounds = brigade.rounds
		c.reserve_rounds = brigade.reserve_rounds
		c.shells = brigade.shells
		c.reserve_shells = brigade.reserve_shells
		c.gun_damage = brigade.gun_damage if i == 0 else 0.0
		c.parent_counter = brigade
		c.rebuild()
		brigade.sub_counters.append(c)
		if first == null:
			first = c
	brigade.halt()
	brigade.active = false
	brigade.visible = false
	if quiet and selected != brigade:
		_scale_labels()
		return                              # deployed by its commander, not by the player
	_select(first)
	scope = 1                           # orders go to the whole brigade until Tab changes it
	_refresh_group()
	_scale_labels()
	_update_hud()


func _regroup(brigade: Counter) -> void:
	var mid := Vector2.ZERO
	var facing := brigade.bearing
	brigade.men = 0
	brigade.guns = 0
	brigade.fatigue = 0.0
	brigade.rounds = 0.0
	brigade.reserve_rounds = 0.0
	brigade.morale_state = Combat.STEADY
	brigade.disordered = false
	brigade.broken = false
	brigade.break_tested = false
	for c in brigade.sub_counters:
		mid += c.center
		facing = c.bearing
		brigade.men += c.men
		brigade.guns += c.guns
		brigade.guns_taken += c.guns_taken
		brigade.fatigue = maxf(brigade.fatigue, c.fatigue)
		brigade.rounds += c.rounds * c.men
		brigade.reserve_rounds += c.reserve_rounds * c.men
		if c.guns > 0:
			brigade.shells = c.shells
			brigade.reserve_shells = c.reserve_shells
			brigade.gun_damage = c.gun_damage
		brigade.missing += c.missing
		brigade.prisoners += c.prisoners
		brigade.morale_state = maxi(brigade.morale_state, c.morale_state)
		brigade.disordered = brigade.disordered or c.disordered
	brigade.rounds /= float(maxi(1, brigade.men))       # what is left in the pouches, shared out
	brigade.reserve_rounds /= float(maxi(1, brigade.men))
	if brigade.morale_state >= Combat.RETREATING:
		brigade.morale_state = Combat.SHAKEN        # re-formed under its officers
	mid /= float(brigade.sub_counters.size())
	_select(null)
	for c in brigade.sub_counters:
		counters.erase(c)
		c.queue_free()
	brigade.sub_counters.clear()
	brigade.center = mid
	brigade.bearing = facing
	brigade.active = true
	brigade.visible = true
	brigade.rebuild()
	_select(brigade)


func _zoom(factor: float) -> void:
	cam.size = clampf(cam.size * factor, ZOOM_MIN_3D if perspective else ZOOM_MIN, ZOOM_MAX)
	_apply_view()
	_scale_labels()
	if selected != null:
		selected.handle_size = cam.size * 0.007
		selected.rebuild()


## Keep labels a constant size on screen and hide the ones too detailed for this zoom.
func _scale_labels() -> void:
	for l in get_tree().get_nodes_in_group("map_labels"):
		l.pixel_size = cam.size * LABEL_SCALE
	_place_corps_labels()
	for l in get_tree().get_nodes_in_group("place_labels"):
		l.visible = cam.size < 200.0
	for cr in couriers:
		cr["node"].scale = Vector3.ONE * cam.size * 0.012
	if marker_node != null:
		marker_node.scale = Vector3.ONE * cam.size * 0.012


## Screen position to ground position (world x, z), following the relief.
func _ground(screen: Vector2) -> Vector2:
	return terrain.ray_hit(cam.project_ray_origin(screen), cam.project_ray_normal(screen))


func _clock(seconds: float) -> String:
	var t := int(seconds)
	return "%02d:%02d" % [(t / 3600) % 24, (t / 60) % 60]


## What a unit that is not on the move is doing.
func _action_words(c: Counter) -> String:
	if c.in_melee:
		return "hand to hand"
	if c.firing:
		return "firing"
	return "under fire" if c.lost_pulse > 0 else "halted"


## What the tag at the pointer says under a unit's name: its state in words, as the player would be told
## it. Numbers only in the true view. Of the enemy only what can be seen: moving, fighting, halted.
func _state_words(c: Counter) -> String:
	if c.kind == "hq":
		return ""
	var doing := _action_words(c)
	if c.has_order and not c.blocked and not c.in_melee:
		doing = "on the move" + (", under fire" if doing == "under fire" else "")
	var own := _command_side(c.info["side"]) == player_side
	var words := doing.capitalize() if not own else "%s, %s" % [Combat.STATE_NAMES[c.morale_state], doing]
	if own and c.disordered:
		words += ", disordered"
	if true_view:
		words += "  (%s)" % (("%d guns" % c.guns) if c.kind == "artillery" else ("%s men" % num(c.men)))
	return words


## Whether the player knows who a unit is and how it stands: his own troops always, the enemy
## only in the true view or on the test table. Otherwise the enemy is known by sight alone.
func _known(c: Counter) -> bool:
	return _command_side(c.info["side"]) == player_side or true_view or umpire_mode or not _hiding()


## The two numbers along the bottom of a unit's card: its strength, in hundreds of men (for
## guns, the number of guns), and its morale rating out of ten from the unit stats workbook.
## Of the enemy the player is told only a round strength, as on the selection card.
func _tile_numbers(c: Counter) -> String:
	if c.kind == "hq":
		return ""
	var known := _known(c)
	var strength := c.guns if c.kind == "artillery" else int(ceil(c.men / 100.0))
	if not known:
		strength = maxi(1, int(round(c.guns / 4.0))) * 4 if c.kind == "artillery" else int(_rough(c.men) / 100.0)
		return "%d-?" % strength
	var book: Dictionary = c.gun_rating if c.kind == "artillery" and not c.gun_rating.is_empty() else c.rating
	return "%d-%d" % [strength, int(round(float(book.get("morale", 0))))]


func _update_hud() -> void:
	for c in counters:
		var numbers := _tile_numbers(c)
		var named := _known(c)
		if numbers != c.tile_numbers or named != c.tile_named:
			c.tile_numbers = numbers
			c.tile_named = named
			c.refresh_tile()
	var lines := PackedStringArray()
	lines.append(scenario["title"])
	var state := "PAUSED (Space to run)" if paused else "running x%d" % int(TIME_RATES[rate_index])
	if battle_over:
		state = "THE BATTLE IS OVER (F10: the result)"
	elif battle_on and pause_rule != "free" and order_panel != null and order_panel.visible:
		state = "the clock runs while you write"
	lines.append("%s   %s   You are %s%s%s" % [
		_clock(game_seconds), state, seat_hq[player_side].info["commander"],
		"   TRUE VIEW" if true_view else "",
		"   UMPIRE MODE: moving counters directly" if umpire_mode else ""])
	lines.append("")
	if selected == null:
		lines.append("Click a counter to select it.")
	elif true_view or umpire_mode:
		_hud_detail(lines)
	else:
		_hud_brief(lines)
	lines.append("")
	lines.append("O: write an order   Space: run / pause   [ ]: slower / faster   C: 3D view / map table   M: %s   F1: all keys" % Terrain.STYLE_NAMES[terrain.style])
	hud.text = "\n".join(lines)
	if ui != null:
		ui.show_reports()
	if panels != null:
		panels.refresh()


## What the selection card shows of the selected formation: the same knowledge as _hud_brief,
## in pieces the card can lay out. In the true view the umpire's lines follow as text.
func selection_view() -> Dictionary:
	var v := {"title": "", "mark": "", "chain": "", "commander": "", "men": -1, "men_start": 0, "strength": "",
		"chips": [], "lines": PackedStringArray(), "levels": [], "can_order": false, "can_split": "",
		"alert": "", "own": false, "to": "", "detail": PackedStringArray()}
	if selected == null:
		return v
	var u: Dictionary = selected.info
	var own := _command_side(u["side"]) == player_side
	v["own"] = own
	if not own and not (true_view or umpire_mode):
		var lines := PackedStringArray()
		_hud_brief(lines)
		v["title"] = lines[0].trim_suffix(".")
		lines.remove_at(0)
		if selected.kind != "hq":
			lines.append_array(sight.ground_words(selected))
		v["lines"] = lines
		return v
	v["title"] = str(u["name"])
	v["mark"] = str(u["echelon"])
	var chain := PackedStringArray()
	for part in selected.path:
		if str(part) != "":
			chain.append(str(part))
	v["chain"] = " / ".join(chain)
	v["commander"] = str(u["commander"])
	if selected.kind != "hq":
		v["men"] = selected.men
		v["men_start"] = selected.men_start
		v["strength"] = "%s of %s men" % [num(selected.men), num(selected.men_start)]
		if selected.guns > 0:
			v["strength"] += ", %d guns" % selected.guns
		var chips: Array = []
		chips.append([Combat.STATE_NAMES[selected.morale_state], ["good", "warn", "bad", "bad"][selected.morale_state]])
		if selected.disordered:
			chips.append(["Disordered", "warn"])
		var tired: int = combat.fatigue_state(selected)
		chips.append([Combat.FATIGUE_NAMES[tired], ["good", "warn", "bad"][tired]])
		var ammo: int = combat.ammo_of(selected)
		chips.append([["Ammunition full", "Ammunition low", "Out of ammunition"][ammo], ["good", "warn", "bad"][ammo]])
		if combat.brigade_of(selected).broken:
			chips.append(["Brigade broken", "bad"])
		v["chips"] = chips
		var doing := "Halted"
		if selected.in_melee:
			doing = "Fighting hand to hand"
		elif selected.firing:
			doing = "In action, firing"
		elif selected.has_order:
			doing = "Marching, %.1f km to go" % (selected.distance_to_go() / 10.0)
		v["lines"].append("%s near %s." % [doing, parser.near_name(selected.center)])
		v["lines"].append_array(sight.ground_words(selected))
		if _known(selected):
			v["lines"].append("Sees %d of the %d enemy units your side has in sight." % [maxi(0, selected.sees_count), sight.foes_of(selected).size()]
				if own else "Sees %d units of the other side." % maxi(0, selected.sees_count))
	if true_view or umpire_mode:
		var all := PackedStringArray()
		_hud_detail(all)
		for i in range(3 if v["commander"] != "" else 2, all.size()):
			v["detail"].append(all[i].strip_edges())
		if not own:
			return v
	if not commands(selected):
		v["lines"].append("Not under your command.")
		return v
	if umpire_mode:
		return v
	v["levels"] = scope_levels()
	var r := _recipient()
	if scope > 0 and r.has("to") and not r.has("unit"):
		_formation_card(v, r)
	if r["key"] == seat_hq[player_side].info["hq_of"]:
		v["lines"].append("This is your own command. Choose one of its formations to write it an order."
			if str(v["commander"]).find("none of its own") < 0 else "Write to its divisions or brigades, each in turn.")
		return v
	var cmd: Dictionary = r["to"]
	var band: Array = command.comfort_band(cmd)
	v["to"] = "To %s. Comfortable with freedom %d to %d.%s" % [cmd["name"], band[0], band[1],
		"" if cmd["traits"].is_empty() else "  " + ", ".join(PackedStringArray(cmd["traits"])) + "."]
	v["can_order"] = not battle_over
	if selected.parent_counter != null:
		v["can_split"] = "Re-form the brigade (B)"
	elif selected.info.get("battalions", []).size() > 0 and scope == 0:
		v["can_split"] = "Show its battalions (B)"
	if queries.has(r["key"]):
		v["alert"] = "He is waiting for your answer. %s" % queries[r["key"]]["question"]
	return v


## A whole formation is selected: the card speaks of all of it, not of the one unit clicked.
func _formation_card(v: Dictionary, r: Dictionary) -> void:
	var prefix: Array = r["prefix"]
	var names := PackedStringArray()
	for part in prefix:
		if str(part) != "":
			names.append(str(part))
	v["title"] = short_name(names[names.size() - 1])
	v["chain"] = " / ".join(names.slice(0, names.size() - 1))
	var hq: Counter = hq_by_key.get(str(r["key"]), null)
	var own_head: bool = hq != null and str(r["key"]) == "|".join(PackedStringArray(names))
	v["mark"] = str(hq.info["echelon"]) if own_head else ""
	v["commander"] = str(r["to"]["name"]) if own_head else "none of its own; it is under %s" % r["to"]["name"]
	names.remove_at(names.size() - 1)
	var men := 0
	var start := 0
	var guns := 0
	var bodies := 0
	var shaken := 0
	var broken := 0
	var engaged := 0
	var marching := 0
	for c in group:
		if c.kind == "hq":
			continue
		bodies += 1
		men += c.men
		start += c.men_start
		guns += c.guns
		if c.morale_state >= Combat.RETREATING:
			broken += 1
		elif c.morale_state == Combat.RETREATING - 1:
			shaken += 1
		if c.firing or c.in_melee:
			engaged += 1
		elif c.has_order:
			marching += 1
	v["men"] = men
	v["men_start"] = start
	v["strength"] = "%s of %s men" % [num(men), num(start)]
	if guns > 0:
		v["strength"] += ", %d guns" % guns
	var chips: Array = []
	if broken > 0:
		chips.append(["%d of %d broken" % [broken, bodies], "bad"])
	if shaken > 0:
		chips.append(["%d shaken" % shaken, "warn"])
	if broken == 0 and shaken == 0:
		chips.append(["All steady", "good"])
	if engaged > 0:
		chips.append(["%d in action" % engaged, "warn"])
	if marching > 0:
		chips.append(["%d on the march" % marching, ""])
	if engaged == 0 and marching == 0:
		chips.append(["Halted", ""])
	v["chips"] = chips
	v["lines"] = PackedStringArray(["%d bodies of troops about %s." % [bodies, parser.near_name(group_centre())]])
	v["detail"] = PackedStringArray()
	v["can_split"] = ""


## The levels of the chain of command an order to the selection can be addressed to, lowest
## first: what Tab steps through, as buttons. [{"scope", "label"}]
func scope_levels() -> Array:
	var out: Array = []
	if selected == null:
		return out
	var short := str(selected.info["name"])
	out.append({"scope": 0, "label": short})
	var keep := scope
	var before: Array = []
	var own_key := str(seat_hq[player_side].info["hq_of"])
	for sc in range(1, selected.path.size() + 1):
		scope = sc
		var prefix := _group_prefix()
		if prefix == before:
			continue
		before = prefix
		if not _commands_prefix(prefix, str(selected.info["side"])):
			continue
		if str(_recipient_prefix(prefix, selected.info["side"])["key"]) == own_key:
			continue
		out.append({"scope": sc, "label": short_name(str(prefix.back()))})
	scope = keep
	if selected.kind == "hq":
		out.remove_at(0)                            # a headquarters stands for its formation
	return out


func set_scope(to: int) -> void:
	if selected == null or to == scope:
		return
	scope = to
	_close_order_panel()
	_refresh_group()
	_update_hud()


## "II Corps (Schmidt)" is "II Corps" where there is little room.
static func short_name(full: String) -> String:
	var at := full.find(" (")
	return full if at < 0 else full.substr(0, at)


## The player's command as a tree, for the order of battle panel: one row per formation and
## per unit, in the order of the scenario. `open` says which rows show what is under them.
## Strengths are those of the player's own troops, which he is always shown.
func formation_tree(open: Dictionary) -> Array:
	var nodes := {}
	var roots: Array = []
	var seat_depth := 0
	if battle_on and not seat_all:
		seat_depth = seat_prefix.size()
		while seat_depth > 1 and str(seat_prefix[seat_depth - 1]) == "":
			seat_depth -= 1
	var chosen: Array = _group_prefix() if selected != null and scope > 0 else []
	for c in counters:
		if not c.active or c.kind == "hq" or _command_side(c.info["side"]) != player_side:
			continue
		if battle_on and not commands(c):
			continue
		var parent = null
		var depth := 0
		for i in c.path.size():
			if str(c.path[i]) == "" or i < seat_depth:
				continue
			var prefix: Array = c.path.slice(0, i + 1)
			var key := "%s#%s" % [c.info["side"], "|".join(PackedStringArray(prefix))]
			if not nodes.has(key):
				var full := str(c.path[i])
				var who := ""
				if full.contains(" ("):
					who = full.substr(full.find(" (") + 2).trim_suffix(")")
				nodes[key] = {"key": key, "prefix": prefix, "side": str(c.info["side"]), "depth": depth,
					"label": short_name(full), "sub": who, "men": 0, "start": 0, "units": 0, "worst": 0,
					"broken": 0, "engaged": false, "marching": false, "unit": null, "kids": [], "waiting": false,
					"selected": prefix == chosen}
				if parent == null:
					roots.append(nodes[key])
				else:
					parent["kids"].append(nodes[key])
			var n: Dictionary = nodes[key]
			n["men"] += c.men
			n["start"] += c.men_start
			n["units"] += 1
			n["worst"] = maxi(int(n["worst"]), c.morale_state)
			if c.morale_state >= Combat.RETREATING:
				n["broken"] += 1
			n["engaged"] = n["engaged"] or c.firing or c.in_melee
			n["marching"] = n["marching"] or c.has_order
			parent = n
			depth += 1
		var leaf := {"key": "u%d" % c.uid, "prefix": c.path, "side": str(c.info["side"]), "depth": depth,
			"label": str(c.info["name"]), "sub": str(c.info["commander"]), "men": c.men, "start": c.men_start,
			"units": 1, "worst": c.morale_state, "broken": 1 if c.morale_state >= Combat.RETREATING else 0,
			"engaged": c.firing or c.in_melee, "marching": c.has_order, "unit": c, "kids": [],
			"waiting": queries.has("unit:%d" % c.get_instance_id()), "selected": c == selected and scope == 0}
		if parent == null:
			roots.append(leaf)
		else:
			parent["kids"].append(leaf)
	var rows: Array = []
	for n in roots:
		_tree_rows(n, open, rows)
	return rows


func _tree_rows(n: Dictionary, open: Dictionary, rows: Array) -> void:
	if n["unit"] == null and not queries.is_empty():
		n["waiting"] = queries.has(str(command.commander_for(n["prefix"], n["side"])["key"]))
	n["open"] = bool(open.get(n["key"], int(n["depth"]) == 0))
	rows.append(n)
	if n["open"]:
		for k in n["kids"]:
			_tree_rows(k, open, rows)


## Select a formation as a whole (a row of the order of battle): the next order goes to its commander.
func select_formation(prefix: Array, side: String) -> void:
	var pick: Counter = null
	for c in counters:
		if c.active and c.visible and str(c.info["side"]) == side and _under(c, prefix):
			if pick == null or (c.kind == "hq" and pick.kind != "hq"):
				pick = c
	if pick == null:
		return
	_close_order_panel()
	_select(pick)
	for sc in range(1, pick.path.size() + 1):
		scope = sc
		if _group_prefix() == prefix:
			break
	_refresh_group()
	_update_hud()


## The middle of everything the next order would go to.
func group_centre() -> Vector2:
	if group.is_empty():
		return Vector2(rig.position.x, rig.position.z)
	var mid := Vector2.ZERO
	for c in group:
		mid += c.center
	return mid / float(group.size())


## Bring a point of the field to the middle of the view.
func look_at_point(p: Vector2) -> void:
	rig.position = terrain.point(clampf(p.x, 0.0, terrain.size.x), clampf(p.y, 0.0, terrain.size.y))
	_clamp_rig()


## The ground the screen shows, as four corners (world x, z), for the small map.
func view_corners() -> PackedVector2Array:
	var size := get_viewport().get_visible_rect().size
	var out := PackedVector2Array()
	for at in [Vector2(0, 0), Vector2(size.x, 0), size, Vector2(0, size.y)]:
		var origin := cam.project_ray_origin(at)
		var dir := cam.project_ray_normal(at)
		# Above the horizon, or a long way off, the corner is taken at a fixed distance instead.
		var reach := 400.0
		if dir.y < -0.02:
			reach = minf(reach, (origin.y - rig.position.y) / -dir.y)
		var hit := origin + dir * reach
		out.append(Vector2(hit.x, hit.z))
	return out


## The report book as entries the panel can dress: [{"time", "text", "umpire", "id", "goes"}].
## `id` is the message's number for go_to_report; `goes` says whether there is anywhere to go.
func report_entries() -> Array:
	var shown: Array = []
	for i in messages.size():
		var m: Dictionary = messages[i]
		var here: bool = float(m["visible_at"]) <= game_seconds
		if here or true_view:
			shown.append({"time": _clock(m["visible_at"]) if here else "", "text": str(m["text"]), "umpire": not here,
				"id": i, "goes": m["about"].has("at"), "at": float(m["visible_at"]) if here else float(m["at"])})
	# In the order they came in: a rider from close by overtakes one who set out before him.
	shown.sort_custom(func(a, b): return a["id"] < b["id"] if a["at"] == b["at"] else a["at"] < b["at"])
	return shown.slice(maxi(0, shown.size() - REPORT_LINES))


## A click on a dispatch: select the troops it is about and bring them into view.
func go_to_report(id: int) -> void:
	if id >= 0 and id < messages.size():
		dispatches.go_to(messages[id]["about"])


## The hint under the mouse over a dispatch.
func report_subject(id: int) -> String:
	if id < 0 or id >= messages.size() or not messages[id]["about"].has("at"):
		return ""
	return "Go to %s" % dispatches.name_of(messages[id]["about"])


## A word for the weather at this hour, for the top bar.
func weather_word() -> String:
	var w := _weather()
	if w > 0.7:
		return "Rain and thick air"
	if w > 0.05:
		return "The rain is thinning"
	return "Clearing"


## Run or stop the clock, as Space does.
func toggle_pause() -> void:
	_on_key(KEY_SPACE)


func set_rate(index: int) -> void:
	rate_index = clampi(index, 0, TIME_RATES.size() - 1)
	_update_hud()


## What a commander knows of the selected formation without the umpire's book: the less the
## further it is from him. Every number the rules use is in the true view (T).
func _hud_brief(lines: PackedStringArray) -> void:
	var u: Dictionary = selected.info
	var own := _command_side(u["side"]) == player_side
	if not own:
		var what := str(selected.kind)
		if selected.kind == "hq":
			what = "headquarters"
		var seen := "Enemy %s (%s)" % [what, scenario["sides"][u["side"]]["name"]]
		if selected.kind != "hq":
			seen += ", about %s men" % num(int(_rough(selected.men)))
			if selected.guns > 0 and selected.kind != "artillery":
				seen += ", with guns"
			elif selected.kind == "artillery":
				seen = "Enemy guns (%s), about %d" % [scenario["sides"][u["side"]]["name"], maxi(1, int(round(selected.guns / 4.0))) * 4]
		lines.append(seen + ".")
		lines.append("As your troops see him now. %s" % (
			"On the move." if selected.has_order else ("In action." if selected.firing or selected.in_melee else "Halted.")))
		return
	lines.append(("%s  %s" % [u["echelon"], u["name"]]).strip_edges())
	var chain := PackedStringArray()
	for part in selected.path:
		if str(part) != "":
			chain.append(str(part))
	lines.append(" / ".join(chain))
	if str(u["commander"]) != "":
		lines.append("Commander: %s" % u["commander"])
	if selected.kind != "hq":
		var words := PackedStringArray([Combat.STATE_NAMES[selected.morale_state]])
		if selected.disordered:
			words.append("disordered")
		words.append(Combat.FATIGUE_NAMES[combat.fatigue_state(selected)])
		words.append(Combat.AMMO_NAMES[combat.ammo_of(selected)])
		if combat.brigade_of(selected).broken:
			words.append("BRIGADE BROKEN")
		var strength := "%s of %s men" % [num(selected.men), num(selected.men_start)]
		if selected.guns > 0:
			strength += ", %d guns" % selected.guns
		var how := ", ".join(words).to_lower().replace("brigade broken", "BRIGADE BROKEN")
		lines.append("%s.  %s%s." % [strength, how.substr(0, 1).to_upper(), how.substr(1)])
		var doing := "Halted"
		if selected.in_melee:
			doing = "Fighting hand to hand"
		elif selected.firing:
			doing = "In action, firing"
		elif selected.has_order:
			doing = "Marching, %.1f km to go" % (selected.distance_to_go() / 10.0)
		lines.append("%s near %s." % [doing, parser.near_name(selected.center)])
	if not commands(selected):
		lines.append("Not under your command.")
		return
	var r := _recipient()
	var cmd: Dictionary = r["to"]
	if r["key"] == seat_hq[player_side].info["hq_of"]:
		lines.append("This is your own command. Select or Tab to one of its formations to write it an order.")
		return
	var band: Array = command.comfort_band(cmd)
	lines.append("Orders go to: %s  ->  %s" % [_scope_name(), cmd["name"]])
	var traits := ", ".join(PackedStringArray(cmd["traits"]))
	lines.append("  Comfortable with freedom levels %d to %d.%s" % [band[0], band[1], "  " + traits if traits != "" else ""])
	if queries.has(r["key"]):
		lines.append("  HE IS WAITING FOR YOUR ANSWER: %s" % queries[r["key"]]["question"])


## A whole number with its thousands marked: 12,450.
static func num(n: int) -> String:
	var digits := str(absi(n))
	var out := ""
	while digits.length() > 3:
		out = "," + digits.substr(digits.length() - 3) + out
		digits = digits.substr(0, digits.length() - 3)
	return ("-" if n < 0 else "") + digits + out


## A strength as it is judged through a glass: to the nearest thousand, or five hundred for a small body.
func _rough(men: int) -> float:
	if men < 1500:
		return maxf(500.0, round(men / 500.0) * 500.0)
	return round(men / 1000.0) * 1000.0


## Everything the umpire knows of the selected counter (true view and umpire mode).
func _hud_detail(lines: PackedStringArray) -> void:
	var u: Dictionary = selected.info
	lines.append(("%s  %s" % [u["echelon"], u["name"]]).strip_edges())
	var chain := PackedStringArray()
	for part in selected.path:
		if str(part) != "":
			chain.append(str(part))
	lines.append(" / ".join(chain))
	if str(u["commander"]) != "":
		lines.append("Commander: %s%s" % [u["commander"], _leader_note(selected)])
	if str(u["composition"]) != "":
		lines.append(str(u["composition"]))
	lines.append("%d of %d men   %d battalions   %d squadrons   %d guns   %s%s" % [
		selected.men, selected.men_start, int(u["battalion_count"]), int(u["squadrons"]), selected.guns,
		Combat.STATE_NAMES[selected.morale_state], ", disordered" if selected.disordered else ""])
	if selected.kind != "hq":
		var rt: Dictionary = selected.rating
		lines.append("%s: Fire %.1f to %d m (long %d m)   Mêlée %.1f   Morale %.1f" % [
			rt["label"], float(rt["fire"]), int(rt["effective_m"]), int(rt["long_m"]), float(rt["melee"]),
			float(rt["morale"])])
		if selected.guns > 0:
			var gr: Dictionary = selected.gun_rating
			lines.append("Guns: %s, Fire %.1f to %d m (long %d m), %d rounds a gun" % [
				gr["label"], float(gr["fire"]), int(gr["effective_m"]), int(gr["long_m"]), int(selected.shells)])
		var state := PackedStringArray([Combat.FATIGUE_NAMES[combat.fatigue_state(selected)]])
		if selected.blown > 0:
			state.append("horses blown")
		if selected.kind == "infantry":
			state.append("%d rounds a man" % int(selected.rounds))
			var telling := combat.aim_factor(selected) * combat.rate_factor(selected)
			if telling < 0.995:
				state.append("rifle fire at %d%% (nerves and fatigue)" % roundi(telling * 100.0))
		state.append(Combat.AMMO_NAMES[combat.ammo_of(selected)])
		if selected.guns_taken > 0:
			state.append("%d guns taken" % selected.guns_taken)
		var brigade: Counter = combat.brigade_of(selected)
		if brigade.broken:
			state.append("BRIGADE BROKEN")
		lines.append("%s   %s, %s" % [
			", ".join(state), combat.formation(selected)["name"],
			"ordered to attack" if selected.stance == "attack" else "will halt and fire on contact"])
	lines.append("Frontage %d m   Depth %d m   Facing %03d°   Ground %d m   %s" % [
		int(round(selected.frontage * 100.0)), int(round(selected.depth * 100.0)),
		int(round(selected.bearing)) % 360,
		int(round(terrain.metres_at(selected.center.x, selected.center.y))),
		"Marching, %.1f km to go" % (selected.distance_to_go() / 10.0) if selected.has_order else "Halted"])
	var r := _recipient()
	var cmd: Dictionary = r["to"]
	var nation: Dictionary = scenario["nations"][cmd["side"]]
	var band: Array = command.comfort_band(cmd)
	lines.append("Orders go to: %s  ->  %s" % [_scope_name(), cmd["name"]])
	lines.append("  Comfortable with freedom levels %d to %d.  %s" % [
		band[0], band[1], ", ".join(PackedStringArray(cmd["traits"]))])
	lines.append("  %s doctrine: %s" % [nation["name"], nation["doctrine"]])
	lines.append("  Structure: %s" % nation["structure"])


## The lines of the report book: what has reached the player, and in the true view the umpire's notes.
func report_lines() -> PackedStringArray:
	var shown := PackedStringArray()
	for m in messages:
		if float(m["visible_at"]) <= game_seconds:
			shown.append("%s  %s" % [_clock(m["visible_at"]), m["text"]])
		elif true_view:
			shown.append("[umpire]  %s" % m["text"])
	return shown.slice(maxi(0, shown.size() - REPORT_LINES))


## Leadership of the commander shown for the selected counter, and how far it steadies the men.
func _leader_note(c: Counter) -> String:
	if c.kind == "hq":
		var key := str(c.info["hq_of"])
		if scenario["commanders"].has(key):
			var cmd := command.commander_for(Array(key.split("|")), c.info["side"])
			return "   Leadership %d, Staff %d" % [int(cmd["leadership"]), int(cmd["staff"])]
		return ""
	var bonus := combat.leadership_bonus(c)
	return "   Best Leadership within 400 m: %d (%s)" % [
		combat.leadership_near(c), "+%d to morale tests" % bonus if bonus > 0 else "no morale bonus below 7"]


# ---------------------------------------------------------------- command ----

## `about` is what the message is about (scripts/dispatches.gd), so that a click on it can go
## there; left out, it is the formation whose order is being dealt with, if any.
func _say(text: String, visible_at: float = -1.0, tag: String = "", about: Dictionary = {}) -> void:
	if about.is_empty() and _reporting != null:
		about = dispatches.about_order(_reporting)
	if _reporting != null and _reporting.get("ai", false) and visible_at != INF:
		visible_at = INF                            # between two headquarters the player is not: the umpire's notes only
	messages.append({"text": text, "visible_at": game_seconds if visible_at < 0.0 else visible_at,
		"at": game_seconds, "tag": tag, "about": about})


func _command_side(side: String) -> String:
	return "prussia" if side == "prussia" else "austria"


## Who receives an order addressed to the current selection and scope.
func _recipient() -> Dictionary:
	var prefix := _group_prefix() if scope > 0 else []
	if scope == 0 or prefix.size() >= 4:
		# A single unit: its brigade commander (the smallest commander who takes orders).
		var unit: Counter = selected if selected.parent_counter == null else selected.parent_counter
		return _recipient_unit(unit, selected)
	return _recipient_prefix(prefix, selected.info["side"])


func _recipient_unit(unit: Counter, dest: Counter) -> Dictionary:
	return {
		"key": "unit:%d" % unit.get_instance_id(), "unit": unit, "prefix": unit.path,
		"to": command.unit_commander(unit.info, unit.leader), "dest": dest, "label": unit.info["name"],
		"entity_id": "u:%d" % unit.uid}


func _recipient_prefix(prefix: Array, side: String) -> Dictionary:
	var cmd := command.commander_for(prefix, side)
	var dest: Counter = hq_by_key.get(cmd["key"], null)
	if dest == null:
		for c in counters:
			if c.active and _under(c, prefix):
				if dest == null or str(c.info["type"]) == "Divisional troops":
					dest = c
	return {"key": cmd["key"], "prefix": prefix, "to": cmd, "dest": dest, "label": str(prefix.back()),
		"entity_id": "f:%s|%s" % [_command_side(side), Command.key_of(prefix)]}


## The recipient for a formation or brigade the order names in its text ("To Horn: ...").
func _recipient_of(e: Dictionary) -> Dictionary:
	if e["is_unit"]:
		var unit: Counter = e["unit"]
		var dest: Counter = unit
		if not unit.active and unit.sub_counters.size() > 0:
			dest = unit.sub_counters[0]
		return _recipient_unit(unit, dest)
	return _recipient_prefix(e["prefix"], e["side"])


## Names a commander can be called by: "Crown Prince Friedrich Wilhelm" answers to
## "the Crown Prince" and "Friedrich Wilhelm"; "Herwarth von Bittenfeld" to either name.
func _name_aliases(full: String) -> Array:
	var n := OrderParser.norm(full)
	var out: Array = [n]
	if n.contains("crown prince"):
		out.append("crown prince")
	var rest := " " + n + " "
	for title in [" crown prince ", " prince ", " archduke ", " graf ", " count ", " general ", " of saxony ", " von ", " und "]:
		rest = rest.replace(title, " ")
	rest = rest.strip_edges()
	while rest.contains("  "):
		rest = rest.replace("  ", " ")
	if rest != "" and not out.has(rest):
		out.append(rest)
	for w in rest.split(" ", false):
		if w.length() >= 4 and not out.has(w):
			out.append(w)
	return out


## Everything the order parser needs to read names and positions: the formations and
## brigades of both sides, where they are and which way they face, and the enemy's troops.
## The enemy is taken from the true positions for now; fog of war will narrow this later.
func _build_order_ctx() -> Dictionary:
	var entities: Array = []
	var by_id := {}
	var groups := {}                # entity id -> {"prefix", "side", "units"}
	for c in counters:
		if c.parent_counter != null:
			continue
		var camp := _command_side(c.info["side"])
		for depth in range(1, 4):
			if depth > c.path.size() or str(c.path[depth - 1]) == "":
				continue
			var prefix: Array = c.path.slice(0, depth)
			var id := "f:%s|%s" % [camp, Command.key_of(prefix)]
			if not groups.has(id):
				groups[id] = {"prefix": prefix, "side": c.info["side"], "camp": camp, "units": []}
			groups[id]["units"].append(c)
		if c.kind == "hq":
			continue
		var names: Array = [OrderParser.norm(str(c.info["name"]))]
		var who := str(c.info["commander"])
		if who != "" and not who.contains("(") and not who.to_lower().contains("uncertain"):
			for a in _name_aliases(who):
				if not names.has(a):
					names.append(a)
		var e := {
			"id": "u:%d" % c.uid, "label": str(c.info["name"]), "commander": who, "aliases": names,
			"friendly": camp == player_side, "depth": c.path.size() + 1, "is_unit": true, "unit": c,
			"side": c.info["side"], "pos": c.center, "facing": c.forward(), "spread": [c.center]}
		entities.append(e)
		by_id[e["id"]] = e
	for id in groups:
		var g: Dictionary = groups[id]
		var prefix: Array = g["prefix"]
		var label := str(prefix.back())
		if label.contains(" ("):
			label = label.substr(0, label.find(" ("))
		var names: Array = [OrderParser.norm(label)]
		for pair in [["first ", "1st "], ["second ", "2nd "], ["third ", "3rd "]]:
			if names[0].begins_with(pair[0]):
				names.append(names[0].replace(pair[0], pair[1]))
		var cmd := command.commander_for(prefix, g["side"])
		if scenario["commanders"].has(Command.key_of(prefix)):
			for a in _name_aliases(str(cmd["name"])):
				if not names.has(a):
					names.append(a)
		var mid := Vector2.ZERO
		var face := Vector2.ZERO
		var spread: Array = []
		for c in g["units"]:
			if c.kind != "hq" or g["units"].size() == 1:
				mid += c.center
				face += c.forward()
				spread.append(c.center)
		if spread.is_empty():
			continue
		mid /= float(spread.size())
		var e := {
			"id": id, "label": label, "commander": str(cmd["name"]), "aliases": names,
			"friendly": g["camp"] == player_side, "depth": prefix.size(), "is_unit": false, "prefix": prefix,
			"side": g["side"], "pos": mid, "facing": face.normalized() if face.length() > 0.01 else Vector2(1, 0),
			"spread": spread}
		entities.append(e)
		by_id[id] = e
	var alias_order: Array = []
	var alias_words := {}
	for e in entities:
		for a in e["aliases"]:
			if not alias_order.has(a):
				alias_order.append(a)
			for w in str(a).split(" ", false):
				alias_words[w] = true
	alias_order.sort_custom(func(a, b): return str(a).length() > str(b).length())
	var enemy: Array = []
	for c in counters:
		# Under the reported view the staff reads "the enemy's right" from the enemy it knows of.
		if c.active and c.kind != "hq" and _command_side(c.info["side"]) != player_side and not (c.unseen and _hiding()):
			enemy.append({"pos": c.center, "facing": c.forward(), "side": c.info["side"]})
	return {"entities": entities, "by_id": by_id, "alias_order": alias_order, "alias_words": alias_words,
		"enemy": enemy, "marked": marked_point, "recipient": null}


func _right_click(screen: Vector2, shift: bool) -> void:
	var target := _ground(screen)
	target.x = clampf(target.x, 0.0, terrain.size.x)
	target.y = clampf(target.y, 0.0, terrain.size.y)
	if order_panel.visible:
		_mark_point(target)
		_insert_words("the point I have marked")
		return
	if umpire_mode:
		_order_march(target, shift)
		return
	var seat: Counter = seat_hq[player_side]
	if selected == seat:
		seat.order_march(target)                    # the player rides where he likes
		_update_hud()
		return
	# Right-clicking the map starts an order to go there: a named place if one is under
	# the cursor, otherwise a marked point.
	var place := parser.place_at(target)
	if place.is_empty():
		_mark_point(target)
		_open_order_panel("Advance to the point I have marked")
	else:
		_open_order_panel("Advance to %s" % parser._place_label(place))


## Open the order panel addressed to the current selection and scope.
func _open_order_panel(prefill: String) -> void:
	if umpire_mode:
		_say("You are in umpire mode, moving counters directly. Press U to command by orders.")
		_update_hud()
		return
	if selected == null:
		_say("Click one of your formations first, then write its order.")
		_update_hud()
		return
	var seat: Counter = seat_hq[player_side]
	if battle_over:
		return
	if not commands(selected):
		_say("That formation is not under your command." + ("" if battle_on else " P changes sides."))
		_update_hud()
		return
	var r := _recipient()
	if r["key"] == seat.info["hq_of"]:
		_say("That is your own command. Address one of its armies or corps instead.")
		_update_hud()
		return
	order_ctx = _build_order_ctx()
	order_base = r
	pending_order = r
	order_text.text = prefill
	order_freedom.select(0)
	order_estimate.text = ""
	order_estimate.visible = false
	order_panel.visible = true
	order_panel.move_to_front()
	order_text.grab_focus()
	order_text.set_caret_line(order_text.get_line_count() - 1)
	order_text.set_caret_column(order_text.get_line(order_text.get_line_count() - 1).length())
	_reparse()


## Read the text as it stands and show the chief of staff's read-back.
func _reparse() -> void:
	if order_ctx.is_empty():
		return
	var seat: Counter = seat_hq[player_side]
	order_ctx["marked"] = marked_point
	order_ctx["recipient"] = order_ctx["by_id"].get(order_base["entity_id"], null)
	var p: Dictionary = parser.parse(order_text.text, order_ctx)
	var r := order_base
	if p["addressee"] != null:
		r = _recipient_of(p["addressee"])
	var extra := PackedStringArray()
	if r["key"] == seat.info["hq_of"]:
		extra.append("CANNOT SEND: That is your own command. Address one of its armies or corps.")
	elif not _commands_prefix(r["prefix"], str(r["to"]["side"])):
		extra.append("CANNOT SEND: %s is not under your command." % r["label"])
	elif queries.has(r["key"]) and CONFIRM_WORDS.has(OrderParser.norm(order_text.text)):
		# A bare "Confirmed" in answer to his question sends the same order again.
		p = queries[r["key"]]["order"]["parsed"].duplicate()
		p["readback"] = "Confirm the order he asked about: %s." % p["summary"]
		p["blocked"] = false
	elif not p["blocked"] and p["steps"].is_empty() and p["limits"].is_empty() and p["reserve"].is_empty() and not p["report"]:
		extra.append("CANNOT SEND: There is no task, limit or reserve in this to act on.")
	# An order that skips commanders: say so, and offer them copies.
	var skipped: Array = _bypassed(r["prefix"], str(r["to"]["key"]))
	order_copies.visible = not skipped.is_empty()
	if not skipped.is_empty():
		var names := PackedStringArray()
		for sk in skipped:
			names.append(str(sk["name"]))
		order_copies.text = "Send copies to %s (one more courier each)" % " and ".join(names)
		p["readback"] += "\nThis bypasses %s. Without copies he is likelier to ask before acting, and they may give his troops other orders." % " and ".join(names)
	if not extra.is_empty():
		p["blocked"] = true
		p["readback"] += "\n" + "\n".join(extra)
	pending_order = r
	order_parse = p
	var cmd: Dictionary = r["to"]
	var band: Array = command.comfort_band(cmd)
	var dest: Counter = r["dest"]
	var km := seat.center.distance_to(dest.center) / 10.0
	order_heading.text = "To %s, %s" % [cmd["name"], short_name(str(r["label"]))]
	order_title.text = "%.1f km from your headquarters: about %d minutes' ride.  Comfortable with freedom %d to %d." % [
		km, int(ceil(km / 12.0 * 60.0)), band[0], band[1]]
	order_question.visible = queries.has(r["key"])
	if queries.has(r["key"]):
		order_question.text = "%s  Answer with a clearer order, or write \"Confirmed\"." % queries[r["key"]]["question"]
	order_readback.text = str(p["readback"])
	order_readback.add_theme_color_override("font_color", Color(1.0, 0.62, 0.52) if p["blocked"] else Color(0.86, 0.94, 0.84))
	order_send.disabled = p["blocked"]
	_place_order_panel()


## The order form stands at the right of the screen, under the top bar.
func _place_order_panel() -> void:
	var view := get_viewport().get_visible_rect().size
	var need := order_panel.get_combined_minimum_size()
	order_panel.size = need                         # no taller than what is in it now
	order_panel.position = Vector2(maxf(12.0, view.x - need.x - 12.0), Hud.BAR_HEIGHT + 18.0)
	if ui != null:
		ui.make_room(true)
	_settle_order_panel.call_deferred()


## Wrapped text knows its height only once it has been laid out: fit the form again after that.
func _settle_order_panel() -> void:
	if not is_inside_tree() or not order_panel.visible:
		return
	var view := get_viewport().get_visible_rect().size
	var need := order_panel.get_combined_minimum_size()
	order_panel.size = need
	order_panel.position = Vector2(maxf(12.0, view.x - need.x - 12.0), Hud.BAR_HEIGHT + 18.0)


func _mark_point(at: Vector2) -> void:
	marked_point = at
	if marker_node == null:
		var mesh := SphereMesh.new()
		mesh.radius = 0.5
		mesh.height = 1.0
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(0.9, 0.1, 0.1)
		mat.no_depth_test = true
		mat.render_priority = 5
		marker_node = MeshInstance3D.new()
		marker_node.mesh = mesh
		marker_node.material_override = mat
		add_child(marker_node)
	marker_node.scale = Vector3.ONE * cam.size * 0.012
	marker_node.position = terrain.point(at.x, at.y, 0.5)


## Put words into the order at the cursor, with a space before them if one is needed.
func _insert_words(words: String) -> void:
	var line := order_text.get_line(order_text.get_caret_line())
	var col := order_text.get_caret_column()
	var lead := ""
	if col > 0 and line[col - 1] != " ":
		lead = " "
	order_text.insert_text_at_caret(lead + words)
	order_text.grab_focus()
	_reparse()


## While an order is being written, a click on the map writes in the name of the unit,
## village, wood or stream under the cursor, or marks the point if there is none.
func _insert_from_map(p: Vector2, hit: Counter = null) -> void:
	if hit == null:
		hit = _counter_at(p, true)
	if hit != null:
		var unit: Counter = hit if hit.parent_counter == null else hit.parent_counter
		var name := str(unit.info["name"])
		if unit.kind == "hq":
			name = str(unit.info["hq_of"]).get_slice("|", str(unit.info["hq_of"]).get_slice_count("|") - 1)
			if name.contains(" ("):
				name = name.substr(0, name.find(" ("))
		_insert_words(name)
		return
	var place := parser.place_at(p)
	if not place.is_empty():
		_insert_words(parser._place_label(place))
		return
	_mark_point(p)
	_insert_words("the point I have marked")


func _add_picker(row: HBoxContainer, caption: String, items: Array) -> void:
	var pick := OptionButton.new()
	pick.add_item(caption)
	for it in items:
		pick.add_item(str(it).strip_edges())
	pick.focus_mode = Control.FOCUS_NONE
	pick.item_selected.connect(func(i: int):
		if i > 0:
			_insert_words(str(items[i - 1]))
		pick.select(0))
	row.add_child(pick)


func _build_order_panel() -> void:
	# The button that opens it is on the selection card now (scripts/hud.gd); this one is kept,
	# out of sight, for anything that still looks for it.
	order_button = Button.new()
	order_button.visible = false
	ui_layer.add_child(order_button)
	order_panel = PanelContainer.new()
	order_panel.visible = false
	ui_layer.add_child(order_panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 14)
	order_panel.add_child(margin)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(ORDER_WIDTH, 0.0)
	box.add_theme_constant_override("separation", 7)
	margin.add_child(box)
	box.add_child(Look.kicker("An order, by courier"))
	order_heading = Label.new()
	order_heading.add_theme_font_override("font", Look.font(600))
	order_heading.add_theme_font_size_override("font_size", 22)
	order_heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	order_heading.custom_minimum_size = Vector2(ORDER_WIDTH, 0.0)
	box.add_child(order_heading)
	order_title = Label.new()
	order_title.add_theme_font_size_override("font_size", 15)
	order_title.add_theme_color_override("font_color", Look.FAINT)
	order_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	order_title.custom_minimum_size = Vector2(ORDER_WIDTH, 0.0)
	box.add_child(order_title)
	order_question = Label.new()
	order_question.add_theme_color_override("font_color", Look.WARN.lightened(0.2))
	order_question.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	order_question.custom_minimum_size = Vector2(ORDER_WIDTH, 0.0)
	order_question.visible = false
	box.add_child(order_question)
	order_text = TextEdit.new()
	order_text.custom_minimum_size = Vector2(ORDER_WIDTH, 104.0)
	order_text.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	order_text.add_theme_font_size_override("font_size", 19)
	order_text.placeholder_text = "Write the order in your own words, for example:\nAttack Chlum by way of Maslowed so that the enemy's right is turned."
	order_text.text_changed.connect(_reparse)
	box.add_child(order_text)
	# The lists only save typing: each choice drops its words in at the cursor.
	var pickers := HBoxContainer.new()
	pickers.add_theme_constant_override("separation", 4)
	box.add_child(pickers)
	_add_picker(pickers, "Verbs...", ["Attack ", "Hold ", "March to ", "Support ", "Screen ", "Pin ",
		"Withdraw to ", "Keep the rest in reserve at ", "Form up at ", "Report your situation."])
	_add_picker(pickers, "Qualifiers...", ["at once", "with all your forces", "with part of your force",
		"by way of ", "the north edge of ", "the enemy to your front", "to your left", "to your right",
		"Do not go beyond ", "as you see fit"])
	_add_picker(pickers, "Intent...", ["so that ", "in order to ", "My intent is to "])
	var tip := Label.new()
	tip.text = "A click on the map writes the name of the place or unit under it; a right-click marks a point."
	tip.add_theme_font_size_override("font_size", 14)
	tip.add_theme_color_override("font_color", Look.FAINT)
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.custom_minimum_size = Vector2(ORDER_WIDTH, 0.0)
	box.add_child(tip)
	box.add_child(Look.kicker("Your chief of staff reads it back"))
	var read := PanelContainer.new()
	read.add_theme_stylebox_override("panel", Look.inset_style())
	box.add_child(read)
	order_readback = Label.new()
	order_readback.add_theme_font_size_override("font_size", 17)
	order_readback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	order_readback.custom_minimum_size = Vector2(ORDER_WIDTH - 18.0, 0.0)
	read.add_child(order_readback)
	order_copies = CheckBox.new()
	order_copies.button_pressed = true
	order_copies.focus_mode = Control.FOCUS_NONE
	order_copies.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	order_copies.custom_minimum_size = Vector2(ORDER_WIDTH, 0.0)
	order_copies.visible = false
	box.add_child(order_copies)
	order_freedom = OptionButton.new()
	order_freedom.add_item("Freedom: as the staff read it")
	for i in range(1, 6):
		order_freedom.add_item("Freedom: make it " + Command.LEVEL_NAMES[i])
	order_freedom.focus_mode = Control.FOCUS_NONE
	order_freedom.tooltip_text = "How much is left to him, from 1 (detailed steps) to 5 (a free hand). The staff reads it from how you write; this overrides them."
	box.add_child(order_freedom)
	order_estimate = Label.new()
	order_estimate.add_theme_font_size_override("font_size", 16)
	order_estimate.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	order_estimate.custom_minimum_size = Vector2(ORDER_WIDTH, 0.0)
	order_estimate.visible = false
	box.add_child(order_estimate)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	box.add_child(row)
	var ask := Button.new()
	ask.text = " Staff estimate "
	ask.tooltip_text = "Ask your staff what an attack on the objective is likely to cost and achieve.\nThey count only the enemy in sight, and are only as good as they are."
	ask.focus_mode = Control.FOCUS_NONE
	ask.pressed.connect(_staff_estimate)
	row.add_child(ask)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(gap)
	var cancel := Button.new()
	cancel.text = " Cancel (Esc) "
	cancel.focus_mode = Control.FOCUS_NONE
	cancel.pressed.connect(_close_order_panel)
	row.add_child(cancel)
	order_send = Button.new()
	order_send.text = "   Send by courier   "
	order_send.add_theme_font_size_override("font_size", 19)
	order_send.tooltip_text = "Ctrl+Enter sends it too"
	order_send.focus_mode = Control.FOCUS_NONE
	Look.primary(order_send)
	order_send.pressed.connect(_send_order)
	row.add_child(order_send)
	order_text.gui_input.connect(func(event: InputEvent):
		if event is InputEventKey and event.pressed and not event.echo and event.ctrl_pressed \
				and (event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER):
			order_text.accept_event()
			_send_order())


## Ask the staff what an attack on the point clicked is likely to cost and achieve. The
## answer is only as good as the player's own staff, and counts only the enemy in sight.
func _staff_estimate() -> void:
	if pending_order.is_empty() or order_parse.is_empty():
		return
	if order_parse["main_target"] == null:
		order_estimate.text = "Name an objective first, and the staff will estimate an attack on it."
		order_estimate.visible = true
		return
	var seat: Counter = seat_hq[player_side]
	var chief := command.commander_for(Array(str(seat.info["hq_of"]).split("|")), seat.info["side"])
	var result := combat.estimate(
		_order_units(pending_order), order_parse["main_target"], counters, int(chief["staff"]),
		"%s's staff" % chief["name"])
	order_estimate.text = result["text"]
	order_estimate.visible = true
	_place_order_panel()
	_say(result["text"])
	if str(result["truth"]) != "":
		_say(result["truth"], INF)
	_update_hud()


func _close_order_panel() -> void:
	if order_panel != null:
		order_panel.visible = false
		order_text.release_focus()
		if ui != null:
			ui.make_room(false)


## The order as it will ride: the recipient, the words and the staff's reading of them.
func _compose_order() -> Dictionary:
	var p := order_parse
	var o := pending_order.duplicate()
	var seat: Counter = seat_hq[player_side]
	var cmd: Dictionary = o["to"]
	o["text"] = str(p["text"]) if str(p["text"]) != "" else order_text.text.strip_edges()
	o["parsed"] = p
	o["task"] = p["main_task"]
	o["target"] = p["main_target"] if p["main_target"] != null else o["dest"].center
	o["level"] = order_freedom.selected if order_freedom.selected > 0 else int(p["level"])
	o["intent"] = str(p["intent"]) != ""
	o["confirmed"] = queries.has(o["key"])
	o["marked"] = marked_point
	o["clauses"] = p["steps"].size() + p["limits"].size() + (0 if p["reserve"].is_empty() else 1)
	o["bypassed"] = _bypassed(o["prefix"], str(cmd["key"]))
	o["skipped"] = o["bypassed"].size()
	o["copied"] = not o["bypassed"].is_empty() and order_copies.button_pressed
	if o["copied"]:
		o["skipped"] = 0                            # his superiors know, so he need not wonder
	return o


func _send_order() -> void:
	if order_parse.is_empty() or order_parse["blocked"]:
		return
	var o := _compose_order()
	var p: Dictionary = o["parsed"]
	var cmd: Dictionary = o["to"]
	var seat: Counter = seat_hq[player_side]
	_close_order_panel()
	var dest: Counter = o["dest"]
	var km := seat.center.distance_to(dest.center) / 10.0
	_say("Order sent to %s (%s): \"%s\" Read as: %s, freedom level %d. The courier has %.1f km to ride." % [
		cmd["name"], o["label"], o["text"], p["summary"], o["level"], km], -1.0, "", dispatches.about_sent(o))
	var roll := command.dice2()
	if roll <= (3 if km > 10.0 else 2):
		_say("The courier to %s never arrives (2d6 = %d)." % [cmd["name"], roll], INF)
		_update_hud()
		return
	var node := _courier_node(Color(1.0, 0.85, 0.1), seat.center)
	couriers.append({"node": node, "pos": seat.center, "dest": dest, "last": dest.center, "order": o})
	if o["copied"]:
		for sk in o["bypassed"]:
			var hq: Counter = hq_by_key.get(sk["key"], null)
			if hq != null:
				couriers.append({"node": _courier_node(Color(1.0, 0.95, 0.6), seat.center), "pos": seat.center,
					"dest": hq, "last": hq.center, "copy_for": str(sk["name"]), "order": o})
	_update_hud()


func _tick_command(dt: float) -> void:
	var step := COURIER_SPEED * dt
	for cr in couriers.duplicate():
		if not couriers.has(cr):
			continue                                # recalled earlier in this same tick
		var pos: Vector2 = cr["pos"]
		if cr.has("chase"):
			# The recall rider makes for the courier, not for where the courier is going.
			var quarry: Dictionary = cr["chase"]
			var back: float = pos.distance_to(seat_hq[player_side].center) / COURIER_SPEED
			if not couriers.has(quarry):
				couriers.erase(cr)
				cr["node"].queue_free()
				_say("The rider was too late: the order to %s had been delivered." % quarry["order"]["to"]["name"], game_seconds + back,
					"", dispatches.about_order(quarry["order"]).merged({"kind": "late", "who": quarry["order"]["to"]["name"]}))
				continue
			var to: Vector2 = quarry["pos"]
			var gap := pos.distance_to(to)
			var fast := RECALL_SPEED * dt
			if gap <= fast + 0.3:
				couriers.erase(cr)
				couriers.erase(quarry)
				cr["node"].queue_free()
				quarry["node"].queue_free()
				for other in couriers.duplicate():      # the copies are called back with it
					if other.has("copy_for") and other["order"] == quarry["order"]:
						couriers.erase(other)
						other["node"].queue_free()
				_say("The order to %s has been recalled before it reached him." % quarry["order"]["to"]["name"], game_seconds + back,
					"", dispatches.about_order(quarry["order"]))
			else:
				pos += (to - pos) / gap * fast
				cr["pos"] = pos
				cr["node"].position = terrain.point(pos.x, pos.y, 0.5)
			continue
		if is_instance_valid(cr["dest"]):
			cr["last"] = cr["dest"].center
		var goal: Vector2 = cr["last"]
		var d := pos.distance_to(goal)
		if d <= step + 0.3:
			couriers.erase(cr)
			cr["node"].queue_free()
			if cr.has("copy_for"):
				_say("%s has his copy of the order to %s." % [cr["copy_for"], cr["order"]["to"]["name"]], INF)
			else:
				_deliver(cr["order"], goal)
		else:
			pos += (goal - pos) / d * step
			cr["pos"] = pos
			cr["node"].position = terrain.point(pos.x, pos.y, 0.5)
	for ex in pending.duplicate():
		if game_seconds >= float(ex["at"]):
			pending.erase(ex)
			_execute(ex["order"], ex["result"])
	# A commander whose question has gone unanswered acts on his own reading in the end.
	for key in queries.keys():
		var q: Dictionary = queries[key]
		if game_seconds >= float(q["deadline"]):
			queries.erase(key)
			var res: Dictionary = q["result"].duplicate()
			res["response"] = "judgement"
			var o: Dictionary = q["order"]
			if o.get("ai", false):
				# A headquarters the computer plays answers a question by return: the order is confirmed.
				res["response"] = "obey"
				_say("%s has his answer from %s: the order is confirmed." % [o["to"]["name"], _sender(o).info["name"]], INF)
				_execute(o, res)
				continue
			var from: Vector2 = o["dest"].center if is_instance_valid(o["dest"]) else _sender(o).center
			_reporting = o
			_say("%s has had no answer to his question and acts on his own reading of the order." % o["to"]["name"], INF)
			_say("%s reports: having had no answer to my question, I am acting on your order as I understand it." % o["to"]["name"],
				game_seconds + from.distance_to(_sender(o).center) / COURIER_SPEED, "",
				dispatches.about_order(o).merged({"kind": "own_way", "who": o["to"]["name"]}))
			_reporting = null
			_execute(o, res)


## The order arrives: the commander makes up his mind, and word goes back to the player.
## A new order replaces the old one now, on arrival, not when it was sent.
func _deliver(o: Dictionary, at: Vector2) -> void:
	var was = _reporting
	_reporting = o
	_deliver_now(o, at)
	_reporting = was


## The headquarters an order came from: the player's, or one the computer plays.
func _sender(o: Dictionary) -> Counter:
	var from = o.get("from", null)
	return from if from != null and is_instance_valid(from) else seat_hq[player_side]


func _deliver_now(o: Dictionary, at: Vector2) -> void:
	var cmd: Dictionary = o["to"]
	var result := command.receive(o)
	var ride: float = at.distance_to(_sender(o).center) / COURIER_SPEED
	if int(o["level"]) >= 4 and cmd["traits"].has("By the book") and not o["confirmed"] and result["response"] != "ignore":
		result["response"] = "query"
		result["explain"] = str(result["explain"]) + " By the book: he will not act on so open an order without asking."
	if o["parsed"]["report"]:
		# "Report your situation": he writes at once; it costs a courier each way.
		var sit := _situation(_order_units(o), cmd)
		_send_report(cmd["name"], at, sit["text"] if sit["text"] != "" else "I have nothing to report.", REPORT_WRITTEN, "", {},
			"state", sit if sit["text"] != "" else {})
		if o["parsed"]["steps"].is_empty() and o["parsed"]["limits"].is_empty() and o["parsed"]["reserve"].is_empty():
			_say("%s receives the request for a report at %s and writes it." % [cmd["name"], _clock(game_seconds)], INF)
			_update_hud()
			return
	var plan := _plan_from(o)
	if not result["understood"]:
		result["explain"] = str(result["explain"]) + " " + _misread(plan)
	result["plan"] = plan
	# Counter-orders. An order with no task in it only adds to what he is already doing.
	var addition: bool = plan["steps"].is_empty()
	var superseded := false
	if not addition:
		for ex in pending.duplicate():
			if str(ex["order"]["key"]) == str(o["key"]):
				pending.erase(ex)                       # the earlier order had not been acted on yet
				superseded = true
		var prev = _mission_for(str(o["key"]))
		if prev != null and game_seconds - float(prev["at"]) < COUNTER_ORDER_WINDOW:
			superseded = true
	if superseded:
		var engaged := false
		for c in _order_units(o):
			if c.blocked or c.firing or c.in_melee:
				engaged = true
		result["delay_min"] = float(result["delay_min"]) * 1.5 + (BREAK_OFF_MIN if engaged else 0.0)
		result["counter"] = true
		result["engaged"] = engaged
		result["explain"] = str(result["explain"]) + " Order, counter-order, disorder: this changes orders he had within the hour, so he is slower by half%s." % (
			", and his troops are in contact and must break off first" if engaged else "")
	_say("%s receives the order at %s. %s" % [cmd["name"], _clock(game_seconds), result["explain"]], INF)
	queries.erase(o["key"])                         # any question he had is answered by this
	if result["response"] == "query":
		# He waits where he is and asks. If no answer comes he will act on his own reading.
		var question := _question(o, plan)
		queries[o["key"]] = {
			"order": o, "result": result, "question": question,
			"deadline": game_seconds + 2.0 * ride + (ANSWER_WRITTEN if o.get("ai", false) else QUERY_PATIENCE)}
		_say(question, game_seconds + ride, "", dispatches.about_order(o).merged({"kind": "question", "query": o["key"], "who": cmd["name"]}))
	else:
		pending.append({"at": game_seconds + float(result["delay_min"]) * 60.0, "order": o, "result": result})
		var text := command.report_text(o, result)
		if text != "":
			_say(text, game_seconds + ride, "", dispatches.about_order(o).merged({"who": cmd["name"],
				"kind": "own_way" if result["response"] in ["substitute", "partial"] else "answer"}))
	if high != null and o.get("ai", false):
		high.acknowledged(o, game_seconds + ride)
	_update_hud()


## What a commander who will not act without asking sends back.
func _question(o: Dictionary, plan: Dictionary) -> String:
	var who: String = o["to"]["name"]
	var steps: Array = plan["steps"]
	if int(o["skipped"]) > 0:
		return "%s asks: this order reached me directly and not through my superior. Am I to act on it?" % who
	if steps.size() == 1 and steps[0]["task_given"] == "support" and steps[0]["entity"] != null:
		return "%s asks: am I to join %s in his fight, or stand in support behind him?" % [who, steps[0]["entity"]["commander"] if str(steps[0]["entity"]["commander"]) != "" else steps[0]["entity"]["label"]]
	if steps.size() >= 1 and steps[steps.size() - 1]["at"] == null:
		return "%s asks: your order names no objective. Where am I to go?" % who
	return "%s asks: am I to %s? I request that the order be confirmed." % [who, o["words"] if o.has("words") else o["parsed"]["summary"]]


## Turn the staff's reading into something the troops can carry out: steps with points on
## the map, limits and a reserve. A commander given a mission or more (freedom 3 to 5)
## reads the position words again against what he sees now; one given detailed steps goes
## for the places as they were named when the order was written.
func _plan_from(o: Dictionary) -> Dictionary:
	var p: Dictionary = o["parsed"]
	if int(o["level"]) >= 3 and not o.get("ai", false):
		var ctx := _build_order_ctx()
		ctx["marked"] = o.get("marked", null)
		ctx["recipient"] = ctx["by_id"].get(o.get("entity_id", ""), null)
		var again: Dictionary = parser.parse(o["text"], ctx)
		if not again["blocked"] and again["steps"].size() == p["steps"].size():
			p = again
	var plan := {"steps": [], "limits": [], "reserve": {}, "halt_first": p["halt_first"], "notes": []}
	for s in p["steps"]:
		for v in s["via"]:
			if v["at"] != null:
				plan["steps"].append({"task": "advance", "task_given": "advance", "at": v["at"], "label": v["label"],
					"partial": false, "force": "", "gaz": v.get("gaz", null), "entity": null})
		var obj = s["objective"]
		plan["steps"].append({
			"task": s["task"], "task_given": s["task"], "at": obj["at"] if obj != null else null,
			"label": obj["label"] if obj != null else "", "partial": s["partial"], "force": s["force"],
			"gaz": obj.get("gaz", null) if obj != null else null,
			"entity": obj.get("entity", null) if obj != null else null})
	for l in p["limits"]:
		var place = l["place"]
		plan["limits"].append({"kind": l["kind"], "at": place["at"] if place != null else null,
			"label": place["label"] if place != null else ""})
	if not p["reserve"].is_empty():
		var place = p["reserve"]["place"]
		plan["reserve"] = {"force": p["reserve"]["force"], "at": place["at"] if place != null else null,
			"label": place["label"] if place != null else ""}
	for s in plan["steps"]:
		if s["task"] == "support" and s["entity"] != null:
			_fill_support(s, o, plan)
	return plan


## "Support Fransecky" leaves the how to the man. His character fills the gap: a fighter
## marches in beside him, a cautious man sends part and keeps the rest back, the rest move
## up close behind and wait.
func _fill_support(s: Dictionary, o: Dictionary, plan: Dictionary) -> void:
	var cmd: Dictionary = o["to"]
	var friend: Vector2 = s["entity"]["pos"]
	var mine := Vector2.ZERO
	var units := _order_units(o)
	for c in units:
		mine += c.center
	if units.is_empty():
		return
	mine /= float(units.size())
	var bold: bool = int(cmd["aggression"]) >= 7 or cmd["traits"].has("Lion") or cmd["traits"].has("Marches to the guns")
	if bold:
		var best = null
		for c in counters:
			if c.active and c.kind != "hq" and Combat.camp(c.info["side"]) != Combat.camp(str(units[0].info["side"])):
				if best == null or c.center.distance_to(friend) < best.center.distance_to(friend):
					best = c
		if best != null:
			s["task"] = "attack"
			s["at"] = best.center
			plan["notes"].append("Aggression %d: he takes \"support\" to mean joining the fight, and attacks the enemy in front of %s." % [
				int(cmd["aggression"]), s["entity"]["label"]])
			return
	var short := (mine - friend).normalized() * 5.0 if mine.distance_to(friend) > 5.0 else Vector2.ZERO
	s["task"] = "advance"
	s["at"] = friend + short
	if int(cmd["caution"]) >= 7:
		s["partial"] = true
		s["force"] = "with half"
		plan["notes"].append("Caution %d: he sends half his force up behind %s and keeps the rest back." % [
			int(cmd["caution"]), s["entity"]["label"]])
	else:
		plan["notes"].append("He moves up close behind %s and waits to be called on." % s["entity"]["label"])


## A commander who misreads an order gets something in it wrong: the place, a clause, or
## the scale. Changes the plan and returns the umpire's note. The player is not told.
func _misread(plan: Dictionary) -> String:
	var steps: Array = plan["steps"]
	var kinds: Array = []
	var named: Array = []
	for s in steps:
		if s["gaz"] != null and not parser.confusable(s["gaz"]).is_empty():
			named.append(s)
	if not named.is_empty():
		kinds.append("place")
	if not plan["limits"].is_empty() or not plan["reserve"].is_empty() or steps.size() > 1:
		kinds.append("clause")
	var scaled: bool = not plan["reserve"].is_empty()
	for s in steps:
		if s["partial"]:
			scaled = true
	if scaled:
		kinds.append("scale")
	if kinds.is_empty():
		# Nothing in the order to confuse: he simply goes astray, as in the earlier builds.
		for i in range(steps.size() - 1, -1, -1):
			if steps[i]["at"] != null:
				steps[i]["at"] = steps[i]["at"] + Vector2.from_angle(command.rng.randf() * TAU) * command.rng.randf_range(10.0, 25.0)
				return "Misread: he goes astray, 1 to 2.5 km off the mark."
		return "Misread, but there was nothing in the order to get wrong."
	match str(kinds[command.rng.randi_range(0, kinds.size() - 1)]):
		"place":
			var s: Dictionary = named[command.rng.randi_range(0, named.size() - 1)]
			var options: Array = parser.confusable(s["gaz"])
			var other: Dictionary = options[command.rng.randi_range(0, options.size() - 1)]
			var was: String = s["label"]
			s["at"] = other["at"]
			s["label"] = str(other["name"])
			s["gaz"] = other
			return "Misread, wrong place: he takes \"%s\" for %s." % [was, other["name"]]
		"clause":
			var drops: Array = []
			for i in plan["limits"].size():
				drops.append(["limit", i])
			if not plan["reserve"].is_empty():
				drops.append(["reserve", 0])
			for i in steps.size() - 1:
				drops.append(["step", i])
			var pick: Array = drops[command.rng.randi_range(0, drops.size() - 1)]
			match str(pick[0]):
				"limit":
					var gone: Dictionary = plan["limits"][pick[1]]
					plan["limits"].remove_at(pick[1])
					return "Misread, dropped clause: he loses the limit \"%s\"." % (
						("do not go beyond " + str(gone["label"])) if gone["kind"] == "not_beyond" else str(gone["kind"]))
				"reserve":
					plan["reserve"] = {}
					return "Misread, dropped clause: he keeps no reserve."
				_:
					var gone: Dictionary = steps[pick[1]]
					steps.remove_at(pick[1])
					return "Misread, dropped clause: he leaves out the step \"%s %s\"." % [gone["task"], gone["label"]]
		_:
			for s in steps:
				s["partial"] = false
				s["force"] = ""
			plan["reserve"] = {}
			return "Misread, wrong scale: he commits his whole force and keeps nothing back."
	return ""


func _mission_for(key: String) -> Variant:
	for m in missions:
		if str(m["key"]) == key or str(m["key"]).begins_with(key + ">"):
			return m
	return null


func _missions_for(key: String) -> Array:
	var out: Array = []
	for m in missions:
		if str(m["key"]) == key or str(m["key"]).begins_with(key + ">"):
			out.append(m)
	return out


## How many units a phrase such as "with two battalions" or "the rest" means, out of n.
func _force_count(text: String, units: Array) -> int:
	var n := units.size()
	if n <= 1:
		return n
	var words := {"a": 1, "one": 1, "two": 2, "three": 3, "four": 4, "five": 5, "six": 6, "seven": 7, "eight": 8, "nine": 9, "ten": 10}
	var count := -1
	for w in text.split(" ", false):
		if words.has(w):
			count = int(words[w])
		elif w.is_valid_int():
			count = int(w)
	if count < 0 or text.contains("half") or text.contains("part"):
		return clampi(int(round(n / 2.0)), 1, n - 1)
	if text.contains("battalion") and units[0].parent_counter == null:
		# The units are brigades: work out how many brigades that many battalions come to.
		var per := 0.0
		for c in units:
			per += float(c.info.get("battalion_count", 0))
		per = maxf(1.0, per / n)
		count = int(round(count / per))
	return clampi(count, 1, n - 1)


## The commander's decision time is up: his troops do what he made of the order.
func _execute(o: Dictionary, result: Dictionary) -> void:
	var was = _reporting
	_reporting = o
	_carry_out(o, result)
	_reporting = was


func _carry_out(o: Dictionary, result: Dictionary) -> void:
	var response: String = result["response"]
	var plan: Dictionary = result["plan"]
	if response == "query" or response == "ignore":
		return
	if high != null and not o.has("unit") and high.thinks(str(o["key"])):
		high.receive(o, result)                     # an army commander: the order becomes his task, and he writes his own
		return
	# A single brigade told to send some battalions and keep the rest back has to deploy them.
	var wants_split: bool = not plan["reserve"].is_empty()
	for s in plan["steps"]:
		if s["partial"]:
			wants_split = true
	if o.has("unit") and is_instance_valid(o["unit"]) and o["unit"].active and wants_split \
			and o["unit"].info.get("battalions", []).size() > 1 and response != "substitute":
		_break_down(o["unit"], true)
	var units: Array = []
	# A broken brigade is past attacking or advancing, but its brigadier is taking it out of
	# the fight: battalions he has in hand go where an order to withdraw sends them.
	var back_only: bool = not plan["steps"].is_empty()
	for s in plan["steps"]:
		if str(s["task"]) != "withdraw":
			back_only = false
	for c in _order_units(o):
		if c.morale_state < Combat.RETREATING and (back_only or not combat.brigade_of(c).broken):
			units.append(c)                         # broken troops are past obeying
	if not o.has("unit"):
		# Troops acting on a direct order from above, of which their superior had a copy,
		# are left to it: he knows not to give them something else.
		for m in missions:
			if m.get("copied", false) and not m["done"] and str(m["key"]) != str(o["key"]):
				for c in m["main"] + m["reserve"]:
					units.erase(c)
	if units.is_empty():
		return
	if combat.reactions != null and not plan["steps"].is_empty():
		# An order ends whatever the units were doing on their own, and "hold" at a low
		# freedom level ties them to the spot.
		combat.reactions.note_order(units, "hold" if response == "substitute" else str(o["task"]), int(o["level"]))
	if response == "exceed" and not plan["steps"].is_empty():
		_send_report(o["to"]["name"], _mid_of(units), "I judge the moment favourable and mean to press on beyond %s." % (
			plan["steps"][plan["steps"].size() - 1]["label"]), 0.0, "", {}, "own_way")
	for nt in plan["notes"]:
		_say("%s: %s" % [o["to"]["name"], nt], INF)
	var prev = _mission_for(str(o["key"]))
	if plan["steps"].is_empty():
		# No task in it: the new limits and reserve are added to what he is doing already.
		if prev != null:
			for pm in _missions_for(str(o["key"])):
				pm["plan"]["limits"].append_array(plan["limits"])
				for c in pm["moving"]:
					if is_instance_valid(c) and c.has_order:
						c.order_march(_within_limits(pm, c.order_target))
						if _forbids_attack(pm):
							c.stance = "advance"
		else:
			missions.append({"key": o["key"], "order": o, "plan": plan, "at": game_seconds, "step": 0, "subsets": {},
				"moving": [], "main": units, "reserve": [], "origin": Vector2.ZERO, "done": true, "response": response})
		return
	if result.get("counter", false):
		for c in units:
			if c.has_order or c.blocked or c.firing:
				c.disordered = true                 # order, counter-order, disorder
			if result.get("engaged", false) and (c.blocked or c.in_melee) and command.dice2() <= 5 \
					and c.morale_state < Combat.SHAKEN:
				c.morale_state = Combat.SHAKEN      # breaking off under fire shakes them
			c.dirty = true
	# The new order takes these troops out of whatever they were doing before.
	for m in missions.duplicate():
		if str(m["key"]) == str(o["key"]) or str(m["key"]).begins_with(str(o["key"]) + ">"):
			missions.erase(m)
			continue
		for c in units:
			m["moving"].erase(c)
			m["main"].erase(c)
			m["reserve"].erase(c)
	if response == "substitute":
		for c in units:
			c.halt()
		return
	var mid := Vector2.ZERO
	for c in units:
		mid += c.center
	mid /= float(units.size())
	var steps: Array = plan["steps"]
	var goal := mid
	for s in steps:
		if s["at"] != null:
			goal = s["at"]
	var main: Array = units.duplicate()
	var reserve: Array = []
	if response == "partial" and main.size() > 1:   # the nearer half goes, the rest stays
		main.sort_custom(func(a, b): return a.center.distance_to(goal) < b.center.distance_to(goal))
		reserve = main.slice(int(ceil(main.size() / 2.0)))
		main = main.slice(0, int(ceil(main.size() / 2.0)))
	# Partial steps: the nearest units go, the others stand fast or form the reserve.
	var subsets := {}
	for i in steps.size():
		var s: Dictionary = steps[i]
		if s["partial"] and main.size() > 1 and s["at"] != null:
			var at: Vector2 = s["at"]
			var near: Array = main.duplicate()
			near.sort_custom(func(a, b): return a.center.distance_to(at) < b.center.distance_to(at))
			subsets[i] = near.slice(0, _force_count(str(s["force"]), main))
	if not plan["reserve"].is_empty() and main.size() > 1:
		var held: Array = []
		if not subsets.is_empty():
			for c in main:
				var used := false
				for i in subsets:
					if subsets[i].has(c):
						used = true
				if not used:
					held.append(c)
		else:
			var far: Array = main.duplicate()
			far.sort_custom(func(a, b): return a.center.distance_to(goal) > b.center.distance_to(goal))
			var want := str(plan["reserve"]["force"])
			var n := maxi(1, main.size() / 3)
			if want != "" and want != "rest" and want != "remainder":
				n = _force_count(want, main)
			held = far.slice(0, n)
		for c in held:
			main.erase(c)
			reserve.append(c)
		var at = plan["reserve"]["at"]
		for c in held:
			c.stance = "advance"
			c.blocked = false
			if at != null:
				c.order_march(at + (c.center - mid) * 0.3)
			else:
				c.halt()
	# Passing the order down. A commander of several formations does not move his brigades
	# himself: he rewrites the order for each subordinate in his own manner. Each of them
	# may be slower than the rest, may misread it, and a limit may be lost in the retelling.
	# Only this one level is played out; below it the formation moves as a body.
	var groups := _subordinates(o, main)
	if groups.size() <= 1:
		var m := {"key": o["key"], "order": o, "plan": plan, "at": game_seconds, "step": -1, "moving": [],
			"main": main, "reserve": reserve, "subsets": subsets, "origin": mid, "done": false, "response": response,
			"start_at": game_seconds, "offset": Vector2.ZERO, "copied": o.get("copied", false), "cmd": o["to"]}
		missions.append(m)
		_next_step(m)
		return
	var cmd: Dictionary = o["to"]
	var impetuous: bool = int(cmd["aggression"]) >= 7 or cmd["traits"].has("Lion")
	var methodical: bool = not impetuous and (int(cmd["caution"]) >= 6 or cmd["traits"].has("By the book"))
	var style := "in his usual manner"
	if impetuous:
		style = "impetuously, as \"go in and attack\""
	elif methodical:
		style = "methodically, with a task and a stop line for each"
	_say("%s passes the order down %s." % [cmd["name"], style], INF)
	# His staff gives each subordinate his part and his place: line, reserve, guns, cavalry (scripts/staff.gd).
	var allot: Array = []
	if staff_on and staff != null:
		allot = staff.allot_groups(o, plan, groups, mid, not reserve.is_empty() or not plan["reserve"].is_empty())
	var first := true
	var gi := -1
	for g in groups:
		gi += 1
		var sub: Dictionary = g["cmd"]
		var child: Dictionary = plan.duplicate(true)
		var notes := PackedStringArray()
		# Limits in the retelling: kept by a methodical man, at risk with an impetuous one.
		var keep := 1.0 if methodical else (0.5 if impetuous else 0.85)
		for i in range(child["limits"].size() - 1, -1, -1):
			if command.rng.randf() > keep:
				notes.append("the limit at %s is lost in the retelling" % (
					child["limits"][i]["label"] if str(child["limits"][i]["label"]) != "" else "\"do not attack\""))
				child["limits"].remove_at(i)
		if impetuous and not child["steps"].is_empty():
			var last_step: Dictionary = child["steps"][child["steps"].size() - 1]
			if last_step["task"] != "attack" and last_step["at"] != null and last_step["task"] != "hold" and last_step["task"] != "withdraw":
				last_step["task"] = "attack"
				notes.append("\"%s\" becomes \"attack\"" % last_step["task_given"])
		var check := command.relay_check(sub, int(o.get("clauses", 1)), bool(o["intent"]))
		if not check["understood"]:
			notes.append(_misread(child).to_lower().trim_suffix("."))
		var wait: float = maxf(0.0, 6.0 - float(sub["energy"])) * 120.0 + (0.0 if first else command.rng.randf_range(0.0, 300.0))
		first = false
		var gsub := {}
		for i in subsets:
			var part: Array = []
			for c in subsets[i]:
				if g["units"].has(c):
					part.append(c)
			gsub[i] = part
		var m := {"key": "%s>%s" % [o["key"], g["label"]], "order": o, "plan": child, "at": game_seconds, "step": -1,
			"moving": [], "main": g["units"], "reserve": [], "subsets": gsub, "origin": mid, "done": false,
			"response": response, "start_at": game_seconds + wait,
			"offset": allot[gi]["offset"] if not allot.is_empty() else _mid_of(g["units"]) - mid,
			"role": allot[gi]["role"] if not allot.is_empty() else "line",
			"copied": o.get("copied", false), "cmd": sub}
		missions.append(m)
		if not allot.is_empty():
			staff.adopt(str(o["key"]), m)
		_say("  %s to %s (%s): %s%s. Moves in %d min." % [
			cmd["name"], g["label"], sub["name"] if str(sub["key"]) != str(cmd["key"]) else "under his own hand", _plan_line(child),
			("; " + "; ".join(notes)) if not notes.is_empty() else "", int(round(wait / 60.0))], INF)
	if not reserve.is_empty():
		missions.append({"key": "%s>reserve" % o["key"], "order": o, "plan": {"steps": [], "limits": [], "reserve": {}, "notes": []},
			"at": game_seconds, "step": 0, "moving": [], "main": [], "reserve": reserve, "subsets": {}, "origin": mid,
			"done": true, "response": response, "start_at": game_seconds, "offset": Vector2.ZERO, "copied": false})


## One line on what a subordinate was told, for the umpire's notes.
func _plan_line(plan: Dictionary) -> String:
	var parts := PackedStringArray()
	for s in plan["steps"]:
		var verb: String = {"advance": "march to", "form": "form up at", "withdraw": "withdraw to"}.get(s["task"], s["task"])
		parts.append(("%s %s" % [verb, s["label"]]).strip_edges())
	var text := ", then ".join(parts) if not parts.is_empty() else "no task"
	for l in plan["limits"]:
		text += "; stop line %s" % l["label"] if l["kind"] == "not_beyond" else "; not to attack"
	return text


## The formations directly under the recipient that take part, each with its commander.
## A brigade, or a formation with only one part, has nobody to pass the order to.
func _subordinates(o: Dictionary, units: Array) -> Array:
	if o.has("unit"):
		return []
	var prefix: Array = o["prefix"]
	var by := {}
	var order: Array = []
	for c in units:
		var top: Counter = c if c.parent_counter == null else c.parent_counter
		var depth := prefix.size()
		while depth < top.path.size() and str(top.path[depth]) == "":
			depth += 1
		var label := str(top.info["name"])
		var sub_prefix: Array = []
		if depth < top.path.size():
			sub_prefix = top.path.slice(0, depth + 1)
			label = str(top.path[depth])
			if label.contains(" ("):
				label = label.substr(0, label.find(" ("))
		if not by.has(label):
			var sub := command.commander_for(sub_prefix, top.info["side"]) if not sub_prefix.is_empty() \
				else command.unit_commander(top.info, top.leader)
			by[label] = {"label": label, "cmd": sub, "units": []}
			order.append(label)
		by[label]["units"].append(c)
	var out: Array = []
	for label in order:
		out.append(by[label])
	return out


func _forbids_attack(m: Dictionary) -> bool:
	for l in m["plan"]["limits"]:
		if l["kind"] == "no_attack":
			return true
	return false


## Pull a march target back to any "do not go beyond" line in the order. The line runs
## through the named place, square to the way the troops came.
func _within_limits(m: Dictionary, t: Vector2) -> Vector2:
	var out := t
	var origin: Vector2 = m["origin"]
	for l in m["plan"]["limits"]:
		if l["kind"] != "not_beyond" or l["at"] == null:
			continue
		var at: Vector2 = l["at"]
		if at.distance_to(origin) < 0.5:
			continue
		var d := (at - origin).normalized()
		var over := (out - at).dot(d)
		if over > 0.0:
			out -= d * over
	return out


## Start the next step of an order that is being carried out, or finish it.
func _next_step(m: Dictionary) -> void:
	var steps: Array = m["plan"]["steps"]
	while true:
		m["step"] = int(m["step"]) + 1
		var i: int = m["step"]
		if i >= steps.size():
			m["done"] = true
			m["moving"] = []
			return
		var s: Dictionary = steps[i]
		var units: Array = []
		for c in (m["subsets"][i] if m["subsets"].has(i) else m["main"]):
			if is_instance_valid(c) and c.active and c.morale_state < Combat.RETREATING:
				units.append(c)
		if units.is_empty():
			continue
		if s["at"] == null:
			if s["task"] == "hold":
				for c in units:
					c.halt()
			continue
		var mid := Vector2.ZERO
		for c in units:
			mid += c.center
		mid /= float(units.size())
		# A subordinate formation keeps its place in the whole: left of the line stays left.
		var target: Vector2 = s["at"] + m.get("offset", Vector2.ZERO)
		var last := i == steps.size() - 1
		if last and m["response"] == "exceed":      # presses on 1.5 km past the objective
			target += (target - mid).normalized() * 15.0
		# His staff allots the troops to the step: line, reserve, guns, cavalry (scripts/staff.gd).
		var allot := {}
		if staff_on and staff != null:
			allot = staff.deploy(m, s, units, target)
		for c in units:
			var slot: Dictionary = allot.get(c, {})
			var t := _within_limits(m, slot["at"] if not slot.is_empty() else target + (c.center - mid))
			t.x = clampf(t.x, 0.0, terrain.size.x)
			t.y = clampf(t.y, 0.0, terrain.size.y)
			if m["response"] == "judgement" and c.kind == "infantry" and not combat.in_march_column(c) and c.center.distance_to(t) > 10.0:
				c.deploy_ratio = c.frontage / c.depth   # marches in column, deploys again on arrival
				c.set_shape(0.35)
			var attacking: bool = s["task"] == "attack" or (last and m["response"] == "exceed")
			if (not slot.is_empty() and str(slot["role"]) != "line") or str(m.get("role", "line")) != "line":
				attacking = false                       # the reserve, the guns and the cavalry do not storm
			c.stance = "attack" if attacking and not _forbids_attack(m) else "advance"
			# A formation in contact that is told to withdraw has to break off first (combat.gd).
			c.withdrawing = s["task"] == "withdraw"
			if not (c.withdrawing and c.blocked):
				c.blocked = false
			c.order_march(t)
		m["moving"] = units
		return


## Orders in several steps: when everyone on the present step has arrived, start the next.
func _tick_missions() -> void:
	for m in missions.duplicate():
		if m["done"]:
			if game_seconds - float(m["at"]) > COUNTER_ORDER_WINDOW and m["plan"]["limits"].is_empty():
				missions.erase(m)
			continue
		if game_seconds < float(m.get("start_at", 0.0)):
			continue                                # his subordinate has not got the order moving yet
		if m.get("staff_wait", false):
			continue                                # he has halted short of his objective and waits for support
		var marching := false
		for c in m["moving"]:
			if is_instance_valid(c) and c.active and c.has_order and c.morale_state < Combat.RETREATING:
				marching = true
		if not marching:
			_next_step(m)
	if staff != null:
		staff.tick()
	if high != null:
		high.tick()
	_tick_order_reports()
	_tick_routine_reports()


## A fast rider goes after the last courier still on the road, to bring the order back.
func _recall_courier() -> void:
	var target = null
	for cr in couriers:
		if not cr.has("chase") and not cr.has("copy_for") and not cr["order"].get("ai", false):
			target = cr
	if target == null:
		_say("No courier of yours is on the road.")
		return
	for cr in couriers:
		if cr.has("chase") and cr["chase"] == target:
			_say("A rider is already after that courier.")
			return
	var seat: Counter = seat_hq[player_side]
	var node := _courier_node(Color(0.2, 0.9, 1.0), seat.center)
	couriers.append({"node": node, "pos": seat.center, "chase": target})
	_say("A fast rider leaves to recall the order to %s." % target["order"]["to"]["name"])


func _courier_node(colour: Color, at: Vector2) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = colour
	mat.no_depth_test = true
	mat.render_priority = 5
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.scale = Vector3.ONE * cam.size * 0.012
	node.position = terrain.point(at.x, at.y, 0.5)
	add_child(node)
	return node


func _order_units(o: Dictionary) -> Array:
	var units: Array = []
	if o.has("unit"):
		var unit = o["unit"]
		if is_instance_valid(unit):
			if unit.active:
				units.append(unit)
			else:
				units.append_array(unit.sub_counters)
		return units
	for c in counters:
		if c.active and _under(c, o["prefix"]) and str(c.info.get("seat", "")) == "":
			units.append(c)
	return units


## A marching unit heading for an enemy stops in front of him: it fires, or assaults at the next
## pulse. Infantry that can see him stops at the effective range of its own rifles; troops that
## come on him unseen stop at 100 m.
func _check_contacts() -> void:
	for c in counters:
		if not c.active or not c.has_order or c.blocked or c.kind == "hq":
			continue
		if c.morale_state >= Combat.RETREATING:
			continue
		var e = combat.nearest_enemy(c, counters, false)
		# Cavalry ordered to attack pulls up 250 m off so that it has room to charge.
		if e == null:
			continue
		var halt_at := 2.5 if c.kind == "cavalry" and c.stance == "attack" else 1.0
		if c.kind == "infantry" and combat.gap(c, e) <= combat.storm_reach(c) and combat.sees_now(c, e):
			halt_at = combat.storm_reach(c)
		if combat.gap(c, e) > halt_at:
			continue
		if (c.march_aim() - c.center).dot(e.center - c.center) > 0.0:    # only when heading for him
			c.blocked = true


# ---------------------------------------------------------------- reports ----

## A commander's account of his situation, in his own voice. His count of the enemy is only
## as good as his staff, and runs high when he is hard pressed.
func _situation(units: Array, cmd: Dictionary) -> Dictionary:
	var mine: Array = []
	for c in units:
		if is_instance_valid(c) and c.active and c.kind != "hq":
			mine.append(c)
	if mine.is_empty():
		return {"text": "", "engaged": false, "loss": 0.0}
	var men := 0
	var start := 0
	var engaged := 0
	var marching := 0
	var shaken := 0
	var gone := 0
	var dry := 0
	var mid := Vector2.ZERO
	var fight_mid := Vector2.ZERO
	for c in mine:
		men += c.men
		start += c.men_start
		mid += c.center
		if c.firing or c.blocked or c.in_melee or c.lost_pulse > 0:
			engaged += 1
			fight_mid += c.center
		elif c.has_order:
			marching += 1
		if c.morale_state >= Combat.RETREATING or combat.brigade_of(c).broken:
			gone += 1
		elif c.morale_state == Combat.SHAKEN:
			shaken += 1
		if combat.ammo_of(c) >= 2:
			dry += 1
	mid /= float(mine.size())
	if engaged > 0:
		fight_mid /= float(engaged)
	var loss := 1.0 - float(men) / float(maxi(1, start))
	var camp := Combat.camp(str(mine[0].info["side"]))
	# The enemy he can make out: within 2 km of where he is fighting, or of his centre.
	var look := fight_mid if engaged > 0 else mid
	var foe_men := 0
	var foe_mid := Vector2.ZERO
	var foes := 0
	for c in counters:
		if c.active and c.kind != "hq" and Combat.camp(str(c.info["side"])) != camp and c.center.distance_to(look) <= 20.0:
			foe_men += c.men
			foe_mid += c.center
			foes += 1
	var parts := PackedStringArray()
	var where := parser.near_name(look)
	var unit_word := "brigades" if mine[0].parent_counter == null else "battalions"
	if engaged > 0 and foes == 0:
		parts.append("I am under fire near %s from guns I cannot place" % where)
	elif engaged > 0:
		parts.append("I am engaged near %s" % where)
	elif marching > 0:
		parts.append("I am on the march, my centre near %s" % where)
	else:
		parts.append("I stand near %s" % where)
	var loss_words := ""
	if loss >= 0.3:
		loss_words = "with very heavy loss"
	elif loss >= 0.15:
		loss_words = "with heavy loss"
	elif loss >= 0.05:
		loss_words = "with some loss"
	if loss_words != "":
		parts[0] += " " + loss_words
	parts[0] += "."
	if gone > 0 and mine.size() > 1:
		parts.append("%d of my %d %s %s out of the fight." % [gone, mine.size(), unit_word, "is" if gone == 1 else "are"])
	elif gone > 0:
		parts.append("My command is out of the fight.")
	elif shaken > 0 and mine.size() > 1:
		parts.append("%d of my %s %s shaken." % [shaken, unit_word, "is" if shaken == 1 else "are"])
	elif shaken > 0:
		parts.append("My men are shaken.")
	var guess := 0.0
	var foe_near := ""
	if foes > 0:
		foe_mid /= float(foes)
		foe_near = parser.near_name(foe_mid)
		var staff := float(cmd.get("staff", 5))
		var pressure := clampf(loss * 2.0 + float(gone) / float(mine.size()), 0.0, 1.0)
		var factor := 1.0 + (10.0 - staff) * 0.05 * command.rng.randf_range(-0.6, 1.4) + pressure * command.rng.randf_range(0.2, 0.8)
		guess = float(foe_men) * maxf(0.5, factor)
		var size := "the greater part of his army"
		if guess < 1500.0:
			size = "a few battalions"
		elif guess < 4000.0:
			size = "about a brigade"
		elif guess < 9000.0:
			size = "about a division"
		elif guess < 22000.0:
			size = "about a corps"
		elif guess < 45000.0:
			size = "at least two corps"
		parts.append("The enemy before me by %s is %s, some %s men." % [
			foe_near, size, _thousands(guess)])
	elif engaged == 0:
		parts.append("No enemy is in sight.")
	if dry > 0:
		parts.append("Ammunition is running short.")
	var need := engaged > 0 and (gone > 0 or loss >= 0.25 or (guess > float(men) * 1.5 and shaken > 0))
	if need:
		parts.append("I request support.")
	return {"text": " ".join(parts), "engaged": engaged > 0, "loss": loss, "need": need, "gone": gone,
		"of": mine.size(), "bodies": unit_word, "shaken": shaken, "marching": marching > 0, "dry": dry > 0,
		"where": where, "foe": _thousands(guess) if foes > 0 else "", "foe_near": foe_near, "who": str(cmd["name"])}


func _thousands(n: float) -> String:
	var k := int(round(n / 1000.0)) * 1000
	if k <= 0:
		return "%d" % (int(round(n / 100.0)) * 100)
	var s := str(k)
	return s.substr(0, s.length() - 3) + ",000"


## Send a report from a commander back to the player. It carries the time it was written
## and arrives when a courier could bring it. `facts` is the account of his situation it was
## written from (_situation), for the ranking of the dispatches and the state of the army.
func _send_report(cmd_name: String, from: Vector2, body: String, extra_delay: float = 0.0, tag: String = "", about: Dictionary = {},
		kind: String = "state", facts: Dictionary = {}) -> void:
	if body == "":
		return
	if _reporting != null and _reporting.get("ai", false):
		# The order came from a headquarters the computer plays: the report rides to it.
		var o: Dictionary = _reporting
		var to: Counter = o["from"]
		_say("%s to %s, written %s. %s" % [cmd_name, to.info["name"], _clock(game_seconds + extra_delay), body], INF)
		if high != null and is_instance_valid(to):
			high.report(o, cmd_name, body, tag, game_seconds + extra_delay + from.distance_to(to.center) / COURIER_SPEED)
		return
	var seat: Counter = seat_hq[player_side]
	if about.is_empty() and _reporting != null:
		about = dispatches.about_order(_reporting)
	if not about.is_empty():
		about = about.merged({"kind": kind, "facts": facts, "body": body, "who": cmd_name}, true)
	_say("%s to %s, written %s. %s" % [cmd_name, seat.info["name"], _clock(game_seconds + extra_delay), body],
		game_seconds + extra_delay + from.distance_to(seat.center) / COURIER_SPEED, "", about)


func _mid_of(units: Array) -> Vector2:
	var mid := Vector2.ZERO
	var n := 0
	for c in units:
		if is_instance_valid(c):
			mid += c.center
			n += 1
	return mid / float(maxi(1, n))


## Reports that follow from an order: on meeting the enemy, on needing help, and on finishing.
func _tick_order_reports() -> void:
	var by_key := {}
	for m in missions:
		var key := str(m["key"]).get_slice(">", 0)
		if not by_key.has(key):
			by_key[key] = []
		by_key[key].append(m)
	for key in by_key:
		var ms: Array = by_key[key]
		var o: Dictionary = ms[0]["order"]
		_reporting = o
		if o.get("silent", false):
			continue
		var st: Dictionary = report_state.get(key, {})
		if st.get("order", null) != o:
			st = {"order": o, "contact": false, "done": false, "help_at": -INF}
			report_state[key] = st
		var units: Array = []
		var all_done := true
		var has_steps := false
		for m in ms:
			units.append_array(m["main"])
			units.append_array(m["reserve"])
			if not m["done"]:
				all_done = false
			if not m["plan"]["steps"].is_empty():
				has_steps = true
		if not has_steps:
			continue
		var cmd: Dictionary = o["to"]
		var sit := _situation(units, cmd)
		if sit["text"] == "":
			continue
		var from := _mid_of(units)
		if sit["engaged"] and not st["contact"]:
			st["contact"] = true
			_send_report(cmd["name"], from, "I have met the enemy. " + sit["text"], 0.0, "", {}, "met", sit)
		elif sit.get("need", false) and game_seconds - float(st["help_at"]) > 1800.0:
			st["help_at"] = game_seconds
			_send_report(cmd["name"], from, sit["text"], 0.0, "", {}, "state", sit)
		if all_done and not st["done"]:
			st["done"] = true
			_send_report(cmd["name"], from, "Your order is carried out. " + sit["text"], 0.0, "", {}, "done", sit)
	_reporting = null


## Routine reports. Only the commanders directly under the player report to him, each for
## his whole command, and only when something has changed. Energetic commanders with good
## staffs write more often.
func _tick_routine_reports() -> void:
	var groups := direct_groups()
	for key in groups:
		var g: Dictionary = groups[key]
		if g["cmd"].is_empty() or (g["unit"] != null and not battle_on):
			continue                                # no commander of his own at this level
		var cmd: Dictionary = g["cmd"]
		var every := (100.0 - 5.0 * float(cmd["energy"])) * 60.0       # 50 to 95 minutes
		var st: Dictionary = routine_state.get(key, {"next": START_SECONDS + every * command.rng.randf_range(0.5, 1.0), "sig": "", "bad": 0})
		routine_state[key] = st
		var about: Dictionary = dispatches.about_unit(g["unit"]) if g["unit"] != null \
			else dispatches.about_formation(g["prefix"], str(g["side"]), _mid_of(g["units"]))
		# In trouble he does not wait for the hour: he writes when it begins, and when it grows worse.
		var bad := _trouble(g["units"]) if battle_on else 0
		if bad > int(st["bad"]):
			st["bad"] = bad
			var cry := _situation(g["units"], cmd)
			if cry["text"] != "":
				st["next"] = game_seconds + every
				st["sig"] = ""
				_send_report(cmd["name"], _mid_of(g["units"]), cry["text"], REPORT_WRITTEN, "", about, "state", cry)
			continue
		if game_seconds < float(st["next"]):
			continue
		st["next"] = game_seconds + every
		var sit := _situation(g["units"], cmd)
		# Nothing new to say: no courier is wasted on it. In a battle a man who is fighting always has news.
		var where := parser.near_name(_mid_of(g["units"]))
		var sig := "%s|%s|%d|%d" % [where, str(sit["engaged"]), int(float(sit["loss"]) * 10.0), int(sit.get("gone", 0))]
		if sit["text"] == "" or (sig == str(st["sig"]) and not (battle_on and sit["engaged"])):
			continue
		st["sig"] = sig
		_send_report(cmd["name"], _mid_of(g["units"]), sit["text"], 0.0, "", about, "state", sit)


## The formations and units directly under the player, in the order of the scenario, each with
## its troops: key -> {"prefix", "side", "units", "unit", "cmd"}. A formation without a headquarters
## of its own stands aside for the divisions in it. "unit" is set where a single unit answers to
## the player directly; "cmd" is empty where nobody is named to report.
func direct_groups() -> Dictionary:
	var seat: Counter = seat_hq[player_side]
	var under: Array = Array(str(seat.info["hq_of"]).split("|"))
	var top := under.size() == 1 and _top_level_seat(seat)
	var depth := 1 if top else under.size() + 1
	var groups := {}
	for c in counters:
		if not c.active or c.kind == "hq" or c.parent_counter != null or _command_side(c.info["side"]) != player_side:
			continue
		if not top and not _under(c, under):
			continue
		var key := ""
		var at := 0
		for i in range(depth, c.path.size() + 1):
			if str(c.path[i - 1]) == "":
				continue
			var k := Command.key_of(c.path.slice(0, i))
			if at == 0 or scenario["commanders"].has(k):
				key = k
				at = i
			if scenario["commanders"].has(k):
				break
		if key == str(seat.info["hq_of"]):
			continue
		if at == 0:
			key = "u%d" % c.uid
		if not groups.has(key):
			var cmd := {}
			if at == 0:
				cmd = command.unit_commander(c.info, c.leader)
			elif scenario["commanders"].has(key):
				cmd = command.commander_for(c.path.slice(0, at), c.info["side"])
			groups[key] = {"prefix": c.path.slice(0, at) if at > 0 else c.path, "side": c.info["side"], "units": [],
				"unit": c if at == 0 else null, "cmd": cmd}
		groups[key]["units"].append(c)
	return groups


## How badly a command stands, as steps its commander would write about: one for each unit out of
## the fight and for each tenth of its men lost, while it is in action. 0 when all is well.
func _trouble(units: Array) -> int:
	var men := 0
	var start := 0
	var gone := 0
	var engaged := false
	for c in units:
		if not is_instance_valid(c) or not c.active or c.kind == "hq":
			continue
		men += c.men
		start += c.men_start
		engaged = engaged or c.firing or c.blocked or c.in_melee or c.lost_pulse > 0
		if c.morale_state >= Combat.RETREATING or combat.brigade_of(c).broken:
			gone += 1
	if not engaged:
		return 0
	return gone + int(10.0 * (1.0 - float(men) / float(maxi(1, start))))


## True when the player's seat is above every army (the Royal Headquarters), false when it
## is itself an army headquarters (Benedek), whose subordinates are its corps.
func _top_level_seat(seat: Counter) -> bool:
	for c in counters:
		if c != seat and c.kind != "hq" and _command_side(c.info["side"]) == player_side and str(c.path[0]) == str(seat.path[0]):
			return false
	return true


## Combat reports ride back to the player like any other message; the enemy's stay with the umpire.
func _collect_combat_reports() -> void:
	var seat: Counter = seat_hq[player_side]
	for e in combat.events:
		var unit = e["unit"]
		# The player hears of single units only when a commander falls or a brigade breaks;
		# the rest reaches him in his subordinates' reports, and all of it is in the umpire's notes.
		var weighty: bool = e.has("leader_lost") or e.has("order_dead") or e.has("alarm") or e.has("reaction") \
			or str(e["text"]).contains("is broken")
		if history != null:
			history.note_event(e)
		var about: Dictionary = dispatches.about_event(e)
		if weighty and commands(unit):
			_say(e["text"], game_seconds + unit.center.distance_to(seat.center) / COURIER_SPEED, "combat", about)
		else:
			_say(e["text"], INF, "combat", about)
		if e.has("leader_lost"):
			# Orders he was weighing pass to his successor, who needs time to pick them up.
			# A general is known by his formation's key; a brigadier (empty key) by his brigade.
			for ex in pending:
				var his: bool = str(ex["order"]["key"]) == str(e["leader_lost"])
				if str(e["leader_lost"]) == "":
					his = ex["order"].get("unit", null) == unit
				if his:
					ex["at"] = float(ex["at"]) + SUCCESSION_DELAY
		if e.has("order_dead"):
			# A broken brigade's order is dead, and so is any order still on its way down to it.
			for ex in pending.duplicate():
				if ex["order"].get("unit", null) == e["order_dead"]:
					pending.erase(ex)
	combat.events.clear()
	_update_hud()


# ----------------------------------------------------------- the battle ----

## True when the player's seat commands the unit: his whole side for Moltke or Benedek, the
## troops under his own headquarters for an army or corps commander.
func commands(c) -> bool:
	return _commands_prefix(c.path, str(c.info["side"]))


func _commands_prefix(prefix: Array, side: String) -> bool:
	if _command_side(side) != player_side:
		return false
	if seat_all:
		return true
	return prefix.size() >= seat_prefix.size() and prefix.slice(0, seat_prefix.size()) == seat_prefix


## The commanders between the player and the recipient whom an order passes over. Those
## above the player's own seat (a corps commander's army commander) are not among them.
func _bypassed(prefix: Array, own_key: String) -> Array:
	var seat_key := str(seat_hq[player_side].info["hq_of"])
	var out: Array = []
	for sk in command.skipped_names(prefix, own_key, seat_key):
		if seat_all or str(sk["key"]).begins_with(seat_key + "|"):
			out.append(sk)
	return out


func _hiding() -> bool:
	return battle_on and fog and not true_view


## Every headquarters is a seat the player can take: [{"hq", "label", "top"}], Prussia first.
func seats() -> Array:
	var out: Array = []
	for camp in ["prussia", "austria"]:
		for c in counters:
			if c.kind != "hq" or _command_side(c.info["side"]) != camp:
				continue
			var top: bool = str(c.info["seat"]) != ""
			var what := str(c.info["hq_of"]).get_slice("|", str(c.info["hq_of"]).get_slice_count("|") - 1)
			if what.contains(" ("):
				what = what.substr(0, what.find(" ("))
			out.append({"hq": c, "top": top, "camp": camp, "who": str(c.info["commander"]),
				"what": "The whole army" if top else "%s, %s" % [what, scenario["sides"][c.info["side"]]["name"]],
				"label": "%s: %s, %s%s" % [
				scenario["sides"][c.info["side"]]["name"], c.info["commander"],
				"the whole army" if top else what, "" if top else " (under orders from above)"]})
	return out


## The commander the seat answers to, or {} for Moltke and Benedek.
func superior() -> Dictionary:
	if seat_all:
		return {}
	var seat: Counter = seat_hq[player_side]
	if seat_prefix.size() > 1:
		return command.commander_for(seat_prefix.slice(0, seat_prefix.size() - 1), seat.info["side"])
	for c in counters:
		if c.kind == "hq" and str(c.info["seat"]) == player_side:
			return command.commander_for(Array(str(c.info["hq_of"]).split("|")), c.info["side"])
	return {}


## Begin the battle from the seat chosen on the opening screen. Everything the player does not
## command, on both sides, does what it did on the day (scripts/history_script.gd).
func begin_battle(setup: Dictionary) -> void:
	var seat: Counter = setup["hq"]
	player_side = _command_side(seat.info["side"])
	seat_hq[player_side] = seat
	seat_all = str(seat.info["seat"]) != ""
	seat_prefix = Array(str(seat.info["hq_of"]).split("|"))
	fog = bool(setup.get("fog", true))
	pause_rule = str(setup.get("pause", "limited"))
	staff_on = bool(setup.get("staff", true))
	true_view = false
	umpire_mode = false
	history = HistoryScript.new(self, HISTORY)
	balance.clear()
	# Who thinks for himself. The enemy's commander-in-chief and army commanders, if the player
	# chose that opponent; and the player's own army commanders, who then turn an order to an
	# army into orders for its corps.
	high = null
	var enemy_thinks: bool = str(setup.get("enemy", "record")) == "thinks"
	if enemy_thinks or (staff_on and seat_all):
		high = HighCommand.new(self)
		if enemy_thinks:
			high.take_command("austria" if player_side == "prussia" else "prussia", true)
		if staff_on and seat_all:
			high.take_command(player_side, false)
	game_seconds = history.start_seconds()
	end_seconds = history.end_seconds()
	battle_on = true
	battle_over = false
	paused = pause_rule != "none"
	messages.clear()
	_select(null)
	var boss := superior()
	_say("The morning of 3 July 1866. You are %s. %s" % [seat.info["commander"],
		"Your formations wait for your orders." if boss.is_empty() else
		"You answer to %s; his orders will reach you here. The rest of the army acts on its own orders." % boss["name"]],
		-1.0, "", {"kind": "word"})
	_say("Select one of your formations, on the map or in the list of your command. Its card says who the order will go to; then write the order.%s" % (
		" The clock is stopped: the button at the top, or Space, starts the day." if paused else ""), -1.0, "", {"kind": "word"})
	# Start over the player's own troops.
	var mid := Vector2.ZERO
	var n := 0
	for c in counters:
		if c.active and c.kind != "hq" and commands(c):
			mid += c.center
			n += 1
	if n > 0:
		rig.position = terrain.point(mid.x / n, mid.y / n)
		_clamp_rig()
	for c in ghosts.keys():
		_drop_ghost(c)
	_refresh_sight(false)
	_place_corps_labels()
	_update_hud()


## An order written at a headquarters the computer plays. It rides by courier and is received,
## weighed and carried out like one of the player's; the reports it gives rise to ride back to
## the headquarters that sent it.
func order_from_headquarters(from: Counter, prefix: Array, side: String, text: String, marked: Vector2, level: int, words: String) -> void:
	var r := _recipient_prefix(prefix, side)
	var dest: Counter = r["dest"]
	if dest == null or not is_instance_valid(from):
		return
	var ctx := {"entities": [], "by_id": {}, "alias_order": [], "alias_words": {}, "enemy": [], "marked": marked, "recipient": null}
	var p: Dictionary = parser.parse(text, ctx)
	if p["blocked"] or p["steps"].is_empty():
		_say("An order from %s could not be read by the staff and was not sent: \"%s\"" % [from.info["name"], text], INF)
		return
	var place: String = parser.near_name(marked)
	for st in p["steps"]:
		if place != "" and st["objective"] != null and str(st["objective"]["label"]) == "the point marked on the map":
			st["objective"]["label"] = place                         # his staff names the place; the player's read-back says "the point marked"
	var o := r.duplicate()
	o["text"] = text
	o["parsed"] = p
	o["task"] = p["main_task"]
	o["target"] = p["main_target"] if p["main_target"] != null else dest.center
	o["level"] = level
	o["intent"] = str(p["intent"]) != ""
	o["confirmed"] = false
	o["marked"] = marked
	o["clauses"] = p["steps"].size() + p["limits"].size()
	o["bypassed"] = []
	o["skipped"] = 0
	o["copied"] = false
	o["ai"] = true
	o["from"] = from
	o["words"] = words
	var km := from.center.distance_to(dest.center) / 10.0
	var roll := command.dice2()
	if roll <= (3 if km > 10.0 else 2):
		_say("The courier from %s to %s never arrives (2d6 = %d)." % [from.info["name"], r["to"]["name"], roll], INF)
		return
	var node := _courier_node(Color(0.75, 0.75, 0.75), from.center)
	node.visible = true_view or _command_side(side) == player_side
	couriers.append({"node": node, "pos": from.center, "dest": dest, "last": dest.center, "order": o})


## An order the record gives to troops the player commands: it comes to him in his
## superior's name and nothing moves until he acts on it.
func order_from_above(e: Dictionary, units: Array) -> void:
	var boss := superior()
	var task := str(e["task"])
	if boss.is_empty() or task == "deploy":
		return
	var parts: Array = []
	for part in str(e["who"]).split("/"):
		if part != "":
			parts.append(part)
	var who := "Your command"
	if parts.size() > seat_prefix.size():
		who = str(parts.back())
		if e.has("units"):
			who = "%s of %s" % [" and ".join(PackedStringArray(e["units"])), who]
	elif e.has("units"):
		who = " and ".join(PackedStringArray(e["units"]))
	var verb := "is to hold its ground and not leave it without orders"
	if e.has("to"):
		var to := Vector2(float(e["to"][0]) * 10.0, terrain.size.y - float(e["to"][1]) * 10.0)
		var place := parser.near_name(to)
		match task:
			"attack":
				verb = "is to attack towards %s" % place
			"retreat":
				verb = "is to fall back towards %s" % place
			_:
				verb = "is to advance towards %s" % place
	_say("ORDER from %s: %s %s." % [boss["name"], who, verb], -1.0, "",
		dispatches.about_units(units).merged({"kind": "order", "who": boss["name"], "body": "%s %s." % [who, verb]}))
	_update_hud()


## Show the enemy only where the player's side can see him (the reported view). A body that
## passes out of sight leaves a mark where it was last seen, with the time.
func _refresh_sight(leave_marks: bool = true) -> void:
	var hide := _hiding()
	for c in counters:
		if _command_side(c.info["side"]) == player_side:
			continue
		if not c.active:
			_drop_ghost(c)
			continue
		var seen: bool = not hide or combat.seen_by_camp(c, player_side, counters)
		if seen:
			_drop_ghost(c)
		elif not c.unseen and leave_marks and hide:
			_leave_ghost(c)
		c.unseen = not seen
		c.visible = seen
	for c in ghosts.keys():
		# A sighting an hour old says nothing about where he is now.
		if not is_instance_valid(c) or not hide or game_seconds - float(ghosts[c].get_meta("at")) > GHOST_SECONDS:
			_drop_ghost(c)
	if selected != null and not selected.visible:
		_select(null)


func _leave_ghost(c: Counter) -> void:
	_drop_ghost(c)
	var tint: Color = c.fill
	tint.a = 0.3
	var hf := c.frontage * 0.5
	var hd := c.draw_depth() * 0.5
	var corners: Array = []
	for uv in [Vector2(-hf, -hd), Vector2(hf, -hd), Vector2(hf, hd), Vector2(-hf, hd)]:
		var p: Vector2 = c.from_uv(uv.x, uv.y)
		corners.append(terrain.point(p.x, p.y, Counter.LIFT))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in [0, 1, 2, 0, 2, 3]:
		st.add_vertex(corners[i])
	var node := MeshInstance3D.new()
	node.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = tint
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.no_depth_test = true
	node.material_override = mat
	add_child(node)
	var l := _make_label("? %s" % _clock(game_seconds), 24, Color(1, 1, 1, 0.75), Color(0, 0, 0, 0.7))
	remove_child(l)
	node.add_child(l)
	l.position = terrain.point(c.center.x, c.center.y, 0.8)
	l.pixel_size = cam.size * LABEL_SCALE
	node.set_meta("at", game_seconds)
	ghosts[c] = node


func _drop_ghost(c) -> void:
	if ghosts.has(c):
		ghosts[c].queue_free()
		ghosts.erase(c)


func end_battle(reason: String) -> void:
	if battle_over or not battle_on:
		return
	battle_over = true
	paused = true
	end_reason = reason
	_close_order_panel()
	true_view = true                                # the umpire opens his book
	_refresh_sight()
	_update_hud()
	ui.show_result()


## The day's account: losses by side beside the historical figures, who holds the ground the
## record watches, a verdict, and what became of the player's orders.
func result() -> Dictionary:
	var sides := {}
	for s in scenario["sides"]:
		sides[s] = {"start": 0, "lost": 0, "prisoners": 0, "guns_lost": 0, "guns_taken": 0}
	var mine := {"start": 0, "lost": 0}
	for c in counters:
		if not c.active or c.kind == "hq":
			continue
		var row: Dictionary = sides[c.info["side"]]
		var lost: int = c.men_start - c.men
		row["start"] += c.men_start
		row["lost"] += lost
		row["prisoners"] += c.prisoners
		row["guns_lost"] += maxi(0, int(c.info["guns"]) - c.guns)
		row["guns_taken"] += c.guns_taken
		if commands(c):
			mine["start"] += c.men_start
			mine["lost"] += lost
	var places: Array = []
	var key_holder := ""
	for w in history.plan.get("watch", []):
		var h := history.holder(w)
		places.append({"name": w["name"], "holder": h})
		if str(w["name"]) == KEY_PLACE:
			key_holder = h
	var past: Dictionary = history.plan.get("history", {}).get("losses", {})
	var foe_lost := 0
	var foe_past := 0
	var own_lost := 0
	var own_past := 0
	for s in sides:
		if _command_side(s) == player_side:
			own_lost += int(sides[s]["lost"])
			own_past += int(past.get(s, {}).get("total", 0))
		else:
			foe_lost += int(sides[s]["lost"])
			foe_past += int(past.get(s, {}).get("total", 0))
	var verdict := ""
	if player_side == "prussia":
		if key_holder == "prussia" and foe_lost >= foe_past:
			verdict = "A victory at least as complete as the real one: %s is yours and the enemy has lost as heavily as on the day." % KEY_PLACE
		elif key_holder == "prussia":
			verdict = "A victory: %s, the key of the Austrian position, is yours, though the enemy has come off more lightly than on the day." % KEY_PLACE
		else:
			verdict = "No decision: %s is not in Prussian hands. On the day the Guard took it at 14:45 and the Austrian army was beaten." % KEY_PLACE
	else:
		if key_holder == "austria":
			verdict = "You have held %s, which Benedek lost at 14:45. The army stands on its position." % KEY_PLACE
		elif own_lost < own_past:
			verdict = "The position is lost, but the army has come off more lightly than Benedek's did."
		else:
			verdict = "The position is lost, and the army has suffered as heavily as on the day or worse."
	var orders: Array = []
	for m in messages:
		if str(m["tag"]) == "combat":
			continue
		if is_inf(float(m["visible_at"])) or str(m["text"]).begins_with("Order sent") or str(m["text"]).begins_with("ORDER from"):
			orders.append("%s  %s" % [_clock(m["at"]), m["text"]])
	return {"sides": sides, "past": past, "mine": mine, "places": places, "verdict": verdict, "orders": orders,
		"reason": end_reason, "seat": str(seat_hq[player_side].info["commander"])}
