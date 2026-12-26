# Kriegspiel

A PC wargame of Prussia's wars, 1864 to 1871 (Second Schleswig War, Austro-Prussian War,
Franco-Prussian War), with rules based on the Prussian Kriegspiel. You command by writing
orders; your subordinates carry them out in a live, unfolding battle, and may obey, use their
judgement, query, delay or ignore you, depending on their character, national doctrine and the
freedom you give them.

The aim is a game that is fun and teaches both military history and how to think: managing,
leading, reasoning, planning and predicting.

- **Engine:** Godot 4 (GDScript), open source libraries wherever possible.
- **View now:** isometric (orthographic 3D) topographic map with elastic NATO counters that show
  true frontage and depth. Long-term target: Total War-class 3D battlefields.
- **First battle:** Königgrätz, 3 July 1866.

## Repository layout

| Path | What it is |
|---|---|
| `project.godot`, `main.tscn`, `scripts/`, `assets/`, `data/` | The Godot prototype (open `project.godot`) |
| `tools/` | Python tools that rebuild the map and scenario |
| `research/` | Unit stats workbook for 1864, 1866 and 1870 (weapons, organisation, formations, spacing, game ratings, Königgrätz and 1864 orders of battle, 1864 commanders, sources) |
| `docs/design/` | Design documents: orders and command, combat, unit spacing, engine choice |
| `docs/images/` | Screenshots |

Rebuild the scenario from the workbook with
`python3 tools/make_scenario.py research/unit-stats-1866-1870.xlsx` (needs openpyxl).

Every row in the workbook carries a confidence marker: Sourced, Recalled, Derived or Guess.

## The prototype

Built with Godot 4 (GDScript). The target version is **Godot 4.8 stable**, the current release; every change is
loaded and run in 4.8 before it is merged.

### Run it

1. Install Godot 4.8 (standard build, not .NET) from godotengine.org.
2. Open Godot, choose Import, and pick `project.godot` in this folder.
3. Press F5.

To check a change without opening the editor, run the headless smoke test, which plays two hours of battle
and prints any script errors:
`godot --headless --path . --import` once, then `godot --headless --path . --script res://tests/smoke.gd`.
`res://tests/combat_checks.gd` stages one small fight for each combat rule and prints what happened.
`res://tests/orders_checks.gd` reads the example orders from the design and prints each read-back.
`res://tests/orders_play.gd` stages each rule for carrying orders out (steps, limits, misreads, questions, counter-orders, recall).
`res://tests/reactions_checks.gd` does the same for local initiative (alarm, counter-charge, support).
`res://tests/command_checks.gd` plays three mornings with the army commanders and commander-in-chief the computer plays (Moltke attacking, Benedek defending, and the enemy following the record as before).
`res://tests/ui_checks.gd` begins a battle from three seats and presses every button on the panels.
`res://tests/staff_checks.gd` does the same for the staffs of the player's subordinates (line, reserve and guns set to a task; the reserve put in; a flank met; a strong objective weighed; a spent command broken off).

### Testing against history

`tests/montecarlo.gd` plays the whole battle headless, once per seed, with every formation doing what it
did on the day, and `tools/montecarlo_report.py` sets the results against the historical figures:

`GODOT=/path/to/godot tools/run_montecarlo.sh 100 /tmp/mc`

The timed orders, the historical losses and their sources are in `tests/history/koniggratz_1866.json`.
Orders go straight to the troops (no couriers, no obedience checks), so only the combat dice vary.
A calibration idea can be tried without editing the game by adding options such as
`--set=guns.austria=0.25 --set=fire.prussia=0.4 --set=stragglers=0.25` (listed at the top of
`tests/montecarlo.gd`). A run of the day takes about 40 seconds.

### Play the battle

Press F5 and the opening screen asks whose place you will take:

- **A seat.** Moltke or Benedek commands his whole side. Any army or corps headquarters of either side
  can be taken instead: you then command your own formation only, your superior's orders reach you in
  words as the day goes on, and the rest of your army acts on its own orders.
- **The opponent** is the record. The enemy, and every formation of your own side that is not under you,
  does what it did on the day: the timed script the history test plays (`tests/history/koniggratz_1866.json`,
  run by `scripts/history_script.gd`). It does not yet react to what you do beyond the local initiative
  every commander has. Your own troops move only on your orders.
- **A thinking enemy** (the first choice on the opening screen; the other is the record, as before). The
  enemy's commander-in-chief and his army commanders decide for themselves (`scripts/high_command.gd`), and
  so do your own army commanders when you play Moltke or Benedek and write an order to an army. Each knows
  only what his own troops have reported, once a rider could have brought it. The attacker sends every
  formation at the objective from the side it stands on, keeps the furthest in reserve, and a careful or
  skilful chief holds his centre back until the flank is up. The defender names what stands behind the key
  of the position as his reserve, sends it to meet an enemy nobody faces, counter-attacks the key when it
  is lost, and retreats when that has failed, the road home is threatened or nothing formed is left. Their
  orders are written in words and ride by courier like yours; they can be queried, delayed, misread or
  lost. A plan once made is kept until an event changes it. The umpire's notes (lines beginning COMMAND)
  give every decision and its reason. Nobody is thrown head-on at a stronger enemy: a division that finds
  more than it can beat on its objective, or across its road, goes round an open flank if it can, and
  otherwise halts with its guns in action and asks for support until its neighbours are up; only a bold
  man who counts the fight about even goes straight in. A skilful chief holds the formations nearest the
  enemy in front of him until those with furthest to come are up, and then all attack together. Every
  number in it is a first guess, and none of it runs in the
  history test, which is unchanged.
