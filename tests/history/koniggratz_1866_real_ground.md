# Königgrätz on the real ground: a new baseline

Same 32 seeds as `koniggratz_1866_gun_duel.md`. No rule changed. The map is now the surveyed
ground (Czech laser model DMR 5G at 25 m) with the villages at their true places; units,
works and the script's objectives were moved with the villages round them
(`tools/migrate_to_real_map.py`), and the script's clock times were left as they were.
Before, on the hand-built map: Prussia 11,538, Austria 49,932, Saxony 1,967, ratio 4.6.

This is a baseline, not a calibration. The totals land near the record, but the parts moved:
the Saxons and the Elbe Army fight much less (496 and 812 against 1,501 and 1,647 in the
record; no Saxon loss before 13:00), Austrian X Corps and Prussian I Corps hardly fight at
all, and fewer guns and prisoners are taken. Nechanitz to Problus is 6.0 km on the real
ground against 3.4 km on the old map, and the script's start times were set for the old one.

32 battles, seeds 1 to 32.

## Losses

| | History | Mean | Median | 5% to 95% | Min to max |
|---|---|---|---|---|---|
| Prussia, all losses | 9,172 | 8,471 | 7,716 | 7,378 to 12,749 | 6,510 to 16,019 |
| Prussia, of which unwounded prisoners | 0 | 691 | 0 | 0 to 4,550 | 0 to 7,860 |
| Prussia, of which stragglers from routs | n/a | 47 | 2 | 0 to 142 | 0 to 753 |
| Prussia, guns lost | 0 | 1 | 0 | 0 to 11 | 0 to 18 |
| Austria, all losses | 42,812 | 41,966 | 42,487 | 34,380 to 49,179 | 33,669 to 51,961 |
| Austria, of which unwounded prisoners | 12,879 | 8,890 | 8,806 | 5,209 to 12,698 | 4,405 to 14,196 |
| Austria, of which stragglers from routs | n/a | 1,408 | 1,488 | 448 to 2,283 | 362 to 2,790 |
| Austria, guns lost | 187 | 114 | 113 | 85 to 147 | 59 to 167 |
| Saxony, all losses | 1,501 | 496 | 470 | 370 to 585 | 360 to 1,465 |
| Saxony, of which unwounded prisoners | 0 | 12 | 0 | 0 to 0 | 0 to 400 |
| Saxony, of which stragglers from routs | n/a | 0 | 0 | 0 to 0 | 0 to 14 |
| Saxony, guns lost | 1 | 0 | 0 | 0 to 0 | 0 to 0 |
| Austro-Saxon losses per Prussian loss | 4.8 | 5.2 | 5.2 | 3.5 to 6.5 | 2.5 to 6.9 |

## Losses by formation

