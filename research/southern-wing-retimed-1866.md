# The southern wing sited and timed again on the surveyed ground

18 December 2026. Chris asked for the Elbe Army and the southern wing of the history script to
be re-timed for the true distances once the real ground was in (PR 50). No rule is changed and
no number was set against the battle's losses.

Confidence: A = stated outright in the source. B = my reading of it. Game figures are measured
from 32 battles (seeds 1 to 32).

## Source

- PS: Prussian General Staff, *The Campaign of 1866 in Germany* (English translation, 1872),
  by page. Read from the scan at archive.org (campaigningerma00abthgoog).

## What was wrong

When the map was moved to the survey, each objective in the script was shifted with the
villages round it. On the southern wing that left the troops near the right villages at about
the right hours but not at the places the record names, and the two sides mostly did not meet:

| 32 battles on main before this | History | Game |
|---|---|---|
| Elbe Army | 1,647 | 797 |
| Saxony | 1,501 | 485 |

A battle followed unit by unit showed the Leib Brigade's attack at noon ending 1.5 km from the
nearest Prussians, and the woods the record names (Stezirek, Popowitz, the pheasantry) were not
on the map at all. The one wood there, "Prim wood", was a placeholder that fits none of them.

## What the record says

| # | Statement | Source | Conf. |
|---|---|---|---|
| 1 | Schöler's advance guard takes Nechanitz after a skirmish and mends the bridge; at 10:15 it is in the earthworks on the hill of Lubno. | PS 187-188 | A |
| 2 | About 11:00 the advance guard stands: right at Hradek (two battalions), centre on the heights from Hradek towards Lubno (two and a half battalions, two batteries), ten squadrons behind, left in and near Lubno (two and a half battalions). The head of the 15th Division begins to form east of Nechanitz. | PS 189 | A |
| 3 | At 11:30 the 15th Division, still crossing, is ordered by Hradek on Ober Prim, hussars to follow. The 14th Division is still beyond Nechanitz and is to go west of the Popowitz heights and through the wood on Problus. The reserve cavalry and the 16th Division stay back. | PS 245 | A |
| 4 | The advance guard goes forward on both wings: its left by Popowitz into the wood there, found empty, to its east edge; on its right one battalion through Neu Prim into the Stezirek wood, one by Neu Prim towards Nieder Prim, one by Jehlitz into the pheasantry. | PS 246 | A |
| 5 | The Leib Brigade attacks from the meadows south of Nieder Prim on Neu Prim and the pheasantry; two Prussian battalions go back on Jehlitz and Hradek with a loss of 2 officers and 105 men and 32 prisoners. A battalion coming out of the Stezirek wood opposite Ober Prim stops it. "It was now a quarter before 1 o'clock." | PS 246-247 | A |
| 6 | The 2nd Saxon Brigade arrives south of Nieder Prim at 13:30; "shortly before 2" it advances on Neu Prim and the Hradek wood, with Schulz's and Wöber's Austrian brigades on its left from Ober Prim along the north side of the Stezirek wood. | PS 247 | A |
| 7 | From 13:00 Canstein and the 30th Brigade wait inside the Stezirek wood; at 13:30 Stückradt reaches Neu Prim with six companies of the 29th. The 68th Regiment breaks the Austrians between Ober Prim and Neu Prim; their fugitives carry away two Saxon battalions; both Saxon brigades are ordered to rally behind the hill of Problus. | PS 248-249 | A |
| 8 | The 30th Brigade storms Ober Prim; the 29th and the advance guard's battalions go by Brunnen on Nieder Prim, whose garrison is "forced back on Problus". The 1st Saxon Brigade is sent to the south edge of the wood between Problus and Charbusitz. No hours are given. | PS 249-251 | A |
| 9 | Guns on the Lubno hill: 24 by about noon, the 14th Division's at 12:30, the reserve at 13:00, 66 after that, 4,000 paces from the Saxon line; later about 2,000 paces from Nieder Prim. | PS 245, 249, 251 | A |
| 10 | The 14th Division has not formed behind the Lubno hill before 13:30, goes to the wood between Popowitz and Problus and is ready by 14:30. About 15:00 the retreat is ordered and the 27th Brigade attacks Problus from the wood over 1,600 paces of open ground. | PS 251-253 | A |
| 11 | The 28th Brigade carries the west edge of the wood south-east of Problus (10 officers and 190 men); the 15th Division gets into its south edge; "by 4 o'clock this wood was completely cleared". Schimpff's Saxon division goes back on Rosnitz and Briza, Stieglitz's holds the wood as rearguard. The 16th Division is only then beginning to defile through Nechanitz. | PS 254, 270-272 | A |
| 12 | Piret's brigade attacks the 27th Brigade in Problus after the village is stormed, "about the same time as the attack on the wood". | PS 272 | A |
| 13 | VIII Corps stood "in the wood south-eastward of Problus, between Problus and Charbusitz": Schulz right, Roth left, Wöber east of the wood in second line; part of its infantry went early to the Stezirek wood and Ober Prim. The corps was "about 19 battalions". | PS 183, 245 | A |
| 14 | The Saxon 3rd Brigade had three battalions in Problus and two in Nieder Prim. | PS 244 | A |

## What is changed

