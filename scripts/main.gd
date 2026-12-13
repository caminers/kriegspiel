extends Node3D
## Kriegspiel prototype: isometric (orthographic 3D) view of a topo map
## with elastic NATO counters. Everything is built in code from
## data/koniggratz.json so the scenario stays plain data.

const Terrain := preload("res://scripts/terrain.gd")
const Counter := preload("res://scripts/counter.gd")
const Command := preload("res://scripts/command.gd")
const Combat := preload("res://scripts/combat.gd")
const OrderParser := preload("res://scripts/order_parser.gd")

const SCENARIO := "res://data/koniggratz.json"
const HEIGHTS := "res://data/height.bin"
const TOPO := "res://assets/topo.png"
const PITCH_DEG := 35.264       # true isometric
const CAM_DISTANCE := 600.0
const EXAGGERATIONS := [1.0, 3.0, 5.0, 8.0]
const LABEL_SCALE := 0.00045    # label pixel size per unit of camera size
const START_VIEW_KM := Vector2(16.0, 11.5)   # between Sadowa and Chlum
const START_SECONDS := 8.0 * 3600.0
const TIME_RATES := [1.0, 10.0, 60.0, 300.0]
## Camera size (map units visible top to bottom) below which labels appear.
const BRIGADE_LABELS_BELOW := 80.0
const BATTALION_LABELS_BELOW := 30.0
const COURIER_SPEED := 12.0 * 10.0 / 3600.0   # mounted orderly, 12 km/h, in map units per second
const LOG_LINES := 9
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
var hud: Label

var drag := ""                  # "", "move", "frontage", "depth", "rotate", "pan"
var drag_offset := Vector2.ZERO
var exaggeration_index := 2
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
var messages: Array = []        # {"text", "visible_at"}; INF = only the umpire knows
var queried := {}               # recipients who asked for confirmation
var pending_order := {}
var ui_layer: CanvasLayer
var order_panel: PanelContainer
var order_title: Label
var order_text: TextEdit
var order_readback: Label
var order_freedom: OptionButton
var order_send: Button
var order_estimate: Label
var parser: OrderParser
var order_ctx := {}             # entities and positions the parser reads names against
var order_base := {}            # the recipient chosen by clicking, before any "To X:" in the text
var order_parse := {}           # the staff's reading of the text as it stands
var marked_point = null         # a point marked on the map for "the point I have marked"
var marker_node: MeshInstance3D


func _ready() -> void:
	scenario = JSON.parse_string(FileAccess.get_file_as_string(SCENARIO))
	command = Command.new(scenario)
	parser = OrderParser.new(scenario)
	_build_world()
	_build_camera()
	_build_hud()
	_build_order_panel()
	_say("You command from %s. Click a formation, then press O (or right-click the map) to write it an order." % (
		seat_hq[player_side].info["name"]))
	_place_corps_labels()
	_scale_labels()
	_update_hud()


func _build_world() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.16, 0.17, 0.2)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.55
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	# Light from the north-west, the usual convention for relief shading.
	var sun := DirectionalLight3D.new()
	sun.basis = Basis.looking_at(Vector3(1.0, -1.1, 1.0).normalized(), Vector3.UP)
	sun.light_energy = 0.9
	add_child(sun)

	terrain = Terrain.new()
	terrain.exaggeration = EXAGGERATIONS[exaggeration_index]
	add_child(terrain)
	terrain.setup(scenario["map"], HEIGHTS, _load_texture(TOPO))
	combat = Combat.new(scenario, terrain)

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


## Corps names float over the centre of their troops when zoomed out.
func _place_corps_labels() -> void:
	var sums := {}
	var counts := {}
	for c in counters:
		if not c.active:
			continue
		sums[c.formation_key] = sums.get(c.formation_key, Vector2.ZERO) + c.center
		counts[c.formation_key] = counts.get(c.formation_key, 0) + 1
	for key in corps_labels:
		if counts.has(key):
			var mid: Vector2 = sums[key] / float(counts[key])
			corps_labels[key].position = terrain.point(mid.x, mid.y, 4.0)