- **Staffs** (on by default, a tick box on the opening screen). A commander of yours who is given an order
  does the staff work himself (`scripts/staff.gd`): he puts his infantry in line on the objective, keeps
  a reserve by his character and his army's habit, sites his batteries on ground that sees the objective
  and out of rifle shot of the enemy he knows of, and keeps his cavalry behind a flank. Then he thinks
  again every few minutes from what his own troops have seen: the reserve goes in where the line gives
  way; an enemy closing on a flank is met, or only reported if his order is a detailed one and he is no
  man to act unasked; an objective found too strongly held is turned by its open flank (a skilful man),
  waited on with a request for support (a careful one) or stormed all the same (a fighter); idle guns
  are moved to where they can fire; a spent command breaks off to re-form, or holds and says it cannot
  for long. Each departure reaches you as his report, by courier. With T (true view) the umpire's notes
  show every decision and its reasons, marked STAFF. He knows of the enemy only what troops under him
  have seen. The numbers are first guesses, listed at the top of the script. Not yet built: the enemy's
  own commanders (he still follows the record), an advanced guard on the march, a rear guard in retreat,
  and reports passed between neighbouring headquarters. The design is in `research/opponent-ai-design.md`.
- **The pause rule.** Limited (the default): you may stop the clock to look, but it runs, at its true rate,
  while you write an order. None: the clock never stops. Free: stop it when you like.
- **The view.** The reported view (the default) draws the enemy only where troops of your side can see
  him. A body that passes out of sight leaves a faint mark with the time it was last seen, for an hour.
  Position words in an order ("the enemy's right") are read from the enemy you know of. T turns the true
  view on and off: everything, with the umpire's notes. Your own troops are always shown where they are.
- **What you are shown** follows the chain of command. A selected formation of yours gives its commander,
  strength and state in words, and who an order would go to; the enemy gives a kind and a rough strength.
  The ratings, ranges and rounds the rules use are in the true view only. Reports collect in the book at
  the bottom right. F1 lists the keys.
- **The end.** The battle ends at 18:30, or when you press F10. The result sets each side's losses,
  prisoners and guns beside the figures of the day, says who holds the ground the record watches, gives
  a verdict (who holds Chlum, and how the losses compare with the day's: a first guess at victory
  conditions), and lists what the umpire saw become of every order you sent.

"Test table" on the opening screen skips the battle and leaves the counters to be moved by hand (U), as
before. `res://tests/battle_play.gd` plays the whole day headless from three seats and prints each result.

### The screen

Everything can be done with the mouse; the keys are short cuts (F1 lists them).

- **Along the top:** who you are, the weather, the clock, a button that runs or stops it, and four
  speeds (true rate, and 10, 60 or 300 times it). On the right, View (3D or map table, the ground
  style, the relief, figures, the weather), the true view, and the keys. Menu ends the battle or
  starts again.
- **Your command** (left): your formations as a list that opens level by level, an army down to its
  brigades. Each line has a dot for how it stands (green steady, amber shaken, red broken), a
  cross if it is in action or an arrow if it is marching, and its strength. A click selects the
  formation as a whole; a double click goes there. A question mark is a commander waiting for
  your answer.
- **The card** (bottom left) is the selected formation: commander, strength, state in words, what it
  is doing, and a row of buttons for who the order goes to (the brigade, its division, corps or
  army: what Tab steps through). Write an order opens the order form. The enemy gets a kind and a
  rough strength only. In the true view the umpire's figures follow in small type.
- **The fighting on the map.** A unit in action carries a sign on the corner of its card: crossed blades on red, hand to hand; a burst on orange, firing;
  an open burst on a pale ground, under fire and not firing back. On a stack the sign is the weightiest
  of the units in it. A line in the firer's colour runs to what he fires on, with rifle fire streaking
  along it; shells fly over and burst where they fall, on the whole of a village when guns shell one.
  Where two bodies meet there is dust, and close to, men of both sides mixed together, except in the open,
  where the rules follow the record that one side went before the bayonets crossed. In the reported view
  fire from an enemy nobody sees is drawn only for its last 300 m, so you see the shells arrive and not
  where the battery stands. The pictures keep moving while the clock is stopped. J, or View, turns the
  fire off; the signs stay. One streak or shell stands for many (`scripts/fighting.gd`, display only;
  `res://tests/fighting_checks.gd` checks it).
- **Where units are.** At every zoom each unit has a card on a staff, and the staff's foot marks the
  middle of the unit. The ground it holds is tinted in its side's colour, its front edge heavier.
  Cards stay in sight over woods and hills. Clicking a card, or the ground under it, picks the unit;
  resting the pointer on it gives its name and state (an enemy known only by sight stays unnamed).
- **Cover, rises and what a unit sees.** The strip under a card shows a tree, a house or a bank for a wood,
  a village or a field work that covers it (none: in the open); a brown peak for a rise or a blue one
  upside down for a hollow (none: level); and beside the eye, how many of the enemy units in sight of your
  side this one sees itself. The selection card says the same in words. A rise is ground 5 m or more above the mean
  height within 1 km, a hollow as much below: a measure of this game for the display only. Height gives no
  bonus in a fight; it decides what is seen and how fast infantry marches.
- **What it sees (Z)** darkens the ground, and the enemy units, that the picked unit cannot see (or the whole
  formation, when the order would go to one). **Side view (X)** cuts through the ground from the picked unit to
  wherever you point and shows what hides the one from the other, trees and houses included. Both ask the same
  question as the rules (`scripts/sight.gd`, display only; `res://tests/sight_checks.gd` checks them).

  ![What a unit sees](docs/images/sight-shaded.jpg)
  ![Side view](docs/images/sight-side-view.jpg)
- **How each fight is going.** A bar at each fight sets your side against the enemy's, with a word:
  winning, even or losing. It is the last word of the commander on the spot (`scripts/balance.gd`):
  a division's under Moltke, a corps' under Benedek, a brigade's under an Austrian corps commander. He
  goes by the losses of the last half hour and the state of the men on both sides, but a bold man sees
  it brighter than it is, a careful one darker, and a poor staff may be out either way. He writes when
  the fight begins, when he changes his mind, and otherwise every 15 to 33 minutes, and the rider takes
  his time: the bar carries the hour it was written and fades as it ages. The mouse over a bar tells
  whose word it is. Bars that would overlap become one, the worst, with a count. You hear only of
  fights under your own command. The true view shows every fight as it is now. N turns the bars off.
  All the weights are first guesses. `res://tests/balance_checks.gd` checks it.
