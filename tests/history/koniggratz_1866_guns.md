# Königgrätz with the gun rules and the Chlum gun line in batteries

Same 32 seeds as `koniggratz_1866_iii_corps_script.md`. Three things changed, all from
`research/guns-defended-and-taken-1866.md`: a battery under effective rifle fire limbers up or
loses its guns; only an escort standing within 150 m counts for the guns; IV Corps' 40 guns are
the five batteries of the staff history (p. 221), each taken to its own place by the script. No
number was set against the battle.

## Staged fights (`tests/gun_episodes.gd`, 20 runs each)

| Case | Record | Game |
|---|---|---|
| Battery of 8 sees one battalion coming | Goes, leaves none to two guns | Keeps 7.8 of 8 |
| Battery of 8 sees a whole brigade coming | | Keeps 4.7 of 8 |
| The same, a second brigade across its way out | Seven or eight of eight lost | Loses all 8, 20 of 20 |
| The same, a brigade of its own within 150 m | Guns safe with their infantry | Keeps 6.7 of 8 |
| The same, a brigade of its own halted 300 m behind | No gun line saved by troops near it | Keeps 5.0 of 8, by driving off |
| Prussian battery of 24, Austrian brigade in close order | Grape stopped a body in close order | Keeps 21.4 of 24 |

The one figure that is a guess is the minute a battery needs to limber up under fire. No source
gave it.

## Results

| | History | Before (script corrected) | With the gun rules |
|---|---|---|---|
| Prussia, all losses | 9,172 | 17,783 | 17,853 |
| of which prisoners | 278 missing | 2,033 | 2,220 |
| Prussian guns lost | 0 | | 12 |
| Second Army | 2,265 | 9,719 | 9,885 |
| Guard Corps | 1st Guard Division 1,060 | 3,378 | 3,468 |
| VI Corps | | 6,232 | 6,222 |
| First Army | 5,260 | 4,801 | 4,819 |
| Elbe Army | 1,647 | 3,263 | 3,149 |
| Austria, all losses | 42,812 | 43,478 | 45,016 |
| of which unwounded prisoners | 12,879 | 8,692 | 9,514 |
| Austrian guns lost | 187 | 225 | 187 |
| Saxony, all losses | 1,501 | 7,192 | 7,280 |
| Austro-Saxon loss per Prussian loss | 4.8 | 2.9 | 3.0 |
| Nedelist | 14:30 | 14:52 | 14:55 |
| Chlum taken and held (median) | 14:45 | 16:21 | 16:19 |
| Lipa | 16:00 | 15:42 | 15:43 |
| Rosberitz | 16:30 | 17:14 | 17:17 |

Austrian batteries limber up under rifle fire 4.4 times a battle, Prussian ones 0.6 times. The
Austrian guns lost come out at the historical 187; that is where the rules landed, nothing was
set to reach it. The battle totals and the time Chlum is held did not move.

## What the log shows now (seed 3)

- The gun line is cleared in nine minutes, as in history: at 14:36 Battery 10 limbers up before the
  2nd Guard Brigade and gets away whole, at 14:39 Battery 9 leaves three guns, at 14:45 III Corps'
  reserve artillery leaves five. Nobody stands in front of the guns any more.
- In history batteries 10, 4 and the two horse batteries lost seven or eight guns each, because
  the Guard came on them unseen through corn and mist or got between them and the village
  (Staff pp. 223-224). In the game they see the Guard coming over open ground and go in time.
- What holds the Guard now is Chlum itself. From 14:51 to 14:57 one battalion (II./IR 46) in the
  village stands off the 2nd Guard Brigade at 1.9 and 1.3 to 1 and then repulses it. In history
  that battalion was looking west and the village fell at 14:45.
- At 14:51 Brandenstein's brigade, beaten in the Swiepwald at 10:30, attacks on its own
  initiative, and at 14:57 Poeckh's drives the 1st Guard Brigade back at 2.4 to 1. The last
  battalion in Chlum gives way at 15:36.
- At 15:42 an Austrian brigade overruns the 1st Guard Division's batteries, which stand with no
  infantry within 150 m. Prussia lost no guns in the battle.

## Not touched

- A Guard brigade weighs half in the assault on Chlum village because it is disordered and tired
  from the gun line, and the village counts 1.5 for the battalion in it.
- Brigades beaten in the morning attack again in the afternoon as if fresh (the rule for troops
  staying shaken was not built).
- Whether batteries follow their own infantry forward without an escort.
- I Corps' scripted attack at 15:45 still has no page.
