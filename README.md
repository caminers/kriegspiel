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

### How orders work

You sit at a headquarters: Moltke at the Royal Headquarters, or Benedek at HQ North Army
(P changes sides). You move nothing but yourself. Everything else gets an order:

1. Select a formation and press Tab until the order is addressed to the level you want.
2. Right-click the map. Choose the task, a freedom level from 1 (detailed steps) to
   5 (free hand), and whether to state your intent. Send.
3. A courier (yellow dot) rides from your headquarters at 12 km/h. He may be lost.
4. On arrival the commander is checked three ways with dice: does he understand it,
   how does he respond (comply, use judgement, exceed, query, delay, commit part,
   substitute his own plan, ignore), and how long he takes to get his troops moving.
5. His acknowledgement or query rides back to you and appears under Reports.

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

1. Fire. Every unit fires at its nearest enemy in range, all at once. Infantry fire depends on
   men able to shoot (formation), the rifle's rating and range bands, the target's density and
   cover. Guns add shell, shrapnel or canister by range. Red lines show who is firing at whom.
2. Morale. A unit that loses a tenth of its men in one pulse, or passes 25% or 50% losses,
   tests on two dice. It may become shaken (orange outline), fall back, or rout (red outline).
3. Assault. A unit ordered to Attack that reaches the enemy tests its nerve, then the defender
   tests his, and only if both stand is the odds die rolled. Flank and rear attacks count.
4. Rally. Routed units run, shed stragglers, and may rally once out of fire.

A unit ordered only to Advance halts 100 m from the enemy and fires. The bar behind each
counter shows remaining strength. Combat reports ride to you by courier like everything else;
press T to see the enemy's side as the umpire does. Woods and villages give cover, and the
Austrians have field works at Chlum and Lipa.

### Controls

- Left-click selects. Tab addresses the brigade, division, corps or army.
- Right-click the map writes an order. With your own headquarters selected it rides there.
- B shows a brigade's battalions, or re-forms it.
- Space runs or pauses the clock. [ and ] change the time rate (x1, x10, x60, x300).
- T umpire's notes. P change sides.
- U umpire mode: drag, stretch and turn counters, 1 2 3 formations, H halt, instant orders.
- WASD or right/middle-drag pans, wheel zooms, Q/E rotate the view, V changes relief exaggeration.

### Layout

- `data/koniggratz.json`    scenario: relief, places, roads, sides, units.
- `tools/make_scenario.py`  rebuilds the unit list from the unit stats workbook
                            (needs openpyxl). Deployment anchors live at the top of this file.
- `tools/make_map.py`       regenerates `data/height.bin` and `assets/topo.png` (needs numpy, Pillow).
- `scripts/terrain.gd`      height field mesh and height queries.
- `scripts/counter.gd`      counter geometry draped on the ground, marching.
- `scripts/command.gd`      the obedience rules: checks, dice, doctrine. Numbers to tune live here
                            and in the `nations` and `commanders` blocks of the scenario.
- `scripts/combat.gd`       fire, morale, assault and rout. Ratings come from the workbook.
- `scripts/main.gd`         camera, input, selection, couriers, order panel, HUD.

### Placeholders (guesses to replace)

- The map is 28 by 24 km. Relief is hand-built from approximate summit heights and
  stream lines, not survey data. Village positions are approximate.
- The 133 counters are the rows of the workbook's brigade-level order of battle
  (v0.2). Each corps or division has an approximate anchor for about 08:00 on 3 July
  and its units are laid out around it in a standard pattern, not in their true positions.
- Footprints: infantry brigade 700 by 450 m, battalions 250 by 200 m (Prussian),
  170 by 40 m (Austrian), 200 by 100 m (Saxon); batteries 15 m a gun by 25 m deep;
  cavalry 82 m a squadron by 10 m deep (workbook v0.4, Spacing tab).
- Combat and movement use the true footprint. Counters shallower than 25 m are drawn
  (and clicked) 25 m deep so they stay visible: a display floor, not a real size.
- Battalion names are derived from the composition text where it adds up, otherwise numbered.
- March rates come from the workbook; slope and formation penalties and the wheeling
  rate are guesses. Roads, woods and rivers do not affect movement yet.
- Prussian battalions do not yet split into company columns.
- Combat: every factor is a first guess from the combat rules doc. Not yet in: line of
  sight (guns fire through hills), ammunition, fatigue, proper cavalry charges, commanders
  hit, brigade break, the staff estimate, Leadership. One rating per nation and arm so far.
- Obedience: every weight, target number and delay is a first guess. 17 commanders carry
  the rules doc's ratings; the rest use national defaults. Only two tasks exist (advance,
  hold). No combat, no initiative without orders, no reports of events yet.

## Licence

- **Code** (`scripts/`, `tools/`, `*.tscn`, `project.godot`): MIT, see [LICENSE](LICENSE).
- **Data, research and documentation** (`data/`, `research/`, `docs/`, `assets/`, this README):
  Creative Commons Attribution 4.0 International (CC BY 4.0), see [LICENSE-DATA](LICENSE-DATA).
  You may reuse them with credit to "Kriegspiel contributors" and a link to this repository.

Third-party sources cited in the research keep their own terms; the workbook's Sources tab lists them.
