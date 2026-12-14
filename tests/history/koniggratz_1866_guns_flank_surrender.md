# Königgrätz with the gun line, flank and surrender rules

Same script and same 32 seeds as `koniggratz_1866_halting.md` (PR 22). The rules come from
`research/chlum-and-prisoners-1866.md` and are written up in `docs/design/combat-rules.md`, "Gun
lines, open-order flanks and cut-off troops". No number was adjusted after the run.

The test's figure for Austrian prisoners is now the 12,879 unwounded of the Austrian staff history,
not all 22,170, because the game counts the wounded as losses.

| | History | Halting distances (PR 22) | With these rules |
|---|---|---|---|
| Prussia, all losses | 9,172 | 18,639 | 18,522 |
| of which prisoners | 278 missing | 2,719 | 2,084 |
| Second Army | 2,265 | 10,209 | 10,436 |
| Guard Corps | 1st Guard Division 1,060 | 4,004 | 3,858 |
| VI Corps | | 6,049 | 6,428 |
| First Army | 5,260 | 5,057 | 4,822 |
| Elbe Army | 1,647 | 3,374 | 3,264 |
| Austria, all losses | 42,812 | 43,020 | 44,482 |
| of which unwounded prisoners | 12,879 | 8,438 | 9,640 |
| Austrian guns lost | 187 | 187 | 197 |
| Austrian II Corps | about 6,000 | 13,204 | 13,258 |
| Saxony, all losses | 1,501 | 6,704 | 7,199 |
| Austro-Saxon loss per Prussian loss | 4.8 | 2.7 | 2.8 |
| Chlum taken and held (median) | 14:45 | 16:35 | 16:29 |
| Rosberitz | 16:30 | 17:11 | 17:13 |

## Staged fights (`tests/chlum_episodes.gd`, 20 runs each)

| Fight | Record | Game |
|---|---|---|
| Brigade ordered to attack a gun line with no infantry by it | Guns taken | Goes in 20 of 20, guns driven off or taken 20, brigade loses 1.7% |
| Austrian brigade attacks the flank of a Prussian brigade that sees it | Battalions wheeled to meet each threat | Succeeds 1 of 20 |
| Prussian brigade attacks the flank of an Austrian close-order brigade | | Succeeds 17 of 20 |
| Village attacked by two brigades from one side | Problus: few prisoners | Taken 18 of 20, no prisoners |
| Village attacked by two brigades from two sides | Rosberitz: "the greater part" laid down their arms | Taken 16 of 20, 19% of the garrison taken |

The last line is low against the record. Four in ten of a cut-off garrison are taken, the figure the
surrender result already used, and it was not raised.

## What moved and what did not

The rules do what they were built for in the staged fights, and in the battle no Prussian brigade
surrenders any more (Prussian prisoners fall by a quarter) and Austrian prisoners rise by 1,200,
in the logged battle from garrisons cut off in villages late in the day. The totals hardly move. Every difference in
the table except the prisoners is inside the spread between seeds.

The logged battle (seed 3) shows why the Second Army's loss and the time of Chlum did not move:

- At 15:15 and 15:30 the brigades of Benedek and Kirchsberg attack the two Guard brigades on the
  Chlum heights at 4.2 and 3.4 to 1 and throw them out. Those attacks are in the test script
  ("III Corps tries to retake Chlum from the Lipa side", one of the few events without a staff
  history page). The staff history says the opposite (p. 258): Kirchsberg's brigade had been moved
  south, Benedek's was "scattered in all directions" in the Lipa wood by the 2nd Guard Division's
  advanced guard, and III Corps "had now no more intact troops". The attacks that were made from
  that side were beaten off by four companies (p. 225).
- The Guard brigades are disordered and tired by then, which halves their weight, and the
  Austrian brigades count their neighbours as supports. A Guard brigade still declines to storm
  the reserve artillery because of the infantry near the guns.
- A battalion still takes a Guard brigade "in flank" while that brigade is itself storming guns:
  the rule lets that through, since it is fighting hand to hand on another side.

## Not touched

- The scripted III Corps counter-attack at 15:00, as above. Correcting it from the staff history is
  a change to the script, not to a rule.
- Beaten troops staying shaken for the day (not built, by decision).
- Saxon losses (7,199 against 1,501) and Prussian cartridges (9 a man against about 1).