func _build_camera() -> void:
	var start := _km_to_world([START_VIEW_KM.x, START_VIEW_KM.y])
	rig = Node3D.new()
	rig.position = Vector3(start.x, 0.0, start.y)
	rig.rotation_degrees.y = yaw_target
	add_child(rig)
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 110.0
	cam.near = 1.0
	cam.far = CAM_DISTANCE * 3.0
	var pitch := deg_to_rad(PITCH_DEG)
	cam.position = Vector3(0.0, sin(pitch), cos(pitch)) * CAM_DISTANCE
	cam.rotation.x = -pitch
	rig.add_child(cam)
	cam.make_current()


func _build_hud() -> void:
	ui_layer = CanvasLayer.new()
	add_child(ui_layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(12, 12)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 10)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(margin)
	hud = Label.new()
	hud.add_theme_font_size_override("font_size", 15)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(hud)


func _process(delta: float) -> void:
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
		rig.position += rig.basis * move.normalized() * cam.size * 0.9 * delta
		_clamp_rig()
	rig.rotation_degrees.y = lerpf(rig.rotation_degrees.y, yaw_target, minf(1.0, delta * 8.0))
	if paused:
		return
	var dt: float = delta * TIME_RATES[rate_index]
	game_seconds += dt
	for c in counters:
		if c.active:
			c.advance(dt)
	_tick_command(dt)
	_contact_clock += dt
	if _contact_clock >= 20.0:
		_contact_clock = 0.0
		_check_contacts()
	_pulse_clock += dt
	while _pulse_clock >= Combat.PULSE_MIN * 60.0:
		_pulse_clock -= Combat.PULSE_MIN * 60.0
		combat.resolve(counters)
		_collect_combat_reports()
	_label_timer += delta
	if _label_timer > 0.5:
		_label_timer = 0.0
		_place_corps_labels()
	var minute := int(game_seconds / 60.0)
	if minute != _hud_minute:
		_hud_minute = minute
		_update_hud()


func _clamp_rig() -> void:
	rig.position.x = clampf(rig.position.x, 0.0, terrain.size.x)
	rig.position.z = clampf(rig.position.z, 0.0, terrain.size.y)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		_on_mouse_button(event)
	elif event is InputEventMouseMotion:
		_on_mouse_motion(event)
	elif event is InputEventKey and event.pressed and not event.echo:
		_on_key(event.physical_keycode)


func _on_mouse_button(event: InputEventMouseButton) -> void:
	match event.button_index:
		MOUSE_BUTTON_WHEEL_UP:
			if event.pressed:
				_zoom(0.9)
		MOUSE_BUTTON_WHEEL_DOWN:
			if event.pressed:
				_zoom(1.0 / 0.9)
		MOUSE_BUTTON_MIDDLE:
			drag = "pan" if event.pressed else ""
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
				_press(_ground(event.position))
			else:
				drag = ""


## The whole selected formation marches, keeping its present arrangement.
func _order_march(target: Vector2, attack: bool) -> void:
	for c in group:
		if c.morale_state >= Combat.RETREATING:
			continue
		c.stance = "attack" if attack else "advance"
		c.blocked = false
		var t := target + (c.center - selected.center)
		t.x = clampf(t.x, 0.0, terrain.size.x)
		t.y = clampf(t.y, 0.0, terrain.size.y)
		c.order_march(t)
	_update_hud()


func _press(p: Vector2) -> void:
	if order_panel.visible:
		_insert_from_map(p)                         # clicking the map fills in a name
		return
	if selected != null and umpire_mode:
		var hs: Dictionary = selected.handles()
		for key in hs:
			if p.distance_to(hs[key]) <= selected.handle_size * 2.0:
				drag = key
				return
	var hit: Counter = null
	var best := INF
	for c in counters:
		# smallest footprint wins when counters overlap
		if c.active and c.contains(p) and c.area < best:
			hit = c
			best = c.area
	_select(hit)
	if hit != null and umpire_mode:
		drag = "move"
		drag_offset = hit.center - p