| | History | Mean | Median | 5% to 95% | Min to max |
|---|---|---|---|---|---|
| austria / North Army |  | 41,966 | 42,487 | 34,380 to 49,179 | 33,669 to 51,961 |
| austria / North Army / 1st Light Cavalry Division |  | 22 | 8 | 0 to 70 | 0 to 75 |
| austria / North Army / 1st Reserve Cavalry Division |  | 1,085 | 969 | 660 to 1,813 | 588 to 2,798 |
| austria / North Army / 2nd Light Cavalry Division |  | 76 | 2 | 0 to 197 | 0 to 597 |
| austria / North Army / 3rd Reserve Cavalry Division |  | 925 | 742 | 295 to 2,485 | 218 to 2,520 |
| austria / North Army / Army Artillery Reserve |  | 38 | 28 | 10 to 108 | 2 to 150 |
| austria / North Army / I Corps |  | 3,177 | 2,388 | 1,163 to 7,255 | 1,076 to 8,145 |
| austria / North Army / II Corps |  | 5,428 | 5,059 | 3,487 to 8,696 | 3,318 to 9,258 |
| austria / North Army / III Corps |  | 11,786 | 11,938 | 9,056 to 13,690 | 8,477 to 13,826 |
| austria / North Army / IV Corps |  | 12,140 | 12,244 | 8,443 to 15,952 | 7,488 to 18,780 |
| austria / North Army / VI Corps |  | 3,270 | 1,869 | 1,037 to 7,633 | 683 to 8,096 |
| austria / North Army / VIII Corps |  | 4,005 | 3,382 | 1,814 to 7,322 | 1,558 to 8,139 |
| austria / North Army / X Corps |  | 12 | 0 | 0 to 89 | 0 to 136 |
| prussia / Elbe Army | 1,647 | 812 | 811 | 539 to 1,131 | 460 to 1,218 |
| prussia / Elbe Army / 14th Division |  | 188 | 148 | 75 to 418 | 61 to 557 |
| prussia / Elbe Army / 15th Division |  | 574 | 560 | 334 to 796 | 308 to 920 |
| prussia / Elbe Army / 16th Division |  | 27 | 16 | 0 to 98 | 0 to 142 |
| prussia / Elbe Army / Army troops |  | 23 | 23 | 19 to 27 | 17 to 28 |
| prussia / First Army | 5,260 | 3,485 | 3,108 | 2,772 to 4,521 | 2,486 to 11,667 |
| prussia / First Army / Army troops |  | 0 | 0 | 0 to 0 | 0 to 1 |
| prussia / First Army / Cavalry Corps |  | 354 | 237 | 60 to 1,009 | 16 to 1,199 |
| prussia / First Army / II Corps |  | 726 | 662 | 481 to 1,163 | 439 to 2,118 |
| prussia / First Army / III Corps |  | 6 | 0 | 0 to 32 | 0 to 80 |
| prussia / First Army / IV Corps |  | 2,398 | 2,152 | 1,806 to 2,722 | 1,728 to 10,359 |
| prussia / First Army / IV Corps / 7th Division | 2,120 | 1,770 | 1,460 | 1,076 to 2,120 | 1,052 to 10,037 |
| prussia / Second Army | 2,265 | 4,174 | 3,862 | 3,273 to 6,240 | 2,851 to 10,383 |
| prussia / Second Army / Guard Corps |  | 2,619 | 2,316 | 1,763 to 4,651 | 1,538 to 8,629 |
| prussia / Second Army / I Corps |  | 27 | 16 | 2 to 93 | 2 to 162 |
| prussia / Second Army / VI Corps |  | 1,528 | 1,533 | 1,095 to 1,915 | 1,004 to 2,113 |
| saxony / North Army |  | 496 | 470 | 370 to 585 | 360 to 1,465 |
| saxony / North Army / Saxon Corps |  | 496 | 470 | 370 to 585 | 360 to 1,465 |

## What caused the losses (mean per battle)

| | Fire | Hand to hand | Prisoners | Stragglers from routs |
|---|---|---|---|---|
| Prussia | 6,329 | 1,404 | 691 | 56 |
| Austria | 30,294 | 1,374 | 8,890 | 1,526 |
| Saxony | 473 | 10 | 12 | 1 |

## Ammunition used (mean per battle)

| | Cartridges per infantryman | Rounds per gun |
|---|---|---|
| Prussia | 6.5 | 47.4 |
| Austria | 0.9 | 70.9 |
| Saxony | 0.0 | 28.8 |

## Losses through the day (mean, cumulative)

| Time | Prussia | Austria | Saxony |
|---|---|---|---|
| 08:00 | 0 | 0 | 0 |
| 09:00 | 430 | 1,553 | 0 |
| 10:00 | 1,020 | 5,252 | 0 |
| 11:00 | 1,759 | 7,803 | 0 |
| 12:00 | 2,309 | 10,506 | 0 |
| 13:00 | 2,800 | 12,098 | 30 |
| 14:00 | 3,093 | 12,877 | 315 |
| 15:00 | 4,449 | 18,407 | 464 |
| 16:00 | 5,972 | 24,274 | 496 |
| 17:00 | 8,067 | 33,740 | 496 |
| 18:00 | 8,414 | 39,285 | 496 |
| 18:30 | 8,471 | 41,966 | 496 |

## When the Prussians took each place