- **The small map** (bottom) is the whole field with every body you know of and the part on the
  screen; click or drag on it to look there.
- **Dispatches** (bottom right) are ranked as they come in. *Needs you now*: a commander asks for
  support or puts a question, a unit directly under you is in trouble, an order arrives from above.
  *Worth knowing*: who is in action, and bad news from single brigades folded into one line for their
  corps; it goes after 45 minutes. *Routine*, shut until you open it: all the rest. A line leaves the
  top tray when the man writes a calmer report, when you write to him, when you order somebody to
  support him, or when you press Seen. "All, by time" shows every dispatch in the order it came in.
  Click one to go to the troops it is about: they are selected and the view moves to them, coming
  closer or going further off only as far as it takes to show them. While you write an order only the
  view moves.
- **Summary** (top bar, or I) is the state of your command as last reported to you: a line for each
  formation directly under you, worst first, with its losses, the enemy before it, what its commander
  asks for and when you last heard from him. Click a line to go there.
- In a battle a commander writes when he is first in trouble and each time it grows worse, and
  at his usual hours as long as he is fighting.
- **The order form** opens on the right: who it goes to and how long the ride is, your words, the
  chief of staff's read-back, and Send by courier (Ctrl+Enter).
- F2 puts every panel away for a clear view of the field and brings them back.

The window opens maximised, and the panels keep their proportions on any screen size (they are
laid out for 1600 by 900 and scaled). The panels are built in `scripts/hud.gd` and
`scripts/battle_ui.gd`, their look in `scripts/look.gd`; `res://tests/ui_checks.gd` presses every
button from three seats. They show only what the rules already let the player know, and change no rule.

### How orders work

You sit at a headquarters: the one you chose on the opening screen (on the test table, Moltke at the
Royal Headquarters or Benedek at HQ North Army, and P changes sides). You move nothing but yourself:
select your headquarters and right-click the map to ride there. Everything else gets an order:

1. Click a formation and press Tab until the order is addressed to the level you want.
2. Press O (or Enter, or right-click the map) and write the order in your own words, for example
   `Attack Chlum by way of Maslowed so that the enemy's right is turned.` You can also begin with
   the addressee: `To Horn: Support Fransecky.`
   - While you write, a click on the map puts in the name of the village, wood, stream or unit
     under the cursor; a right-click marks a point and writes "the point I have marked".
   - Three lists (verbs, qualifiers, intent) drop common words in at the cursor to save typing.
   - Your chief of staff reads the order back as he understood it: who, the task or steps, the
     objective, any reserve and limits, the freedom level and your intent. Words that depend on
     position ("the wood to your front", "the Austrian right flank", "the Crown Prince's right")
     are turned into names. A small spelling slip is corrected and shown.
   - The freedom level, 1 (detailed steps) to 5 (free hand), is inferred from how you write:
     many steps, routes, reserves and limits push it down; one task with your intent is a
     mission (3); a task with no objective on the ground is a directive (4); "as you see fit"
     is a free hand (5). A list under the read-back lets you override it.
   - A place that is not on the map, or a name that is not in the order of battle, stops the
     order before it is sent. A vague order goes out as written.
   - Send. The parser is `scripts/order_parser.gd` and runs offline.
3. A courier (yellow dot) rides from your headquarters at 12 km/h. He may be lost.
4. On arrival the commander is checked three ways with dice: does he understand it,
   how does he respond (comply, use judgement, exceed, query, delay, commit part,
   substitute his own plan, ignore), and how long he takes to get his troops moving.
5. His acknowledgement or question rides back to you and appears under Reports.

What he then does with the order:
- **Steps** are taken in turn: each starts when the troops on the one before have arrived.
  "With two battalions" sends the nearest units and leaves the others; a brigade told to
  send some battalions and keep the rest deploys its battalions to do it.
- **A reserve** is kept back, at the place named if there is one.
- **Limits** hold: "do not go beyond X" draws a line through X square to his line of
  advance and no march target crosses it, even for a commander who exceeds his orders.
  "Do not attack" keeps him to fire. A later order with only limits or a reserve in it is
  added to what he is doing.
- **Position words.** A commander given a mission or more (freedom 3 to 5) reads "the
  enemy's right" or "the wood to your front" again against the positions when the order
  arrives. One given detailed steps goes for the places named in the read-back.
- **Vague orders** are filled in by character. "Support Fransecky": an aggressive commander
  attacks the enemy in front of him, a cautious one sends half and holds the rest, others
  move up behind and wait. A by-the-book commander sends back a question.
- **Misreads** get something in the order wrong: the place (a neighbour or a name that
  looks alike), a clause (a limit, the reserve or a step is lost), or the scale (the whole
  force goes, nothing is kept back). You are not told; you find out from reports or with T.
  Every clause beyond two makes a misread a little likelier, and a stated intent less likely.
- **Questions.** A commander who asks waits where he is. Select him and write a clearer
  order, or just "Confirmed". If no answer comes within two rides and 20 minutes he acts on
  his own reading.
- **Counter-orders.** A new order replaces the old one when it arrives, not when it is
  sent. A change within the hour makes him half as slow again and disorders troops on the
  move; troops in contact need 6 more minutes to break off and may be shaken.
- **Recall.** R sends a fast rider (20 km/h, blue dot) after the last courier still on the
  road. If he catches him the order is never delivered.
- **Passing down.** A commander of several formations rewrites your order for each of
  them in his own manner. A methodical man keeps every limit; an impetuous one turns
  "pin" into "attack" and may lose a stop line in the retelling. Each subordinate may be
  slower than the rest and may misread his version. Only this one level is played out;
  below it a formation moves as a body. You do not see the rewritten orders: they are one
  line each in the umpire's notes (T).
- **Skipping the chain.** You may write to any unit. The read-back names the commanders
  you bypass and offers them copies (one more courier each). With copies he has no cause
  to ask, and his superiors leave those troops out of their own later orders.