**Map** (`data/koniggratz.json`, `assets/topo.png`). Ober Prim added as a village at its
surveyed place. "Prim wood" removed. Four woods added as ellipses sized from today's forest
outlines (© ČÚZK), not yet checked against 1866 maps: the Stezirek wood (410 ha), the
pheasantry (14 ha), the Popowitz wood (65 ha), the Hradek wood (92 ha). The wood already on the
map between Probluz and Bříza is the record's wood "between Problus and Charbusitz". The Lubno
hill is named at the ridge top 1 km east of Lubno, about 4,000 paces from Problus (B).

**Start places** (`tools/make_scenario.py`).

- The Elbe Army stands in its order of march on the Nechanitz road: advance guard at the town,
  then the 15th Division, the 14th, the reserve guns and horse, the 16th (rows 1 to 3, 11).
  The record does not say how far back each stood at 08:00; the gaps are guesses.
- The advance guard was seven battalions from several brigades with Goltz's hussars. The game
  has no such body, so Schöler's own 31st Brigade (six battalions) and the 14th Cavalry Brigade
  stand for it (B).
- VIII Corps is placed as row 13 has it.

**Script** (`tests/history/koniggratz_1866.json`): the 18 orders to the Elbe Army, the Saxons
before 16:00 and VIII Corps before 15:00 are replaced by 49, each sited by the place the record
names and carrying its page. Where the record gives an arrival and the game has no delay at the
bridge or in a wood, the order is held back so that the troops arrive when they did (the 15th
Division east of Nechanitz at 11:00, the 29th Brigade at Neu Prim at 13:30, the 14th Division
behind the Lubno hill at 13:30); each such order says so. The advance guard and the Saxon 3rd
Brigade are broken into battalions, as the record has them (rows 4, 14). Piret's attack on
Problus moves from 15:00 to 15:40 (row 12). Hours that are my reading are marked in the order.

Ober Prim and Nieder Prim are added to the places the test watches.

## Result, 32 battles

Full tables in `tests/history/koniggratz_1866_southern_wing_retimed.md`. "Before" is main at
1a88799 (real ground and the slope pace rule), same seeds.

| | History | Before | Now | Against the record |
|---|---|---|---|---|
| Prussia, all losses | 9,172 | 8,462 | 9,711 | 6% over |
| First Army | 5,260 | 3,381 | 3,291 | 37% under |
| Second Army | 2,265 | 4,284 | 4,293 | 1.9 times |
| Elbe Army | 1,647 | 797 | 2,127 | 29% over |
| Austria, all losses | 42,812 | 41,607 | 40,016 | 7% under |
| Austrian unwounded prisoners | 12,879 | 7,819 | 8,036 | 38% under |
| Austrian guns lost | 187 | 122 | 124 | 34% under |
| Saxony | 1,501 | 485 | 5,815 | 3.9 times |
| Austro-Saxon losses per Prussian loss | 4.8 | 5.0 | 4.8 | |

| Place taken (median) | History | Before | Now |
|---|---|---|---|
| Ober Prim | no hour | not watched | 14:53 |
| Nieder Prim | no hour | not watched | 14:49 |
| Problus | 15:00 | 15:24 | 15:30 |

- The wing now fights where and when the record has it, and the Elbe Army's loss is of the
  right order.
- Saxony is nearly four times its record: 4,110 of the 5,815 are from fire. Followed through
  four battles: the Leib Brigade loses 600 to 1,200 in its 45 minutes at noon; the 2nd Brigade
  600 to 1,700 in its advance; the battalions in the villages 1,900 and more. One battalion of
  the Nieder Prim garrison goes out towards the pheasantry of its own accord at about 12:30
  (the local-initiative rule) and is shot down there. Saxon guns lost are 12 against 1.
- Before the real ground went in, the same wing had been brought near its record (Saxony
  1,967) with the fights at placeholder places and the Leib Brigade meeting a whole division.
  With the fights at their true places against the true bodies, the rules cost the Saxons far
  too much. That is a matter for the rules, with evidence, and nothing was changed for it here.

## Seen, not changed

- **Rothkirch's brigade.** The order of battle sheet gives VIII Corps four brigades and still
  names them for the commanders who fell at Skalitz. Its "Kreyssern" (IR 8 and 74) is Schulz's
  brigade, its "Fragnern" (IR 15 and 77) Wöber's, its "Roth" (IR 21 and 32) Roth's. Rothkirch's
  (IR 25 and 71, 5,978 men) is not in the Staff History's account of the day, which counts the
  corps at about 19 battalions (row 13). It is left on the map, beside Wöber, until the sheet
  is checked against an Austrian order of battle.
- **The First Army** is 37% under its record and X Corps opposite it loses about 50 men. That
  was so before this change. Its objectives were moved with the villages in the same way and
  have not been gone through against the record.
- **Saxon morning positions.** The 2nd Brigade's outposts at Lubno, Popowitz and Tresowitz
  and the fight for Lubno (PS 188) are still left out.
- **The Saxon line of retreat.** The record has the corps go for the bridge at Placka and then
  Opatowitz and Pardubitz (PS 271); the script still sends it on Kuklena.
- `docs/images/deployment-overview.png` still shows the old start places of the Elbe Army.

## Not found

- Clock times for the storming of Ober Prim and Nieder Prim.
- Saxon losses by brigade.
- The hill inside the Stezirek wood where the 30th Brigade waited.
