# Königgrätz with the script corrected from the Prussian staff history

The scripted orders in `koniggratz_1866.json` for the Second Army, the Austrian right, the Elbe
Army and the Saxons now follow the Prussian General Staff's *The Campaign of 1866 in Germany*
(English translation, 1872; read as OCR text from archive.org, id campaigningerma00abthgoog).
Each event's "why" gives the page. No combat rule or number was changed: `scripts/` is identical
to the division attacks branch, so its checks stand.

## What changed in the script

| Before | Now | Source |
|---|---|---|
| Poeckh and Archduke Joseph both attack the wood at 09:45 | Poeckh charges at 10:30; Archduke Joseph stays in reserve behind Maslowed | pp. 195-196 |
| Brandenstein fights on in the wood until 13:15 | Brandenstein rallies behind Maslowed from 11:00 | pp. 196, 216 |
| II Corps goes back whole at 13:15 to stand at Nedelist until 15:00 | Ordered off at noon. Württemberg and Saffran by Maslowed on Nedelist, Thom covering on the ridge, then all on to Lochenitz and Predmeritz; Henriquez held on the Trotina | pp. 214, 216, 220, 230 |
| IV Corps re-forms whole on the Chlum to Nedelist line at 13:15 | Order at 13:15. Brandenstein east of Chlum, Archduke Joseph from work III to work II, Poeckh behind him, guns in the works, Fleischhacker left in Cistowes until 14:30, then across the Guard's rear | pp. 216-217, 220-221, 227-228 |
| Appiano's brigade whole in Chlum | One battalion in the village, one behind it, five behind the crest south-west (the brigade is broken into battalions at 13:00) | pp. 221, 224 |
| The army reserve artillery stays at Wsestar | It goes to the plateau west of Nedelist after 10:00 | pp. 212, 220 |
| 1st Guard Division attacks Maslowed 12:45, Chlum 13:45, Rosberitz 15:00 | On the Maslowed plateau by 14:00, marches on Chlum at 14:00, on to Rosberitz at 14:45 | pp. 217-226 |
| Guard reserve artillery stays on the Horenowes heights | Forward to 1,300 paces at 14:15, to Chlum at 15:00 | pp. 222, 260 |
| 2nd Guard Division at Maslowed 14:00, attacks Lipa 15:00 | At Maslowed about 15:00, on Lipa at 15:15 | pp. 231, 257, 269 |
| 11th Division: Sendrasitz 12:15, Nedelist 13:45, Sweti 15:15 | Racitz by 12:00, Sendrasitz by 14:00, Nedelist 14:30 to 15:00, Sweti from 15:45 | pp. 215, 220, 228-229, 268 |
| 12th Division attacks Lochenitz 14:15 | Leaves the Horicka Berg 12:30, crosses the Trotina, halts before Lochenitz as corps reserve | pp. 220, 230 |
| Prussian I Corps reaches Chlum about 14:30 | Between Wrchownitz and Benatek at 15:00, Chlum about 16:15, Rosberitz 16:15 | pp. 209-210, 231, 269 |
| 15th Division marches on Hradek 10:30, storms the Prims 13:30 | Ordered 11:30, storms after breaking the counter-attack, 14:15 | pp. 245, 248-251 |
| Saxon counter-attacks 11:30 and 13:00 | 12:00 and shortly before 14:00, the second with two Austrian brigades | pp. 246-248 |
| 14th Division attacks Problus 14:15 | Formed 13:30, attacks about 14:45 | pp. 251-252 |