- **Reports** ride back as short prose in the commander's voice, with the time written:
  when he meets the enemy, needs help, departs from the order, or has carried it out.
  The commanders directly under you also write every 50 to 95 minutes (sooner the more
  energetic), for their whole command, and only if something has changed. Their count of
  the enemy depends on their staff and runs high when they are hard pressed. "Report your
  situation." asks for one at the cost of a courier each way. Single units being shaken
  or tiring no longer reach you one by one (they stay in the umpire's notes); a fallen
  commander or a broken brigade still does.

Press T to see the umpire's notes: every roll and the reason for every decision.

National doctrine and structure change the result:
- Prussia: army > corps > division > brigade. Comfortable with freedom 3 to 4, good
  staffs, quick decisions, inclined to use judgement and to exceed orders.
- Austria: army > corps > brigade, no divisions. Comfortable with freedom 1 to 2, weaker
  staffs, slow decisions, inclined to query. Too much freedom overloads a commander.
- Saxony: corps > division > brigade under the Austrian army. In between.
Orders that bypass a commander raise the chance of a query, most of all in the Austrian army.

### How combat works

Every 3 minutes of battle time the umpire resolves a combat pulse (rules in `scripts/combat.gd`):

1. Fire. Every unit fires at the nearest enemy it can reach and see, all at once. Infantry fire
   depends on men able to shoot (formation), the rifle's rating and range bands, the target's
   density and cover. Guns add shell, shrapnel or canister by range. Fire at a target off to a
   flank counts half, so beyond 1 km guns take the nearest enemy in front of them first. Red
   lines show who is firing at whom. A halted unit turns to face the nearest enemy it can see
   within 1 km (30 degrees a minute); a battery with nobody in front of it turns to the
   nearest enemy it can reach. Troops that fall back in good order face front again where
   they halt; routed troops do not. Troops in field works keep the front the works were dug
   for. Placeholder markers show the fighting: grey powder
   smoke along the front of infantry that is firing, a yellow muzzle flash and smoke in
   front of guns, and red crossed bayonets on a white disc over units in a mêlée.
2. Morale. A unit that loses a tenth of its men in one pulse, or passes 25% or 50% losses,
   tests on two dice. It may become shaken (orange outline), fall back, or rout (red outline).
3. Assault. A unit ordered to Attack that reaches the enemy tests its nerve, then the defender
   tests his, and only if both stand is the odds die rolled. Flank and rear attacks count.
   Troops already falling back are followed up, not assaulted again. Mêlée losses fall on the
   battalions in contact: half of a brigade counter.
4. Prisoners and guns. Formed infantry within 300 m of routed troops takes a tenth of them
   prisoner each pulse, for three pulses; the last tenth of a wrecked unit surrenders. A
   battery with enemy infantry within 150 m and no escort within 150 m is overrun, and guns
   abandoned in a rout go to the nearest formed enemy within 500 m. A battery with enemy
   rifles on it inside their effective range limbers up and drives off, leaving the guns
   whose teams are shot down, unless it is ordered to stand fast or its way out is cut.
5. Rally. Routed units run, shed stragglers (0.2% a pulse, 10% of the unit at most, half of
   them returning on a rally), and may rally once out of fire.

A unit ordered only to Advance halts 100 m from the enemy and fires. The bar behind each
counter shows remaining strength. Combat reports ride to you by courier like everything else;
press T to see the enemy's side as the umpire does. Woods and villages give cover, and the
Austrians have the six gun emplacements they dug between Nedelist and Lipa. A work faces one way
and holds so many guns and men: it covers only that part of a unit, and only against what comes
over its front. A formation in contact that is ordered to withdraw must first break off: with
cover behind it (a formed line, guns, cavalry, the ground) and the enemy in front only it goes;
with none, or taken in flank or rear, it is a morale test, two harder with no cover. Exhausted infantry is not taken into a new assault. Infantry opens fire only
inside its effective range; a fire fight between halted troops slackens to a quarter after six
minutes until someone moves. Guns that have just fired stand in their own smoke and do not see
skirmishers coming on through standing corn until they are within 300 paces, unless the
skirmishers fire. Troops within 400 m support a fight only if they can see the enemy,
and a village covers only the 4,200 or so men who can line it. Infantry heading for an
enemy halts at the effective range of its own rifles and decides there whether to storm; nobody
stays halted within 75 m of a formed enemy in the open. A battery counts nothing hand to hand, open-order
infantry turns to meet an attack it can see, and troops surrender in numbers only when their way
out is cut. Open-order infantry mixed up by a fight it won or drew keeps its full weight
hand to hand, and troops that have routed stay shaken for the rest of the day.

On top of that (numbers are kept as named constants at the top of `scripts/combat.gd` and in
`tools/make_scenario.py`). Fire, straggling, prisoners, fatigue and commander losses were
calibrated in December 2026 against the scripted Königgrätz (see Testing against history):
a firing line shoots, and spends cartridges, at a quarter of its best rate over a pulse, and
guns hurt troops an eighth as much as first guessed. The rest are still first guesses.

- **Line of sight.** Hills, woods and villages hide troops, so guns cannot fire at what they
  cannot see and a reverse slope is real shelter. Troops within 250 m of a wood or village edge
  see out of it. A scenario can set `visibility_m` for mist (5 km if it does not).
- **Ammunition.** Infantry carry 80 (Prussia) or 60 rounds a man with 40 more in the carts; guns
  120 rounds each with 60 in the wagons. Firing spends them, slowly at long range. Below a
  quarter fire is halved, at nothing it stops. A unit halted and left alone refills.
- **Fatigue.** Marching, firing, being shot at, mêlée and charging tire a unit; rest restores
  it. Fire tires fully only in a real firefight (inside effective rifle range, or losing 1% of
  the unit in a pulse); distant or light fire tires a fifth as fast. Tired and Exhausted units march slower and fight worse hand to hand, and Exhausted
  units test morale at -1.
- **Cavalry charges.** Cavalry ordered to Attack pulls up 250 m out and charges at the next
  pulse, if it is steady, formed and its horses are not blown. Infantry answers with a
  close-range volley (heavier from breech-loaders) and a battery charged from the front with
  canister. Momentum, lances, countercharges and cavalry caught at the halt all count. Steady
  formed infantry attacked from the front is very hard to ride down; guns taken in flank can
  be captured. After any charge the horses are blown for about 10 minutes. Formed cavalry
  within 500 m of routed troops rides them down for prisoners.
- **Commanders.** Every commander has an eighth rating, Leadership. One with 7 or more adds
  +1 (9 or more, +2) to the morale and rally tests of his own troops within 400 m, and an
  aggressive one leads assaults in person for another +1. Commanders whose troops are in mêlée or lose 1%
  or more in a pulse are hit 1 time in 100 that pulse, 3 in 100 when leading in person: lightly wounded, carried off or
  killed. A successor takes over with ordinary ratings and the troops on the spot test morale.
- **Village garrisons.** Infantry halted in a village fires with 0.85 of the men the village can hold instead of its formation's share. Formed infantry in the same village defend it as one body, and when one is beaten they all leave. With the way back open a garrison is driven out formed and rallies 450 m behind; cut off, it lays down its arms (`research/village-fighting-problus-nieder-prim-1866.md`).
- **Falling back, and wood fighting.** A body that gives way goes straight back from the enemy unless that would take it further from its army's line of retreat (a point in the scenario): then it slides off sideways across the enemy's front. Infantry beaten in a wood and not cut off is forced back through it and is not routed; cut off, it lays down its arms (`research/falling-back-and-wood-fighting-1866.md`).
- **Field works and fire.** Of infantry halted in a field work, the men the work holds line its parapet and all fire; the rest stay in their formation (`research/rifles-behind-works-and-wood-edges-1866.md`).
- **Wood edges.** Infantry halted in a wood fires with at least 0.55 of its men: half or more of its companies line the edge, and inside it breaks up into companies that all fight. An estimate from the low end of six cases (`research/wood-edges-1866.md`).
- **What guns fire at.** A battery fires at the nearest enemy it sees. The enemy's guns are its target only while nothing nearer shows itself: before the wood of Sadowa the Prussian batteries could not draw the Austrian fire off the infantry (`research/what-guns-fired-at-1866.md`).
- **Shell on a wood or village.** Shell and shrapnel fired from beyond case-shot range at a body in a wood or village fall on everybody of that side in it, by numbers (`research/shelling-woods-and-villages-1866.md`).
- **Shelling what is not seen.** A battery also fires at troops in a wood or village it cannot see, if it sees the trees or roofs at the near edge and somebody of its own side sees the troops there (`research/shelling-what-is-not-seen-1866.md`).
- **Guns against guns.** Shell does a battery in action little harm (0.15, against 0.8 on infantry in the open): the artillery of 1866 hardly hit each other's guns (`research/the-gun-line-at-langenhof-1866.md`).
- **Hemmed in.** A body with a second formed enemy across its way back cannot slip away under cover: breaking off is a morale test for it (`research/the-retreat-by-rosberitz-1866.md`).
- **Hand to hand in woods and villages.** Infantry against infantry pays a third of the hand-to-hand bill there (nothing in the open, all of it in field works): bayonets were crossed "but seldom" (`research/hand-to-hand-in-woods-1866.md`).
- **Rifle fire by nerves, fatigue and training.** The share of rifle shots that tell falls to 75% for steady infantry under effective fire and 50% for shaken infantry, and in a straight line with fatigue from 100% fresh to 55% spent; the rate of fire falls with fatigue to 75%. Troops of higher morale rating lose less (Guard 70% of each fall, Austrian line 115%). Guns are not affected (`research/fire-morale-fatigue-1700-1945.md`).
- **No rifle fire through own troops.** Infantry whose line to its target passes through a formed body of its own side keeps its rifles silent and spends no cartridges; its guns still fire (`research/fire-on-small-bodies-1866.md`).
- **Rifled guns and smooth-bores.** A unit's guns are its rifled pieces and a share of smooth-bore 12-pounders (6 Prussian batteries in 16; the Saxons by their order of battle). Smooth-bores reach 1,400 m, carry shrapnel and have the better case shot. Rifled guns of both sides are rated alike (`research/artillery-1866.md`).
- **Brigade break.** When half the battalions of a brigade shown as battalions (B) are
  retreating or routed, its commander tests on the lower of his Leadership and the brigade's
  average Morale. If he fails the whole brigade goes back 1 km and its order is dead. A
  brigade fought as one counter reports its order dead when it falls back or routs. From then on its battalions do not halt within sight and reach of formed enemy troops: they go back a kilometre at a time until something covers them, and they still obey an order to withdraw (nothing else). A battalion that has laid down its arms no longer counts, so the rest can re-form without it (`research/broken-brigades-and-reserves-1866.md`).
- **Staff estimate.** The order panel has a "Staff estimate of an attack" button: the likely
  result in words and an expected loss, worked out from the real odds and then blurred by your
  own Staff rating (Moltke 10, Benedek 4). It counts only the enemy your side can see. The
  umpire's notes (T) show the true figures beside it.
- **Attacks in company and the decision to close** (`research/division-attacks-1866.md`).
  Brigades in contact with the same defender attack together at their combined weight and
  share the result; formed troops within 400 m count at half on either side, as in the staff
  estimate. A brigadier ordered to attack goes in with the bayonet at even weight or better.
  At worse odds he decides for himself (2d6 against Aggression and doctrine, the
  counter-charge test) and keeps to it for 15 minutes; if he decides against it he halts at
  rifle range, fires, and reports the position "too strong to storm". Infantry that fights
  as a skirmish line fed from company columns (Prussia) is thrown back, not routed, when it
  loses a hand-to-hand fight; closed masses rout as before.
- **Local initiative** (`scripts/reactions.gd`, run at the end of every pulse for both sides).
  Sources and confidence for each rule: `docs/design/combat-rules.md` and `research/defender-reactions-1866.md`.
  Commanders on the spot act without waiting for orders, so nobody has to micromanage them:
  - *Alarm.* A brigade that sees a formed enemy marching at it, within 1 km, reports up the
    chain ("about 6,000 enemy infantry advancing from the west, 560 m off").
  - *Counter-charge.* A steady, halted brigade with the enemy stalled within 150 m may go in
    with the bayonet (cavalry within 300 m: charge). The brigadier tests 2d6 against his
    Aggression, +1 Austrian (shock tactics), -2 Prussian and Saxon (fire tactics), +1 at odds
    of 3 to 2, +1 if the enemy is shaken or disordered, -2 from a village or wood, never out
    of field works and never at worse than 2 to 3. Afterwards the brigade returns to its ground.
  - *Support.* An uncommitted brigade within 1.5 km of a hard-pressed neighbour of its corps
    (shaken, in a mêlée, or facing 60% of its own strength at 500 m) may move up. The test, every 15 minutes, is
    2d6 against Initiative + 1, +1 Prussian, -1 Austrian (the army's habit of acting unasked),
    +1 in the same division. A brigadier who fails reports the trouble and asks for orders.
    Troops of another corps are helped only from within 750 m and only by an army whose habit
    of initiative is high; otherwise the brigadier reports and asks for orders.
  - A unit carrying out an order is never diverted. "Hold" at freedom level 1 forbids all of
    it, level 2 allows only the counter-charge.
- **Rapid fire against an assault.** Infantry standing its ground and attacked from the front
  fires 1.5 minutes at its full rate as the attack closes, half as much again with
  breech-loaders, before the attacker's closing test. A defender whose mêlée weight is 2 or 4
  times the attacker's adds 1 or 2 to his own closing test, and a unit fights hand to hand once
  a pulse at most.
- **Line of sight from the edge.** A unit sees, and is seen, from the edge of its footprint
  nearest the other unit as well as from its centre, so a brigade back from a crest still
  fires down the slope.
- **Regiment ratings.** Each brigade is rated from its own regiments: Austrian line regiments
  by nationality (the workbook's Austrian regiments tab), Feldjäger, Grenzer and fourth
  battalions on their own rows, cavalry by type, guns by battery type. Splitting a brigade
  (B) gives each battalion its own regiment's rating.

### Controls

- Left-click selects. Tab addresses the brigade, division, corps or army.
- Right-click the map writes an order. With your own headquarters selected it rides there.
- B shows a brigade's battalions, or re-forms it.
- Space runs or pauses the clock. [ and ] change the time rate (x1, x10, x60, x300).
- T umpire's notes. P change sides.
- U umpire mode: drag, stretch and turn counters, 1 2 3 formations, H halt, instant orders.
- WASD or right-drag pans, wheel zooms, Q/E rotate the view, V changes relief exaggeration (x1, x3, x5, x8).
- Middle-drag turns and tilts the view; Page Up and Page Down tilt it.
- C changes between the 3D view (perspective, free tilt, down to a few hundred metres from the
  ground) and the map table of the earlier builds (flat-on isometric).
- M changes the ground: landscape, landscape with contour lines, or the topographic map.
- In the 3D view, closer than about 2.5 km of ground on the screen, troops stand as figures
  in formation with their smoke; over them, and alone further off, stand board-game counters (below). G turns the figures off and on. K turns the day's rain and thick air off and on.
  Under about 1.2 km of ground on the screen corn stands on the fields and grass on the meadows,
  sinking into the ground as the view widens; within about 4 km of the eye trees have leaves.

### Layout

- `data/koniggratz.json`    scenario: relief, places, roads, sides, units.
- `tools/make_scenario.py`  rebuilds the unit list from the unit stats workbook
                            (needs openpyxl). Deployment anchors live at the top of this file.
- `tools/make_map.py`       regenerates `data/height.bin` and `assets/topo.png` from the Czech survey's
                            public services (needs numpy, Pillow and the network; frame in `tools/map_frame.py`).
- `tools/apply_survey.py`   puts the woods and roads of `data/survey_1852.json` into the scenario.
- `tools/make_ground.py`    paints `assets/ground.jpg`, the colour of the ground in the 3D view
                            (needs numpy, scipy and Pillow; no network).
- `scripts/terrain.gd`      the ground: height queries for the rules, and the drawn surface
                            (`assets/terrain.gdshader` lifts, lights and colours it).
- `scripts/troops.gd`       a unit as figures in formation, its colour, powder smoke and gun
                            flashes (`assets/figure.gdshader`). Display only.
- `scripts/figure_models.gd` the model of each figure in each pose: a placeholder built in code,
                            or the artwork of the same name in `assets/figures/`
                            (`docs/figure-art-pipeline.md`; `tools/export_figure_templates.gd`
                            writes the placeholders out as `.glb` templates in `art-templates/`).
- `scripts/grass.gd`        standing corn and grass over the fields (`assets/grass.gdshader`), in
                            tiles that thin out with distance from the eye.
- `scripts/trees.gd`        trees with leaves for the near and middle distance
                            (`assets/tree.gdshader`, `assets/leaves.png` painted by `tools/make_leaves.py`).
- `scripts/houses.gd`       the buildings near the eye: log house, brick house, barn, granary, gate,
                            town house, church and belfry (`assets/house.gdshader`).
- `scripts/look.gd`         colours and typeface of panels and text (EB Garamond, SIL Open
                            Font Licence, in `assets/fonts/`).
- `scripts/scenery.gd`      trees, houses, churches, ramparts, emplacements, roads and water of
                            the 3D view. Display only: no rule reads it.
- `scripts/counter.gd`      counter geometry draped on the ground, marching.
- `scripts/command.gd`      the obedience rules: checks, dice, doctrine. Numbers to tune live here
                            and in the `nations` and `commanders` blocks of the scenario.
- `scripts/combat.gd`       fire, line of sight, ammunition, fatigue, morale, assaults, charges,
                            commanders under fire, brigade break and the staff estimate.
                            Ratings come from the workbook.
- `tests/`                  headless checks run with `godot --headless --script`; `tests/history/` holds the scripted battles.
- `scripts/main.gd`         camera, input, selection, couriers, order panel, HUD.

### Placeholders (guesses to replace)

- The 3D view is scenery, not evidence. Woods, villages, works, roads and streams stand where
  the scenario puts them, but the looks of the single houses, the churches, the orchards,
  the trees along the brooks and the pattern of strip fields (each strip in its own crop of early July, painted by `tools/make_ground.py`) are generic stand-ins from a
  seeded generator. The fortress is a plain ring of ramparts, not its true trace. The sun
  stands where it stood at each hour of 3 July. The day's weather is shown (K turns it off):
  grey sky, flat light, a drizzle and thick air that fades the country out about 6 km beyond
  the point looked at. The record gives rain from dawn "until late in the afternoon" (Hozier,
  *Seven Weeks' War*) and fog and rain that "prevented any extensive view" in the morning
  (Prussian Staff History); that it thins from 15:00 and ends at 17:00, and the 6 km, are
  guesses. It is a picture only: the rules still see 5 km all day.
  Each unit has a board-game counter, near and far and in every view: a square card of about one size
  on the screen, in its side's colour, standing on a staff over the unit and squared to the viewer
  whichever way the map is turned. In the upper middle stands the
  standard sign in a frame (crossed belts for foot, one belt for horse, a shot for guns, a
  staff for headquarters; a small shot under the belts where a brigade has guns of its own)
  with the size mark above it (I, II, III, X, XX, XXX, XXXX; for guns read from their number:
  up to 8 one battery I, up to 32 a group II, more III, a convention of this game). The
  formation it belongs to runs up the left side and its own name down the right. The two large
  numbers along the bottom are **strength and morale**: hundreds of men (for guns, the number
  of guns) and the morale rating out of ten from the unit stats workbook. The numbers turn
  orange when the unit is shaken and red when it is going back or routed; a flash at the upper
  left shows it firing, crossed blades that it is hand to hand. Of an enemy known only by
  sight the card gives a round strength and "?" and no names. Cards of one side that would
  lie on one another form a stack, the strongest on top with the number of cards on a white
  tab at its corner; a second click on a stack turns up the next card. Every
  unit's true ground is tinted under its card, front edge heavier. Nearer than about 2.5 km of
  ground on the screen the troops themselves are shown on it (figures in the 3D view; bevelled
  blocks on the map table or with G).
- The figures are placeholders until the project's own artwork is in: blocky men, horses, guns
  and limbers built in code, with a token of each army's dress (Prussian spiked helmet,
  Austrian shako, Saxon cap) that is not a researched uniform. They step, and foot levels
  its rifles when firing, by swapping between two or three fixed poses; there is no skeleton
  and no loading drill. Artwork dropped into `assets/figures/` under the names in
  `docs/figure-art-pipeline.md` replaces them file by file; that road has been tried with an
  untextured template only.
- A march shows as a broad arrow on the ground from the unit to its objective, red for an
  attack and green otherwise (this game's colours). Troops moving over dry ground trail dust
  (none while the ground is wet, so on this day only toward evening or with K off); how wet
  stops it is a guess, and the dust has not been checked on screen.
- The fields are a pattern, not a survey: irregular blocks of strips, blocky plots and a few
  great fields, bent and laid along the slopes. The kinds follow Fanta et al. (Scientific
  Reports 12, 2022) on old Czech field systems; the sizes are measured off the real plots of
  1840 that Holas maps east of the Swiepwald (Archaeologia Polona 61, 2023, Fig. 3, CC BY 4.0).
  How many of each kind, and strips lying along the slope, are guesses.
- The Swiepwald is planted plot by plot from the same figure (`data/swiepwald_1866.json`, traced
  by eye, placed to about 80 m): firs, mixed wood, tall and man-high broad-leaved wood, two
  fellings with piled trunks, meadow. The kinds of tree are the picture only: the rules see
  one sort of wood everywhere inside its outline, so a felling fights as wood.
- Light in the Forward+ renderer is raised by 1.75 and given a little more contrast and colour
  (`FORWARD_GAIN` in `scripts/main.gd`). That comes from comparing one screenshot from a real
  machine with the OpenGL picture; it has not been seen in Forward+ itself.
- Grass and corn are grown from the colour of the ground picture, whose fields are a seeded
  pattern, so which field bears corn is not surveyed. They keep off roads and houses. The
  furrows, the wet sheen and the mist lying in the low ground while it rains are pictures
  only. Smoke lies along a firing front for most of a minute and hangs lower in the wet air
  (Hozier has the smoke "hanging heavily in the misty air"); the wind that carries it and
  slants the rain blows from the west-north-west at about 1.7 m/s, which is a guess: no account read gives the
  wind. Underwood along the wood edges, and the hedged gardens, yard gates and fruit trees by
  the houses, are generic stand-ins.
- Houses stand where the military survey of 1852-53 draws them (`data/villages_1852.json`, some 1,700
  buildings in 36 places; picture only, the rules still see a village as a circle). The
  survey draws masonry red and timber black (the usual reading of its colours; its key was not read),
  and that decides between brick and log houses. It is a reading by
  colour of a small-scale map: single buildings can be missed or mistaken, most of all where
  the sheet was read at a quarter of its size (all but ten places), and a house drawn on a road or in another
  house is moved or left out. Königgrätz and Milowitz are scattered as before. What a
  building was for is not marked, so barns and granaries are dealt out by chance. The kinds
  of building follow the National Heritage Institute's guide to the region (NPÚ Josefov 2015: low
  limewashed log houses with boarded gables until the end of the 19th century, giving way to brick
  with dressed gables and arched gates); colours and the shares of thatch, shingle and tile
  are guesses. Which villages had a church is checked for four places and general knowledge for
  the rest; its site in the village and its shape are stand-ins.
- Figures are tokens, not a count or a uniform plate: one foot figure stands for 15 men, one
  horseman for 8, one gun model for a gun; they stand four times life size so that they can be
  seen; coats are the side's counter colour (Saxons green), not researched dress; a brigade
  stands as its battalions in the places the scenario gives. Each battalion is drawn by its
  smaller bodies (skirmish chain, company columns and half-battalion for Prussians and Saxons;
  division masses for Austrians; squadrons; guns by battery) as
  `research/how-troops-stood-1866.md` sets out. Foot is drawn by what it is doing: closed
  columns away from the enemy, shaken out at the regulation's distances within 900 m of him
  (a guess), by companies at the outer houses of a village with a support and
  reserves behind them, along a wood's edge or a parapet. The deployed
  depth is drawn in full and so runs out behind the footprint the rules use. Guns on the move are drawn limbered behind a six-horse team (teams and limbers are not counted in the rules). Smoke shows who is firing, not
  how much, and hides nothing in the rules.
- The map is 28 by 24 km of real ground: heights are the Czech laser-scanned ground model
  (DMR 5G, sampled every 25 m) and the 37 villages stand at their surveyed places. The frame
  is tied to real coordinates (`map.crs` and `map.origin_m` in the scenario). Still to do
  (`research/accurate-map-koniggratz-1866.md`, stages 2 to 4): modern earthworks such as
  motorway embankments are still in the ground; streams follow today's courses, without the
  bends and ponds the old survey shows; roads, streams and field cover have no effect on movement.
- Woods (23, in the rules and the picture) and the main roads (picture only) are traced by eye
  from the military survey of 1852-53 (`data/survey_1852.json`), which was laid on the map by its
  villages to about 100 m. The survey is 13 years older than the battle; woods under about 5 ha,
  orchards and field paths are left out, and nothing is drawn beyond the two sheets used.
  On these woods, with six scripted orders re-sited to match them, 32 battles give Austria
  37,628 lost (42,812 in history), Prussia 8,049 (9,172) and Saxony 2,558 (1,501); no rule was
  tuned to it (`tests/history/koniggratz_1866_orders_on_surveyed_woods.md`). The Prussian First
  Army loses less than half of what it did in history, the 7th Division about 60%.
- Unit positions and the history test's objectives were sited on the earlier hand-built map
  and moved to the real ground with the villages round them (`tools/migrate_to_real_map.py`).
  March start times in the history test have not been re-timed for the true distances.
- The 133 counters are the rows of the workbook's brigade-level order of battle
  (v0.2). Each corps or division has an approximate anchor for about 08:00 on 3 July
  and its units are laid out around it in a standard pattern, not in their true positions.
  Exception: the brigades of Austrian II, III and IV Corps are placed one by one where
  they stood (IV Corps on the Chlum to Nedelist ridge with Brandenstein forward at
  Maslowed, II Corps from Maslowed to Horenowes with Henriquez at Trotina, III Corps
  around Lipa and Chlum), and the Saxons stand at Problus and Nieder Prim with X Corps
  at Langenhof and the reserves behind Chlum (Wagner, The Campaign of Königgrätz, and
  battlefieldanomalies.com; read off a small map, so good to a few hundred metres).
  The Prussian side is still on corps anchors.
- Footprints: infantry is sized from each brigade's real strength and the spacing
  research (0.65 m a file). A Prussian or Saxon battalion in line of company columns
  is men / 3 x 0.65 m wide (about 200 m at 935 men) and 126 m deep (skirmishers,
  supports 113 m back, 13 m columns). An Austrian battalion in line of division
  masses is 165 m wide at 1,018 men, pro rata, and 20 m deep. A brigade stands in two
  lines 190 m apart with 20 m between battalions, and its Jäger battalion, if it has
  one, 113 m in front (a Prussian 6-battalion brigade comes to about 650 by 316 m, an
  Austrian 7-battalion brigade to about 460 by 323 m). B puts each battalion at its
  place in that layout. Guesses: the 20 m interval, the Jäger screen, and Saxons
  using the Prussian formation. Other arms: batteries 15 m a gun by 25 m deep;
  cavalry 82 m a squadron by 10 m deep (workbook v0.4, Spacing tab).
- Combat and movement use the true footprint. Counters shallower than 25 m are drawn
  (and clicked) 25 m deep so they stay visible: a display floor, not a real size.
- Battalion names are derived from the composition text where it adds up, otherwise numbered.
- March rates come from the workbook. Infantry on a slope keeps the share of its pace
  length that Rziha measured (96% going up 5 degrees, 91% going down 5 degrees;
  research/height-effects-1866.md). The slope factor for cavalry and guns, the formation
  penalties and the wheeling rate are guesses. Roads, woods and rivers do not affect movement yet.
- Prussian battalions do not yet split into company columns.
- Combat: factors are first guesses from the combat rules doc except those calibrated against
  Königgrätz (above). The scripted battle still costs the Prussians more than two and a half times
  their real losses, mostly in the Second Army's assaults and in prisoners lost when brigades
  rout. Ammunition and fatigue figures are guesses of this prototype, not sourced. Not yet in: fog of war on the map (enemy counters are
  always drawn, though guns and the staff estimate respect line of sight), infantry pursuit,
  ammunition chosen by order, squares, the friendly-rout and cut-off-retreat morale triggers,
  weather. Prussian batteries all use the rifled row because the workbook does not yet say
  which were smoothbore.
- Obedience: every weight, target number and delay is a first guess. 17 commanders carry
  the rules doc's ratings; the rest use national defaults. Only two tasks exist (advance,
  hold). No combat, no initiative without orders, no reports of events yet.

## Licence

- **Code** (`scripts/`, `tools/`, `*.tscn`, `project.godot`): MIT, see [LICENSE](LICENSE).
- **Data, research and documentation** (`data/`, `research/`, `docs/`, `assets/`, this README):
  Creative Commons Attribution 4.0 International (CC BY 4.0), see [LICENSE-DATA](LICENSE-DATA).
  You may reuse them with credit to "Kriegspiel contributors" and a link to this repository.

Third-party sources cited in the research keep their own terms; the workbook's Sources tab lists them.

### Map data credit

Ground heights (DMR 5G), village reference points, stream courses and forest outlines: © ČÚZK
(Czech Office for Surveying, Mapping and Cadastre, www.cuzk.gov.cz), open data under CC BY 4.0,
resampled and simplified for the game.
