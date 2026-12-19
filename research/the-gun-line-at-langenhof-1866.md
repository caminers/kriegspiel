# The gun line at Langenhof, and guns against guns

Written 19 December 2026. Follows `what-guns-fired-at-1866.md`, which left one thing
untraced: the Austrian batteries shelling the Elbe Army's advance guard fired at nothing else.

## What the centre's batteries could see

One battle, 13:00, every Prussian unit within reach of each Austrian gun unit of the centre:

| Gun unit | Stood at (km) | Height | Prussian units in reach | Seen |
|---|---|---|---|---|
| III Corps artillery, in front of Lipa | 15.80, 10.35 | 302 m | 15 | 10 |
| Brigade Grivicic's battery | 15.45, 9.60 | 288 m | 15 | 4 |
| X Corps artillery reserve | 15.45, 9.30 | 286 m | 15 | 0 |
| 3rd Battery Division, Army Artillery Reserve | 15.68, 9.21 | 283 m | 13 | 0 |
| 4th Battery Division | 16.64, 9.30 | 292 m | 11 | 0 |
| Brigade Mondel's battery | 15.45, 8.80 | 281 m | 13 | 0 |
| Brigade Knebel's battery | 16.00, 8.35 | 276 m | 10 | 0 |

The brow from which the ground falls to the Bistritz runs north and south about x = 15.1
(286 to 293 m). The X Corps reserve and the 3rd Battery Division had been put 350 to 550 m
behind it. From there the valley, the First Army's batteries and its infantry are all hidden,
and the only enemy in sight was the battalion on the edge of the wood of Popowitz.

The record has the guns on the brow: III Corps' batteries "on the brow of the heights sloping
from Lipa towards Stresetitz" (Prussian Staff History pp. 200, 236-237), and "160 guns at Lipa
and Langenhof by 11:00" in "the great gun line" (*Österreichs Kämpfe* III pp. 280-281, 355).

## Changed

- X Corps artillery reserve stands at [15.12, 9.25] (`tools/make_scenario.py`).
- The 3rd Battery Division comes into line at [15.15, 9.65] at 10:30 and the 4th relieves it
  there at 14:30 (`tests/history/koniggratz_1866.json`).
- The brigades and their batteries are left where they were.

## What that showed

With the guns on the brow they see the First Army's batteries and, by the targeting rule, fire
at them. In 32 battles the Elbe Army fell from 2,627 to 2,332, but Prussia lost 19 guns a
battle (record: none). The II Corps' reserve artillery, 24 guns at 2 km, lost half its 600 men
in ninety minutes of the duel, broke and left its guns.

The record of gun against gun in 1866 is the opposite:

- After 90 Prussian guns had fired on 40 Austrian at 1,900 paces: "I found — nothing. Not one
  gun with broken wheels, not an atom of any limber-box torn to pieces by its explosion, not a
  horse with shattered limbs, absolutely nothing marked the place where the enemy's artillery
  had stood" (Hohenlohe, *Letters on Artillery*, p. 63).
- A battery that came into action under more than 100 guns at 1,350 paces had one man wounded
  coming up, and "when once it had taken up its position it suffered no loss at all" (p. 66).
- At Lubno, 4,000 paces, "the fire did but little harm on either side" (Staff History p. 245).
  The Saxon battery Heydenreich under the fire of the First Army's batteries "had only slight
  losses, as the enemy shot too short" (Saxon General Staff p. 226).
- The other way: south of Chlum, in a half-circle of more than 100 guns at close range for
  about an hour, "whole teams went down at a blow; some guns lost the whole of their
  detachments" (Hohenlohe p. 70).

The game rated shell against a battery at 1.2, half as much again as shell against infantry
(0.8). That figure had no source.

## Changed

Shell against a battery in action counts 0.15 (`combat.gd`, `SHELL_AT_BATTERY`, in
`gun_ammo`). Case shot inside 400 m is as before. The 0.15 is an estimate: by the old figure
the 90 guns at Horenowes would have cost the 40 about a quarter of their men in three quarters
of an hour, and the record is "nothing", so about a tenth of it. One check added; the older
check "an hour's duel costs both batteries men" now reads "costs men, but under one in twenty
on either side".

## Thirty-two battles

| | Record | Before (main 416e26b) | Guns on the brow | And shell on batteries 0.15 |
|---|---|---|---|---|
| Prussia | 9,172 | 10,304 | 10,366 | 9,661 |
| of it fire | | 7,665 | 7,728 | 7,052 |
| guns lost | 0 | 2 | 19 | 2 |
| First Army | 5,260 | 3,901 | 4,335 | 3,679 |
| II Corps | | 154 | 621 | 168 |
| 7th Division | 2,120 | 2,610 | 2,610 | 2,576 |
| Second Army | 2,265 | 3,777 | 3,700 | 3,661 |
| Elbe Army | 1,647 | 2,627 | 2,332 | 2,321 |
| advance guard (16th Division) | | 1,169 | 921 | 925 |
| Austria | 42,812 | 36,146 | 36,301 | 35,984 |
| of it unwounded prisoners | 12,879 | 10,087 | 9,851 | 10,093 |
| guns lost | 187 | 124 | 147 | 150 |
| Saxony | 1,501 | 2,394 | 2,485 | 2,461 |
| Losses per Prussian loss | 4.8 | 3.9 | 3.9 | 4.1 |

Prussia is 5% over the record, Austria 16% under, the ratio 15% under, Saxony 64% over.

All ten check scripts pass.

## Open

- The First Army's centre is short (3,679 against 5,260; the II and III Corps lose about 400
  between them). The record's guns shelled the Holawald and the villages on the Bistritz for
  five hours; here they fight the Prussian batteries instead, by the rule that guns answer
  guns. The Holawald was the case that did not fit that rule.
- The effect of gun fire by range and by the size and depth of the target.
- The Elbe Army is still 41% over, the Second Army 62% over.

Results: `tests/history/koniggratz_1866_gun_line.md`.