func _on_mouse_motion(event: InputEventMouseMotion) -> void:
	if drag == "":
		return
	if drag == "pan":
		right_travel += event.relative.length()
		var per_pixel := cam.size / get_viewport().get_visible_rect().size.y
		var d := Vector3(-event.relative.x, 0.0, -event.relative.y / sin(deg_to_rad(PITCH_DEG)))
		rig.position += rig.basis * d * per_pixel
		_clamp_rig()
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
		KEY_V:
			exaggeration_index = (exaggeration_index + 1) % EXAGGERATIONS.size()
			terrain.exaggeration = EXAGGERATIONS[exaggeration_index]
			terrain.rebuild()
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
			umpire_mode = not umpire_mode
			_close_order_panel()
		KEY_T:
			true_view = not true_view
		KEY_P:
			player_side = "austria" if player_side == "prussia" else "prussia"
			_close_order_panel()
			_say("You now command from %s." % seat_hq[player_side].info["name"])
		KEY_B:
			_toggle_breakdown()
		KEY_O, KEY_ENTER, KEY_KP_ENTER:
			if not umpire_mode:
				_open_order_panel("")
		KEY_SPACE:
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


func _break_down(brigade: Counter) -> void:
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
	cam.size = clampf(cam.size * factor, 6.0, 340.0)
	_scale_labels()
	if selected != null:
		selected.handle_size = cam.size * 0.007
		selected.rebuild()


## Keep labels a constant size on screen and hide the ones too detailed for this zoom.
func _scale_labels() -> void:
	for l in get_tree().get_nodes_in_group("map_labels"):
		l.pixel_size = cam.size * LABEL_SCALE
	for c in counters:
		var limit := BATTALION_LABELS_BELOW if c.parent_counter != null else BRIGADE_LABELS_BELOW
		c.label.visible = cam.size < limit
	for key in corps_labels:
		corps_labels[key].visible = cam.size >= BRIGADE_LABELS_BELOW
	for l in get_tree().get_nodes_in_group("place_labels"):
		l.visible = cam.size < 200.0
	for cr in couriers:
		cr["node"].scale = Vector3.ONE * cam.size * 0.012
	if marker_node != null:
		marker_node.scale = Vector3.ONE * cam.size * 0.012


## Screen position to ground position (world x, z), following the relief.
func _ground(screen: Vector2) -> Vector2:
	var origin := cam.project_ray_origin(screen)
	var dir := cam.project_ray_normal(screen)
	var y := 0.0
	var p := Vector3.ZERO
	for i in 8:
		p = origin + dir * ((y - origin.y) / dir.y)
		y = terrain.y_at(p.x, p.z)
	return Vector2(p.x, p.z)


func _clock(seconds: float) -> String:
	var t := int(seconds)
	return "%02d:%02d" % [(t / 3600) % 24, (t / 60) % 60]


func _update_hud() -> void:
	var lines := PackedStringArray()
	lines.append(scenario["title"])
	lines.append("%s   %s   You are %s%s" % [
		_clock(game_seconds),
		"PAUSED (Space to run)" if paused else "running x%d" % int(TIME_RATES[rate_index]),
		seat_hq[player_side].info["commander"],
		"   UMPIRE MODE: moving counters directly" if umpire_mode else ""])
	lines.append("")
	if selected == null:
		lines.append("Click a counter to select it.")
	else:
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
	lines.append("")
	lines.append("Reports%s:" % (" and umpire's notes" if true_view else ""))
	var shown := PackedStringArray()
	for m in messages:
		if float(m["visible_at"]) <= game_seconds:
			shown.append("%s  %s" % [_clock(m["visible_at"]), m["text"]])
		elif true_view:
			shown.append("[umpire]  %s" % m["text"])
	for line in shown.slice(maxi(0, shown.size() - LOG_LINES)):
		lines.append("  " + line)
	lines.append("")
	lines.append("Left-click: select   Tab: address the brigade, division, corps or army")
	lines.append("O or Enter: write an order in your own words (it travels by courier)")
	lines.append("   While writing: click a place or a unit to put its name in; right-click marks a point")
	lines.append("B: show battalions")
	lines.append("Space: run / pause   [ ]: slower / faster   T: umpire's notes   P: change sides")
	lines.append("U: umpire mode (drag, stretch, turn, 1 2 3 formations, H halt, instant orders,")
	lines.append("   right-click = advance, Shift + right-click = attack)")
	lines.append("WASD or right-drag: pan   Wheel: zoom   Q/E: rotate   V: relief x%d" % int(
		EXAGGERATIONS[exaggeration_index]))
	hud.text = "\n".join(lines)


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