Where the record gives no clock time (the stages of II Corps' march between noon and 14:00) the
events are spaced evenly and say so. The harness has one new task, "deploy", which breaks a brigade
into battalions as the B key does.

The 32 battles were run twice. After the first run II Corps was found standing north of Nedelist at
14:30 in the path of the 11th Division, which the record excludes (the 11th Division met only gun
escorts and a surprised garrison), so Württemberg and Thom were sent straight on to the bridges and
the 32 battles were run again. The first run gave Prussia 18,978, Austria 52,897, Saxony 12,335;
the second run is the table below. No other change was made after seeing results.

## Result against the division attacks branch (same 32 seeds)

| | History | Before | Now |
|---|---|---|---|
| Prussia, all losses | 9,172 | 23,596 | 19,446 |
| of which prisoners | 278 missing | 4,960 | 3,865 |
| Second Army | 2,265 | 14,072 | 11,398 |
| Guard Corps | | 4,352 | 4,124 |
| VI Corps | | 7,624 | 7,239 |
| First Army | 5,260 | 5,913 | 4,907 |
| Elbe Army | 1,647 | 3,611 | 3,141 |
| Austria, all losses | 42,812 | 62,252 | 51,534 |
| Saxony, all losses | 1,501 | 14,994 | 12,326 |
| Austro-Saxon loss per Prussian loss | 4.8 | 3.3 | 3.4 |
| Chlum taken (median) | 14:45 | 16:23 | 16:41 |
| Nedelist taken (median) | 14:30 | 13:58 | 15:01 |
| Problus | 15:00 | 14:52 | 15:13 |
| Lipa | 16:00 | 15:27 | 15:48 |
| Rosberitz | 16:30 | 17:04 | 17:03 |

## What the corrected script shows

The correction closes about a fifth of the Prussian gap and the timings of Nedelist, Problus and
Lipa now fall close to the record, but Chlum still falls two hours late and the Second Army still
loses five times its historical figure. With the positions now taken from the record, the logs
point at the rules and the scenario, not the script:

1. **Chlum.** The Guard reaches the village on time (about 14:55 in the logged battle) and is thrown
   back by the single battalion in it. The scenario's "Chlum works" double the weight in a melee of
   everything within 600 m of the village in every direction, and Appiano's five battalions behind
   the crest count as supports in the works too, so a Guard brigade weighs 0.5 to 1 against one
   battalion. The record has batteries in works III and IV north-east of the village and no
   infantry works round it, and the garrison was facing west. The works in the scenario are a
   placeholder that has never been researched.
2. **Tired Guards.** Both brigades of the 1st Guard Division are "exhausted" by 14:30, which takes
   30% off their weight. The fatigue rates are guesses from the combat gaps build.
3. **II Corps cannot break off.** Its brigades march past the 11th Division within 700 m, halt when
   fired on and then stand in a fire fight for two hours (Austrian II Corps loses 17,000 in the
   test, about 6,000 in history; Prussian VI Corps 7,200). In the record II Corps got away to the
   bridges under its guns and cavalry. The game has no rule for a formation under orders to march
   off that is fired on from a flank.
4. **The Austrian reserves never fight for Chlum.** Because Chlum falls after 16:30, Austrian I and
   VI Corps (10,000 and 6,000 lost in history) lose 2,400 and 400.
5. **The order of battle sheet** names VIII Corps' brigades as before Skalitz (Fragnern, Kreyssern)
   and has four of them; on 3 July they were Schulz, Roth and Wöber. The army reserve artillery is
   one counter of 128 guns, so the 64 guns that went to Nedelist cannot be shown apart.

None of these was changed here. Each needs its own evidence first.

---

# Königgrätz, 3 July 1866: what the formations actually did

32 battles, seeds 1 to 32.

## Losses

| | History | Mean | Median | 5% to 95% | Min to max |
|---|---|---|---|---|---|
| Prussia, all losses | 9,172 | 19,446 | 17,920 | 14,725 to 26,037 | 14,307 to 27,213 |
| Prussia, of which prisoners | 0 | 3,865 | 2,628 | 482 to 9,163 | 0 to 9,489 |
| Prussia, of which stragglers from routs | n/a | 521 | 370 | 68 to 1,149 | 33 to 1,349 |
| Prussia, guns lost | 0 | 15 | 2 | 0 to 52 | 0 to 64 |
| Austria, all losses | 42,812 | 51,534 | 51,869 | 41,139 to 61,214 | 35,683 to 69,557 |
| Austria, of which prisoners | 22,170 | 9,415 | 9,106 | 5,540 to 14,786 | 3,348 to 16,298 |
| Austria, of which stragglers from routs | n/a | 1,758 | 1,726 | 814 to 2,769 | 461 to 3,525 |
| Austria, guns lost | 187 | 169 | 157 | 80 to 265 | 72 to 289 |
| Saxony, all losses | 1,501 | 12,326 | 12,715 | 9,355 to 14,175 | 8,051 to 14,510 |
| Saxony, of which prisoners | 0 | 2,184 | 2,283 | 1,015 to 3,235 | 414 to 3,467 |
| Saxony, of which stragglers from routs | n/a | 356 | 340 | 130 to 632 | 49 to 715 |
| Saxony, guns lost | 1 | 0 | 0 | 0 to 0 | 0 to 0 |
| Austro-Saxon losses per Prussian loss | 4.8 | 3.4 | 3.5 | 2.3 to 4.6 | 2.1 to 5.0 |

## Losses by formation

| | History | Mean | Median | 5% to 95% | Min to max |
|---|---|---|---|---|---|
| austria / North Army |  | 51,534 | 51,869 | 41,139 to 61,214 | 35,683 to 69,557 |
| austria / North Army / 1st Light Cavalry Division |  | 150 | 0 | 0 to 997 | 0 to 1,045 |
| austria / North Army / 1st Reserve Cavalry Division |  | 155 | 49 | 0 to 798 | 0 to 943 |
| austria / North Army / 2nd Light Cavalry Division |  | 294 | 230 | 19 to 789 | 1 to 1,416 |
| austria / North Army / 3rd Reserve Cavalry Division |  | 0 | 0 | 0 to 0 | 0 to 3 |
| austria / North Army / Army Artillery Reserve |  | 487 | 102 | 2 to 1,468 | 0 to 1,949 |
| austria / North Army / I Corps |  | 2,423 | 1,861 | 426 to 5,359 | 406 to 6,807 |
| austria / North Army / II Corps |  | 17,086 | 17,462 | 11,631 to 22,419 | 10,484 to 27,857 |
| austria / North Army / III Corps |  | 8,624 | 7,275 | 5,005 to 14,020 | 4,260 to 19,731 |
| austria / North Army / IV Corps |  | 16,287 | 16,640 | 10,449 to 21,464 | 9,450 to 23,248 |
| austria / North Army / VI Corps |  | 436 | 130 | 0 to 2,166 | 0 to 4,366 |
| austria / North Army / VIII Corps |  | 4,515 | 4,371 | 1,452 to 7,718 | 1,047 to 11,141 |
| austria / North Army / X Corps |  | 1,077 | 949 | 618 to 1,199 | 595 to 5,199 |
| prussia / Elbe Army | 1,647 | 3,141 | 2,848 | 1,646 to 5,911 | 1,515 to 6,405 |
| prussia / Elbe Army / 14th Division |  | 816 | 706 | 184 to 1,644 | 178 to 4,761 |
| prussia / Elbe Army / 15th Division |  | 2,263 | 2,051 | 1,162 to 4,702 | 1,057 to 5,106 |
| prussia / Elbe Army / 16th Division |  | 62 | 9 | 0 to 206 | 0 to 381 |
| prussia / First Army | 5,260 | 4,907 | 4,449 | 3,685 to 7,607 | 3,663 to 9,851 |
| prussia / First Army / Army troops |  | 0 | 0 | 0 to 0 | 0 to 3 |
| prussia / First Army / II Corps |  | 1,118 | 1,110 | 989 to 1,250 | 937 to 1,304 |
| prussia / First Army / IV Corps |  | 3,789 | 3,374 | 2,606 to 6,530 | 2,531 to 8,797 |
| prussia / First Army / IV Corps / 7th Division | 2,120 | 2,710 | 2,319 | 1,530 to 4,853 | 1,477 to 8,756 |
| prussia / Second Army | 2,265 | 11,398 | 10,769 | 7,587 to 17,121 | 6,712 to 17,447 |
| prussia / Second Army / Guard Corps |  | 4,124 | 3,635 | 2,236 to 6,645 | 2,039 to 7,656 |
| prussia / Second Army / I Corps |  | 36 | 1 | 0 to 169 | 0 to 347 |
| prussia / Second Army / VI Corps |  | 7,239 | 7,022 | 4,010 to 10,643 | 3,695 to 11,693 |
| saxony / North Army |  | 12,326 | 12,715 | 9,355 to 14,175 | 8,051 to 14,510 |
| saxony / North Army / Saxon Corps |  | 12,326 | 12,715 | 9,355 to 14,175 | 8,051 to 14,510 |

## What caused the losses (mean per battle)

| | Fire | Hand to hand | Prisoners | Stragglers from routs |
|---|---|---|---|---|
| Prussia | 10,914 | 4,145 | 3,865 | 578 |
| Austria | 37,544 | 2,817 | 9,415 | 1,784 |
| Saxony | 9,442 | 345 | 2,184 | 364 |

## Ammunition used (mean per battle)

| | Cartridges per infantryman | Rounds per gun |
|---|---|---|
| Prussia | 14.2 | 63.6 |
| Austria | 1.8 | 91.8 |
| Saxony | 0.4 | 48.3 |

## Losses through the day (mean, cumulative)

| Time | Prussia | Austria | Saxony |
|---|---|---|---|
| 08:00 | 0 | 0 | 0 |
| 09:00 | 314 | 771 | 30 |
| 10:00 | 1,268 | 3,437 | 63 |
| 11:00 | 2,665 | 7,000 | 96 |
| 12:00 | 4,150 | 9,636 | 131 |
| 13:00 | 5,636 | 14,704 | 3,948 |
| 14:00 | 6,795 | 19,275 | 7,339 |
| 15:00 | 11,129 | 27,070 | 9,953 |
| 16:00 | 15,347 | 34,713 | 11,320 |
| 17:00 | 18,510 | 42,771 | 11,926 |
| 18:00 | 19,292 | 48,700 | 12,252 |
| 18:30 | 19,446 | 51,534 | 12,326 |

## When the Prussians took each place

| Place | History | Taken in | Median first taken | 5% to 95% | Held at the end or passed through |
|---|---|---|---|---|---|
| Swiepwald | 08:30 | 100% | 08:20 | 08:20 to 08:20 | 100% |
| Sadowa |  | 100% | 08:19 | 08:19 to 08:19 | 100% |
| Holawald |  | 100% | 08:43 | 08:43 to 08:43 | 100% |
| Problus | 15:00 | 100% | 15:13 | 15:08 to 15:31 | 100% |
| Horenowes |  | 100% | 12:47 | 12:09 to 12:48 | 100% |
| Maslowed |  | 100% | 13:47 | 13:44 to 13:54 | 100% |
| Nedelist | 14:30 | 88% | 15:01 | 14:44 to 17:08 | 59% |
| Chlum | 14:45 | 97% | 16:41 | 16:23 to 17:15 | 97% |
| Lipa | 16:00 | 100% | 15:48 | 15:32 to 15:57 | 100% |
| Rosberitz | 16:30 | 100% | 17:03 | 17:00 to 17:22 | 97% |
| Langenhof |  | 100% | 16:13 | 16:13 to 16:13 | 100% |

## What happened (mean count per battle)

| Event | Prussia | Austria | Saxony |
|---|---|---|---|
| ammo_low | 7.3 | 29.6 | 1.0 |
| ammo_out | 20.4 | 78.1 | 1.9 |
| attack_broke_up | 2.0 | 4.2 | 0.4 |
| attack_held | 13.1 | 2.4 | 3.8 |
| attack_won_no_contact | 8.8 | 5.2 | 0.0 |
| charge_turned_back | 0.0 | 0.4 | 0.0 |
| charge_won_no_contact | 0.0 | 1.7 | 0.0 |
| exhausted | 20.3 | 20.8 | 1.5 |
| fell_back | 0.5 | 4.4 | 1.0 |
| melee_AP | 0.8 | 1.3 | 0.2 |
| melee_AR | 0.2 | 0.2 | 0.2 |
| melee_DB | 2.3 | 3.9 | 0.0 |
| melee_DR | 1.8 | 3.5 | 0.0 |
| melee_DS | 0.3 | 0.4 | 0.0 |
| melee_SO | 1.1 | 2.7 | 0.1 |
| order_dead | 16.2 | 19.9 | 4.4 |
| pursuit | 0.6 | 1.2 | 0.0 |
| rallied | 0.9 | 1.2 | 0.3 |
| routed | 0.4 | 5.6 | 1.4 |
| shaken | 0.2 | 4.2 | 0.7 |
| spent | 0.0 | 0.8 | 0.0 |
| tired | 41.3 | 46.9 | 6.4 |
| commanders killed or carried off | 0.2 | 2.2 | 0.5 |
| guns captured by assault | 121.3 | 12.5 | 0.0 |

## State of the armies at the end (mean number of units)

| | Steady | Shaken | Retreating | Routed | Tired | Exhausted | Ammunition low | Ammunition out |
|---|---|---|---|---|---|---|---|---|
| Prussia | 66.5 | 0.5 | 0.1 | 1.8 | 21.4 | 14.2 | 6.5 | 0.7 |
| Austria | 49.5 | 0.6 | 0.1 | 10.9 | 27.0 | 15.4 | 7.5 | 15.0 |
| Saxony | 6.6 | 0.0 | 0.0 | 2.4 | 3.8 | 0.5 | 0.0 | 1.0 |

