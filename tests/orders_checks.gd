extends SceneTree
## Free-text orders: the example orders agreed in the design are read by the parser and the
## chief of staff's read-back is checked. Prints every read-back so it can be judged by eye.
##   godot --headless --path . --script res://tests/orders_checks.gd

var game = null
var frame := 0
var failures := 0


func _initialize() -> void:
	game = load("res://main.tscn").instantiate()
	root.add_child(game)


func check(ok: bool, what: String) -> void:
	print("  %s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		failures += 1


## Parse an order as if the named formation had been clicked first ("" = nobody clicked).
func read(side: String, clicked: String, text: String) -> Dictionary:
	game.player_side = side
	var ctx: Dictionary = game._build_order_ctx()
	if clicked != "":
		var e: Dictionary = game.parser._resolve_entity(game.OrderParser.norm(clicked), ctx, true)
		ctx["recipient"] = e
	var p: Dictionary = game.parser.parse(text, ctx)
	print("\n> %s" % text)
	print("    " + str(p["readback"]).replace("\n", "\n    "))
	return p


func obj(p: Dictionary, i: int = 0) -> String:
	var o = p["steps"][i]["objective"]
	return "" if o == null else str(o["label"])


func _process(_delta: float) -> bool:
	frame += 1
	if frame < 3:
		return false

	print("Example 1: mission order to an army")
	var p := read("prussia", "", "To the Crown Prince: Advance with all your corps against the right flank of the Austrian position on the Bistritz and attack as soon as you can. First Army attacks frontally at dawn and needs you on the enemy flank.")
	check(p["addressee"] != null and p["addressee"]["label"] == "Second Army", "addressed to Second Army")
	check(p["steps"].size() == 1 and p["steps"][0]["task"] == "attack", "one task: attack")
	check(obj(p).contains("right flank"), "objective is the Austrian right flank")
	check(p["level"] == 3, "freedom 3, mission")
	check(str(p["intent"]).contains("First Army"), "intent kept")
	check(not p["blocked"], "can be sent")

	print("\nExample 2: detailed order to a brigade")
	p = read("prussia", "", "To the 14th Brigade: March through Benatek, form up south of the village, and attack the north edge of the Swiepwald with two battalions. Keep the rest in reserve behind Benatek. Do not go beyond the southern edge of the wood.")
	check(p["addressee"] != null and p["addressee"]["label"] == "14th Brigade", "addressed to 14th Brigade")
	check(p["steps"].size() == 3, "three steps")
	check(p["steps"].size() == 3 and obj(p, 0).contains("Benatek") and obj(p, 1) == "south of Benatek", "march to Benatek, form up south of it")
	check(p["steps"].size() == 3 and p["steps"][2]["task"] == "attack" and obj(p, 2).contains("north edge") and obj(p, 2).contains("Swiepwald"), "attack the north edge of the Swiepwald")
	check(p["steps"].size() == 3 and str(p["steps"][2]["force"]).contains("two battalions"), "with two battalions")
	check(not p["reserve"].is_empty() and str(p["reserve"]["place"]["label"]).contains("behind Benatek"), "reserve behind Benatek")
	check(p["limits"].size() == 1 and p["limits"][0]["kind"] == "not_beyond" and str(p["limits"][0]["place"]["label"]).contains("south edge"), "limit: south edge of the wood")
	check(p["level"] == 1, "freedom 1, detailed steps")
	check(p["intent"] == "", "no intent")

	print("\nExample 3: vague order")
	p = read("prussia", "", "To Horn: Support Fransecky.")
	check(p["addressee"] != null and p["addressee"]["label"] == "8th Division", "addressed to 8th Division")
	check(p["steps"].size() == 1 and p["steps"][0]["task"] == "support" and obj(p) == "7th Division", "support 7th Division")
	check(p["level"] == 4, "freedom 4, directive")
	check(not p["blocked"], "a vague order still goes out")

	print("\nExample 6: counter-order")
	p = read("prussia", "15th Brigade", "Halt, hold the Bistritz bridge instead.")
	check(p["halt_first"] and p["steps"].size() == 1 and p["steps"][0]["task"] == "hold", "stop, then hold")
	check(obj(p).contains("Bistritz"), "objective on the Bistritz")

	print("\nExample 7: order to an army, passed down later")
	p = read("prussia", "First Army", "First Army will cross the Bistritz at Sadowa and pin the Austrian centre. Do not push beyond the Holawald until Second Army is seen on the heights.")
	check(p["steps"].size() == 2 and p["steps"][0]["task"] == "advance" and obj(p, 0).contains("Sadowa"), "cross at Sadowa")
	check(p["steps"].size() == 2 and p["steps"][1]["task"] == "pin" and obj(p, 1).contains("centre"), "pin the Austrian centre")
	check(p["limits"].size() == 1 and str(p["limits"][0]["place"]["label"]).contains("Holawald"), "limit at the Holawald")
	check(p["limits"].size() == 1 and str(p["limits"][0]["condition"]).contains("second army"), "the condition is noted")
	check(p["level"] == 2, "freedom 2, directed task")

	print("\nExample 9: words that depend on position")
	p = read("prussia", "", "To Fransecky: Clear the wood to your front, then extend to your left until you touch the Crown Prince's right.")
	check(p["steps"].size() == 2 and p["steps"][0]["task"] == "attack" and obj(p, 0).contains("Swiepwald"), "the wood to his front is the Swiepwald")
	check(p["steps"].size() == 2 and p["steps"][1]["task"] == "extend" and obj(p, 1).contains("Second Army"), "extend to the Crown Prince's right")
	check(str(p["readback"]).contains("Read as"), "the read-back names what the position words mean")

	print("\nNames, spelling and things that are not there")
	p = read("prussia", "7th Division", "Attack Sadova at once.")
	check(obj(p) == "Sadowa" and not p["blocked"], "a spelling slip is read as Sadowa")
	p = read("prussia", "7th Division", "March to Vienna.")
	check(p["blocked"] and p["unknown"].has("Vienna"), "a place that is not on the map stops the order")
	p = read("prussia", "", "To Napoleon: attack Chlum.")
	check(p["blocked"], "an unknown addressee stops the order")
	p = read("prussia", "7th Division", "Attack Königgrätz as you see fit.")
	check(p["level"] == 5 and obj(p) == "Königgrätz", "\"as you see fit\" gives a free hand")
	p = read("prussia", "7th Division", "Take Maslowed.")
	check(p["level"] == 2 and p["steps"][0]["task"] == "attack", "task and objective without intent: directed task")
	p = read("prussia", "7th Division", "Take Maslowed so that the Guard can come up on our left.")
	check(p["level"] == 3 and str(p["intent"]).contains("Guard"), "the same with an intent: mission")
	p = read("austria", "", "To Gablenz: Hold Lipa and the heights of Chlum. Do not attack.")
	check(p["addressee"] != null and p["addressee"]["label"] == "X Corps", "the Austrian side can be addressed too")
	check(p["steps"].size() >= 1 and p["steps"][0]["task"] == "hold" and p["limits"].size() == 1, "hold, with a limit")
	p = read("prussia", "7th Division", "The weather is fine today.")
	check(p["blocked"], "words with no task in them are not sent")

	print("\nFAILURES: %d" % failures)
	return true