func _say(text: String, visible_at: float = -1.0) -> void:
	messages.append({"text": text, "visible_at": game_seconds if visible_at < 0.0 else visible_at})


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
		if c.active and c.kind != "hq" and _command_side(c.info["side"]) != player_side:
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
	if selected == null:
		_say("Click one of your formations first, then write its order.")
		_update_hud()
		return
	var seat: Counter = seat_hq[player_side]
	if _command_side(selected.info["side"]) != player_side:
		_say("That formation is not under your command. P changes sides.")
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
	var view := get_viewport().get_visible_rect().size
	order_panel.visible = true
	order_panel.position = Vector2(maxf(12.0, view.x - order_panel.get_combined_minimum_size().x - 12.0), 12.0)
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
	elif not p["blocked"] and p["steps"].is_empty():
		extra.append("CANNOT SEND: This build acts only on orders with a task (attack, march, hold, support...). Limits, reserves and reports on their own come with the next stage.")
	if not extra.is_empty():
		p["blocked"] = true
		p["readback"] += "\n" + "\n".join(extra)
	pending_order = r
	order_parse = p
	var cmd: Dictionary = r["to"]
	var band: Array = command.comfort_band(cmd)
	var dest: Counter = r["dest"]
	order_title.text = "Order to %s, %s\nComfortable with freedom levels %d to %d.  %.1f km by courier from your headquarters." % [
		cmd["name"], r["label"], band[0], band[1], seat.center.distance_to(dest.center) / 10.0]
	order_readback.text = "Your chief of staff reads it back:\n" + str(p["readback"])
	order_readback.add_theme_color_override("font_color", Color(1.0, 0.6, 0.5) if p["blocked"] else Color(0.85, 0.95, 0.85))
	order_send.disabled = p["blocked"]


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
func _insert_from_map(p: Vector2) -> void:
	var hit: Counter = null
	var best := INF
	for c in counters:
		if c.active and c.contains(p) and c.area < best:
			hit = c
			best = c.area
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
	order_panel = PanelContainer.new()
	order_panel.visible = false
	ui_layer.add_child(order_panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 10)
	order_panel.add_child(margin)
	var box := VBoxContainer.new()
	margin.add_child(box)
	order_title = Label.new()
	order_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	order_title.custom_minimum_size = Vector2(460.0, 0.0)
	box.add_child(order_title)
	order_text = TextEdit.new()
	order_text.custom_minimum_size = Vector2(460.0, 120.0)
	order_text.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	order_text.placeholder_text = "Write the order in your own words, for example:\nAttack Chlum by way of Maslowed so that the enemy's right is turned."
	order_text.text_changed.connect(_reparse)
	box.add_child(order_text)
	# The lists only save typing: each choice drops its words in at the cursor.
	var pickers := HBoxContainer.new()
	box.add_child(pickers)
	_add_picker(pickers, "Verbs...", ["Attack ", "Hold ", "March to ", "Support ", "Screen ", "Pin ",
		"Withdraw to ", "Keep the rest in reserve at ", "Form up at "])
	_add_picker(pickers, "Qualifiers...", ["at once", "with all your forces", "with part of your force",
		"by way of ", "the north edge of ", "the enemy to your front", "to your left", "to your right",
		"Do not go beyond ", "as you see fit"])
	_add_picker(pickers, "Intent...", ["so that ", "in order to ", "My intent is to "])
	order_readback = Label.new()
	order_readback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	order_readback.custom_minimum_size = Vector2(460.0, 0.0)
	box.add_child(order_readback)
	order_freedom = OptionButton.new()
	order_freedom.add_item("Freedom: as the staff read it")
	for i in range(1, 6):
		order_freedom.add_item("Freedom: make it " + Command.LEVEL_NAMES[i])
	order_freedom.focus_mode = Control.FOCUS_NONE
	box.add_child(order_freedom)
	order_estimate = Label.new()
	order_estimate.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	order_estimate.custom_minimum_size = Vector2(460.0, 0.0)
	box.add_child(order_estimate)
	var row := HBoxContainer.new()
	box.add_child(row)
	var ask := Button.new()
	ask.text = "Staff estimate of an attack"
	ask.focus_mode = Control.FOCUS_NONE
	ask.pressed.connect(_staff_estimate)
	row.add_child(ask)
	order_send = Button.new()
	order_send.text = "Send by courier"
	order_send.focus_mode = Control.FOCUS_NONE
	order_send.pressed.connect(_send_order)
	row.add_child(order_send)
	var cancel := Button.new()
	cancel.text = "Cancel (Esc)"
	cancel.focus_mode = Control.FOCUS_NONE
	cancel.pressed.connect(_close_order_panel)
	row.add_child(cancel)


