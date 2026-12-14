# Königgrätz with the fire, support and village rules

Same script and same 32 seeds as `koniggratz_1866_three_rules.md` (PR 18). The rules come from
`research/fire-and-villages-1866.md` and are written up in `docs/design/combat-rules.md`. Their
sizes were set against the five staged fights in `tests/fire_episodes.gd`, not against this battle,
and nothing was adjusted after the run.

| | History | Three rules (PR 18) | With fire and village rules |
|---|---|---|---|
| Prussia, all losses | 9,172 | 18,880 | 19,630 |
| of which prisoners | 278 missing | 3,312 | 3,292 |
| Second Army | 2,265 | 11,201 | 11,889 |
| Guard Corps | | 4,463 | 4,806 |
| VI Corps | | 6,710 | 7,029 |
| First Army | 5,260 | 4,861 | 4,622 |
| 7th Division | 2,120 | | 2,362 |
| Elbe Army | 1,647 | 2,818 | 3,119 |
| Austria, all losses | 42,812 | 56,945 | 58,704 |
| of which to fire | | about 41,000 | 43,123 |
| Austrian guns lost | 187 | 228 | 234 |
| Austrian II Corps | about 6,000 | 17,566 | 18,166 |
| Austrian I Corps | about 10,000 | 4,330 | 4,757 |
| Saxony, all losses | 1,501 | 12,504 | 12,151 |
| Austro-Saxon loss per Prussian loss | 4.8 | 3.8 | 3.7 |
| Prussian cartridges per infantryman | about 1 (Hozier) | 15 | 15.8 |
| Chlum taken and held (median) | 14:45 | 16:32 | 16:39 |
| Nedelist (median) | 14:30 | 14:54 | 14:54 |
| Problus (median) | 15:00 | 15:11 | 15:14 |
| Rosberitz | 16:30 | 17:07 | 17:09 |

## The staged fights moved, the battle did not

The staged fights now sit on the record (wood held six hours at 14% loss against a record of 15%,
a 60 round pouch emptied in 45 minutes, a gun duel at 3 km that does next to nothing). The whole
battle hardly changed. Every difference in the table above is inside the spread between seeds.

To see why, the combat code now counts fire hits by weapon, range and whether the target was moving
(`fire_tally`, written into each battle's record by the test harness). Mean of four battles, seeds
1 to 4, hits on Austrian troops:

| Hit by | Range | Target halted | Target moving |
|---|---|---|---|
| Rifles | to 100 m | 20,650 | 7,760 |
| Rifles | 100 m to effective range | 6,570 | 8,230 |
| Guns | to 1,000 m | 1,040 | 200 |
| Guns | 1,000 m to effective range | 1,130 | 180 |
| Guns | long range | 1,330 | 200 |

On Saxon troops the same pattern: 4,890 of 7,970 hits are rifles inside 100 m. On Prussian troops
fire is spread evenly between guns (6,080) and rifles (4,970).

So the research's picture of long range fire lasting for hours was not the main cause. Long range
rifle fire is gone, long range guns were never large, and the totals stayed. Six tenths of the
Austrian fire loss is Prussian rifles inside 100 m, mostly against troops standing still. In the
game two lines end up halted within 100 m of each other and stay there: a marching unit is stopped
when an enemy is within 100 m ahead, and a brigadier who judges the enemy "too strong to storm"
halts where he is and engages by fire. The record has no case of formed bodies standing that close
for long: Austrian columns broke 60 to 150 paces from the line, the Prussians opened file fire at
250 paces, and after Rosberitz the Austrians "halted and commenced a standing fire" from a distance.

## Not touched

- Where a line halts to fire, and what happens to troops caught inside 100 m of a formed enemy. This
  is the remaining cause above. It needs the distances from the record collected first.
- Second Army's loss (five times history) and the late fall of Chlum.
- Austrian prisoners (10,629 against 22,170): too few Austrian units rout, they are shot down in place.
- "Out of ammunition" is reported for Austrian brigades whose infantry has fired two cartridges a
  man. The report is set off by the brigade battery's shells (88 rounds a gun fired); the wording
  should say which, and whether a battery fired itself empty by noon needs checking against the record.