| Place | History | Taken in | Median first taken | 5% to 95% | Held at the end or passed through | Retaken for a time |
|---|---|---|---|---|---|---|
| Swiepwald | 08:30 | 100% | 08:24 | 08:24 to 08:24 | 100% | 100% |
| Sadowa |  | 100% | 08:50 | 08:34 to 08:50 | 100% | 0% |
| Holawald |  | 100% | 08:37 | 08:37 to 08:37 | 100% | 3% |
| Problus | 15:00 | 100% | 15:27 | 15:27 to 15:29 | 88% | 12% |
| Horenowes |  | 100% | 12:37 | 12:35 to 12:37 | 100% | 0% |
| Maslowed |  | 100% | 13:48 | 13:48 to 13:48 | 100% | 0% |
| Nedelist | 14:30 | 100% | 14:53 | 14:48 to 14:57 | 100% | 0% |
| Chlum | 14:45 | 100% | 14:40 | 14:40 to 15:07 | 100% | 6% |
| Lipa | 16:00 | 100% | 15:58 | 15:56 to 16:00 | 94% | 6% |
| Rosberitz | 16:30 | 100% | 15:37 | 15:18 to 17:08 | 100% | 69% |
| Langenhof |  | 100% | 16:07 | 16:07 to 16:15 | 100% | 0% |

A village counts as taken when Prussian infantry is in it (250 m) and no formed enemy infantry is; a wood by the circle given in the plan. The Austrian history has Chlum partly retaken for a time (Österreichs Kämpfe III pp. 356-357), so "retaken for a time" there is not a fault.

## What happened (mean count per battle)

| Event | Prussia | Austria | Saxony |
|---|---|---|---|
| ammo_low | 3.1 | 12.1 | 0.0 |
| ammo_out | 4.2 | 39.1 | 0.0 |
| attack_broke_up | 0.7 | 9.5 | 0.0 |
| attack_held | 3.9 | 4.5 | 0.0 |
| attack_won_no_contact | 7.9 | 5.2 | 0.0 |
| brigade_broken | 0.0 | 0.5 | 0.0 |
| charge_turned_back | 0.1 | 2.1 | 0.0 |
| charge_won_no_contact | 0.0 | 0.3 | 0.0 |
| drew_off | 0.1 | 15.6 | 0.0 |
| exhausted | 3.1 | 12.8 | 0.0 |
| fell_back | 0.0 | 3.7 | 0.0 |
| limbered_up | 0.2 | 7.1 | 0.0 |
| melee_AP | 0.7 | 3.9 | 0.0 |
| melee_AR | 0.1 | 0.9 | 0.0 |
| melee_DB | 2.1 | 5.4 | 0.0 |
| melee_DR | 3.6 | 3.3 | 0.0 |
| melee_DS | 0.1 | 0.1 | 0.0 |
| melee_SO | 1.0 | 4.3 | 0.0 |
| order_dead | 11.9 | 27.3 | 0.1 |
| pursuit | 0.8 | 0.4 | 0.0 |
| rallied | 0.5 | 3.4 | 0.0 |
| routed | 0.0 | 6.5 | 0.0 |
| shaken | 0.0 | 3.1 | 0.0 |
| spent | 0.0 | 0.7 | 0.0 |
| tired | 19.9 | 45.4 | 1.0 |
| commanders killed or carried off | 0.2 | 1.2 | 0.0 |
| guns captured by assault | 113.2 | 1.4 | 0.0 |

## State of the armies at the end (mean number of units)

| | Steady | Shaken | Retreating | Routed | Tired | Exhausted | Ammunition low | Ammunition out |
|---|---|---|---|---|---|---|---|---|
| Prussia | 68.0 | 0.8 | 0.0 | 0.2 | 9.4 | 1.1 | 0.5 | 0.1 |
| Austria | 53.7 | 2.1 | 0.1 | 12.1 | 24.8 | 9.7 | 4.0 | 2.6 |
| Saxony | 9.0 | 0.0 | 0.0 | 0.0 | 1.0 | 0.0 | 0.0 | 0.0 |