## Ask the staff what an attack on the point clicked is likely to cost and achieve. The
## answer is only as good as the player's own staff, and counts only the enemy in sight.
func _staff_estimate() -> void:
	if pending_order.is_empty() or order_parse.is_empty():
		return
	if order_parse["main_target"] == null:
		order_estimate.text = "Name an objective first, and the staff will estimate an attack on it."
		return
	var seat: Counter = seat_hq[player_side]
	var chief := command.commander_for(Array(str(seat.info["hq_of"]).split("|")), seat.info["side"])
	var result := combat.estimate(
		_order_units(pending_order), order_parse["main_target"], counters, int(chief["staff"]),
		"%s's staff" % chief["name"])
	order_estimate.text = result["text"]
	_say(result["text"])
	if str(result["truth"]) != "":
		_say(result["truth"], INF)
	_update_hud()


func _close_order_panel() -> void:
	if order_panel != null:
		order_panel.visible = false
		order_text.release_focus()


func _send_order() -> void:
	if order_parse.is_empty() or order_parse["blocked"]:
		return
	_close_order_panel()
	var p := order_parse
	var o := pending_order.duplicate()
	var seat: Counter = seat_hq[player_side]
	var cmd: Dictionary = o["to"]
	# The troops act on the staff's reading: one task and one point for now. The whole
	# reading rides with the order so that later stages can act on steps and limits.
	o["text"] = order_text.text.strip_edges()
	o["parsed"] = p
	o["task"] = p["main_task"]
	o["target"] = p["main_target"] if p["main_target"] != null else o["dest"].center
	o["level"] = order_freedom.selected if order_freedom.selected > 0 else int(p["level"])
	o["intent"] = str(p["intent"]) != ""
	o["confirmed"] = queried.has(o["key"])
	o["skipped"] = command.levels_skipped(o["prefix"], cmd["key"], seat.info["hq_of"])
	queried.erase(o["key"])
	var dest: Counter = o["dest"]
	var km := seat.center.distance_to(dest.center) / 10.0
	_say("Order sent to %s (%s): \"%s\" Read as: %s, freedom level %d. The courier has %.1f km to ride." % [
		cmd["name"], o["label"], o["text"], p["summary"], o["level"], km])
	var roll := command.dice2()
	if roll <= (3 if km > 10.0 else 2):
		_say("The courier to %s never arrives (2d6 = %d)." % [cmd["name"], roll], INF)
		_update_hud()
		return
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.85, 0.1)
	mat.no_depth_test = true
	mat.render_priority = 5
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.scale = Vector3.ONE * cam.size * 0.012
	node.position = terrain.point(seat.center.x, seat.center.y, 0.5)
	add_child(node)
	couriers.append({"node": node, "pos": seat.center, "dest": dest, "last": dest.center, "order": o})
	_update_hud()


