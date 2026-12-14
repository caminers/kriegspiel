# Königgrätz with the disorder and stay-shaken rules

Same 32 seeds as `koniggratz_1866_guns.md`. Two rules changed, both from
`research/chlum-village-and-beaten-troops-1866.md`: open-order infantry mixed up by a fight it won
or drew keeps its full weight hand to hand, and troops that have routed stay shaken for the day.
No number was set against the battle.

## Staged fight (`tests/chlum_episodes.gd`, case 4, 20 runs)

| Case | Record | Game |
|---|---|---|
| Brigade against one battalion in a village, fresh | Carried at the first onset | Taken 20 of 20 |
| The same, mixed up by a fight it has just won | Carried at the first onset | Taken 18 of 20 |

## Results

| | History | Before (gun rules) | Now |
|---|---|---|---|
| Prussia, all losses | 9,172 | 17,853 | 16,237 |
| of which prisoners | 278 missing | 2,220 | 988 |
| Prussian guns lost | 0 | 12 | 9 |
| Second Army | 2,265 | 9,885 | 9,044 |
| Guard Corps | 1st Guard Division 1,060 | 3,468 | 3,504 |
| VI Corps | | 6,222 | 5,399 |
| First Army | 5,260 | 4,819 | 4,504 |
| Elbe Army | 1,647 | 3,149 | 2,689 |
| Austria, all losses | 42,812 | 45,016 | 50,259 |
| of which unwounded prisoners | 12,879 | 9,514 | 11,813 |
| Austrian guns lost | 187 | 187 | 220 |
| Saxony, all losses | 1,501 | 7,280 | 7,920 |
| Austro-Saxon loss per Prussian loss | 4.8 | 3.0 | 3.6 |
| Nedelist | 14:30 | 14:55 | 14:52 |
| Chlum taken and held (median) | 14:45 | 16:19 | 16:15 |
| Lipa | 16:00 | 15:43 | 15:42 |
| Rosberitz | 16:30 | 17:17 | 17:24 |

Prussian losses fall by 1,600, of which 1,200 are prisoners, and the Austrians lose 5,200 more, so
the ratio moves from 3.0 to 3.6. Austrian prisoners come to within a tenth of the record. Austrian
losses are now 7,400 over the record, and the Guard's losses and the time Chlum is held did not
move.

## What the log shows now (seed 3)

- 14:51: the 2nd Guard Brigade attacks II./46 in Chlum at 1.9 to 1, a stand-off. 14:54: it goes in
  again at 2.7 to 1 (it was 1.3 before) and drives the battalion out. The village falls nine minutes
  after the gun line, against a quarter of an hour in history.
- 15:12 to 15:21: the same brigade routs two more of Appiano's battalions south of the village,
  then its attack on a third breaks up.
- What keeps Chlum from being "held" until after 16:00 is now what comes afterwards: at 14:48
  Archduke Joseph's brigade attacks the 1st Guard Brigade, which gives way before contact; from
  15:15 Kirchsberg's and Wimpffen's brigades come up on their own initiative; at 15:42 Hertwek's
  brigade drives the 1st Guard Brigade back at 1.1 to 1; at 16:21 Leiningen's attacks. The test
  counts a place as held only when no formed enemy infantry is left near it.

## Not touched

- Archduke Joseph's brigade attacking at 14:48: in history its two battalions by Chlum "did not
  hold out long" and the rest "retreated likewise" (Staff pp. 223-224).
- Brigades of other corps (Kirchsberg, Wimpffen) marching to Chlum on their own initiative.
- The Austrian total, now 7,400 over the record, 31,500 of it to fire.
- I Corps' scripted attack at 15:45 still has no page.
