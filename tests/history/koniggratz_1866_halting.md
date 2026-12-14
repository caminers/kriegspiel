# Königgrätz with the halting distance rules

Same script and same 32 seeds as `koniggratz_1866_fire_villages.md` (PR 20). The rules come from
`research/halting-distances-1866-1870.md` and are written up in `docs/design/combat-rules.md`,
"Where troops halt in front of an enemy". Their distances are the rifle ranges already in the unit
stats workbook and the 100 paces of the record. Nothing was adjusted after the run.

| | History | Fire and villages (PR 20) | With halting distances |
|---|---|---|---|
| Prussia, all losses | 9,172 | 19,630 | 18,639 |
| of which prisoners | 278 missing | 3,292 | 2,719 |
| Second Army | 2,265 | 11,889 | 10,209 |
| Guard Corps | | 4,806 | 4,004 |
| VI Corps | | 7,029 | 6,049 |
| First Army | 5,260 | 4,622 | 5,057 |
| 7th Division | 2,120 | 2,362 | 3,000 |
| Elbe Army | 1,647 | 3,119 | 3,374 |
| Austria, all losses | 42,812 | 58,704 | 43,020 |
| of which to fire | | 43,123 | 28,960 |
| of which prisoners | 22,170 | 10,629 | 8,438 |
| Austrian guns lost | 187 | 234 | 187 |
| Austrian II Corps | about 6,000 | 18,166 | 13,204 |
| Austrian IV Corps | | 16,210 | 13,127 |
| Austrian I Corps | about 10,000 | 4,757 | 4,218 |
| Saxony, all losses | 1,501 | 12,151 | 6,704 |
| Austro-Saxon loss per Prussian loss | 4.8 | 3.7 | 2.7 |
| Prussian cartridges per infantryman | about 1 (Hozier) | 15.8 | 9.2 |
| Chlum taken and held (median) | 14:45 | 16:39 | 16:35 |
| Nedelist (median) | 14:30 | 14:54 | 14:56 |
| Problus (median) | 15:00 | 15:14 | 15:17 |
| Rosberitz | 16:30 | 17:09 | 17:11 |

## What moved

Austrian and Saxon losses to fire fell by a third and by a half. The Austrian total and the guns
lost now sit on the historical figures, which is partly luck: the make-up is still wrong (8,400
prisoners against 22,170, so too many are shot and too few are taken), and II Corps still loses
twice what it did.

Hits on Austrian troops by rifles, mean per battle (PR 20 figures from four battles, these from 32):

| Range | Target | PR 20 | Now |
|---|---|---|---|
| to 100 m | halted | 20,650 | 6,360 |
| to 100 m | moving | 7,760 | 1,520 |
| 100 m to effective range | halted | 6,570 | 11,160 |
| 100 m to effective range | moving | 8,230 | 5,960 |

The fight has moved out to rifle range. The 6,360 still taken at under 100 m while halted are
troops in villages, woods and works, where the rule allows close fire, and troops facing about to
draw back.

The staged assault in `tests/assault_episodes.gd` also moved: an Austrian brigade storming a
standing Prussian brigade now loses 6 men for 1 and succeeds 16% of the time (before 11 for 1 and
9%), because it is no longer shot at point blank for a pulse before it decides.

## What did not move

- **Prussian losses** (18,639, twice history). Second Army still loses four and a half times what it
  did. Prussian losses are now more hand to hand (6,377) and less fire (9,200), so the loss ratio
  fell to 2.7. The Prussian problem is not where lines halt: it is the Guard and VI Corps fighting
  their way into a formed line that in history was caught changing front, and Chlum falling two
  hours late.
- **Saxon losses** (6,704 against 1,501), still mostly rifle fire at 100 to 300 m on halted troops.
- **Cartridges** (9 a man against Hozier's "barely exceeded one").
- **Austrian prisoners**, as above.