func _tick_command(dt: float) -> void:
	var step := COURIER_SPEED * dt
	for cr in couriers.duplicate():
		if is_instance_valid(cr["dest"]):
			cr["last"] = cr["dest"].center
		var goal: Vector2 = cr["last"]
		var pos: Vector2 = cr["pos"]
		var d := pos.distance_to(goal)
		if d <= step + 0.3:
			couriers.erase(cr)
			cr["node"].queue_free()
			_deliver(cr["order"], goal)
		else:
			pos += (goal - pos) / d * step
			cr["pos"] = pos
			cr["node"].position = terrain.point(pos.x, pos.y, 0.5)
	for ex in pending.duplicate():
		if game_seconds >= float(ex["at"]):
			pending.erase(ex)
			_execute(ex["order"], ex["result"])


## The order arrives: the commander makes up his mind, and word goes back to the player.
func _deliver(o: Dictionary, at: Vector2) -> void:
	var cmd: Dictionary = o["to"]
	var result := command.receive(o)
	_say("%s receives the order at %s. %s" % [cmd["name"], _clock(game_seconds), result["explain"]], INF)
	pending.append({"at": game_seconds + float(result["delay_min"]) * 60.0, "order": o, "result": result})
	if result["response"] == "query":
		queried[o["key"]] = true
	var text := command.report_text(o, result)
	if text != "":
		var ride: float = at.distance_to(seat_hq[player_side].center) / COURIER_SPEED
		_say(text, game_seconds + ride)
	_update_hud()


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


## The commander's decision time is up: his troops do what he made of the order.
func _execute(o: Dictionary, result: Dictionary) -> void:
	var units: Array = []
	for c in _order_units(o):
		if c.morale_state < Combat.RETREATING and not combat.brigade_of(c).broken:
			units.append(c)                         # broken troops are past obeying
	var response: String = result["response"]
	if units.is_empty() or response == "query" or response == "ignore":
		return
	if response == "substitute" or o["task"] == "hold":
		for c in units:
			c.halt()
		return
	var mid := Vector2.ZERO
	for c in units:
		mid += c.center
	mid /= float(units.size())
	var target: Vector2 = o["target"] + result["misread_offset"]
	if response == "exceed":                        # presses on 1.5 km past the objective
		target += (target - mid).normalized() * 15.0
	var offsets := {}
	for c in units:
		offsets[c] = c.center - mid
	if response == "partial":                       # the nearer half goes, the rest stays
		units.sort_custom(func(a, b): return a.center.distance_to(target) < b.center.distance_to(target))
		units = units.slice(0, int(ceil(units.size() / 2.0)))
	for c in units:
		var t: Vector2 = target + offsets[c]
		t.x = clampf(t.x, 0.0, terrain.size.x)
		t.y = clampf(t.y, 0.0, terrain.size.y)
		if response == "judgement" and c.kind == "infantry" and c.frontage > c.depth:
			c.deploy_ratio = c.frontage / c.depth   # marches in column, deploys again on arrival
			c.set_shape(0.35)
		c.stance = "attack" if o["task"] == "attack" else "advance"
		c.blocked = false
		c.order_march(t)


## A marching unit that comes within 100 m of the enemy stops: it fires, or assaults at the next pulse.
func _check_contacts() -> void:
	for c in counters:
		if not c.active or not c.has_order or c.blocked or c.kind == "hq":
			continue
		if c.morale_state >= Combat.RETREATING:
			continue
		var e = combat.nearest_enemy(c, counters, false)
		# Cavalry ordered to attack pulls up 250 m off so that it has room to charge.
		var halt_at := 2.5 if c.kind == "cavalry" and c.stance == "attack" else 1.0
		if e == null or combat.gap(c, e) > halt_at:
			continue
		if (c.order_target - c.center).dot(e.center - c.center) > 0.0:    # only when heading for him
			c.blocked = true


## Combat reports ride back to the player like any other message; the enemy's stay with the umpire.
func _collect_combat_reports() -> void:
	var seat: Counter = seat_hq[player_side]
	for e in combat.events:
		var unit = e["unit"]
		if Combat.camp(unit.info["side"]) == player_side:
			_say(e["text"], game_seconds + unit.center.distance_to(seat.center) / COURIER_SPEED)
		else:
			_say(e["text"], INF)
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
