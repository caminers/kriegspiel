# Königgrätz with the later attacks at Chlum corrected

Same 32 seeds as `koniggratz_1866_disorder_shaken.md`. Three changes, all from
`research/attacks-on-chlum-after-1445-1866.md`. No number was set against the battle.

1. **The measure.** A village counts as taken when Prussian infantry is in it (250 m, the game's
   village) and no formed enemy infantry is. Before, no Austrian infantry or guns could stand
   within 600 m, which history's Chlum fails at 14:45 too (Staff pp. 221, 224). This changes what
   the report compares, not the battle. A new column shows how often the other side got back in.
2. **The rule.** A brigade marches unasked to troops of another corps only in an army whose habit
   of initiative is high. Elsewhere its commander reports and asks for orders. Inside a corps
   nothing changed.
3. **The script.** VI Corps: Rosenzweig on Rosberitz, Waldstätten behind him, Rosenzweig on into
   Chlum, then Jonak, Hertwek and Waldstätten on Chlum. I Corps: Poschacher on Rosberitz,
   Ringelsheim then Leiningen on Chlum, Knebel of X Corps behind, Abele left out (Österreichs
   Kämpfe III pp. 355-361). The record gives none of these a clock time after 15:15; the times
   are guesses and say so. I Corps keeps the script's earlier 15:45.

## Checks

`tests/reactions_checks.gd`, three new: a Prussian brigade 700 m behind troops of another corps
moves up; an Austrian one in the same place does not march in 90 minutes; its commander reports
and asks for orders. All four check scripts report no failures; the staged fights ran clean.

## Results

| | History | Before (disorder rules) | Now |
|---|---|---|---|
| Prussia, all losses | 9,172 | 16,237 | 16,397 |
| of which prisoners | 278 missing | 988 | 1,358 |
| Second Army | 2,265 | 9,044 | 8,985 |
| Guard Corps | 1st Guard Division 1,060 | 3,504 | 3,804 |
| VI Corps | | 5,399 | 5,092 |
| First Army | 5,260 | 4,504 | 4,721 |
| Elbe Army | 1,647 | 2,689 | 2,691 |
| Austria, all losses | 42,812 | 50,259 | 48,421 |
| of which unwounded prisoners | 12,879 | 11,813 | 11,077 |
| Austrian guns lost | 187 | 220 | 214 |
| Austrian I Corps | about 10,000 | 3,963 | 1,511 |
| Austrian VI Corps | | 1,960 | 1,678 |
| Austrian X Corps | | 2,027 | 3,325 |
| Saxony, all losses | 1,501 | 7,920 | 7,925 |
| Austro-Saxon losses per Prussian loss | 4.8 | 3.6 | 3.5 |

| Place | History | Before, median (600 m circle) | Now, median | 5% to 95% | Retaken for a time |
|---|---|---|---|---|---|
| Chlum | 14:45 | 16:15 | 15:10 | 14:55 to 16:49 | 9% |
| Nedelist | 14:30 | 14:52 | 14:46 | 14:43 to 14:59 | 31% |
| Problus | 15:00 | 15:16 | 15:20 | 15:11 to 15:42 | 0% |
| Lipa | 16:00 | 15:42 | 15:53 | 15:45 to 16:09 | 0% |
| Rosberitz | 16:30 | 17:24 | 17:09 | 17:04 to 17:30 | 0% |

The times before and now are not the same measure, so most of Chlum's hour is the measure and not
the battle.

## What it shows

- Chlum is taken 25 minutes after history at the median, and the Austrians get back into it in
  about one battle in eleven. In history they did.
- The totals hardly moved. Prussian losses are still 1.8 times the record, the Saxons' five times.
- **The reserve's attacks do not cost what they cost in history.** Austrian I Corps loses 1,500
  men where the record has 10,000 in twenty minutes, and less than before. In the logged battle
  (seed 3) Rosenzweig drives the 1st Guard Brigade back at 15:57 and, with Waldstätten, throws
  the 2nd out at 16:09; Jonak's brigade makes two brigades of the 11th Division give way without
  contact; Leiningen's reaches the 1st Guard Brigade at 16:24, six minutes before its corps'
  retreat order, and the Guard gives way before contact. In history the Guard and I Corps'
  advanced guard shot these attacks down from three sides. I Corps' brigades start 1.7 to 2.5 km
  from Chlum; the Austrian history has the corps deploy to its right first and gives no times.
  Not touched.
- In the same battle Kirchsberg's brigade still marches at 15:15 to support Appiano's garrison.
  Both are III Corps, so the new rule does not apply; the script sends it away at the same minute.
  Wimpffen's of X Corps no longer goes.

## Open

- When and from where I Corps attacked, and when it was ordered back.
- Why Prussian brigades on the Chlum height give way before the reserve's attacks instead of
  stopping them by fire.
- Prussian losses in the Second Army (four times the record) and the Saxons'.
