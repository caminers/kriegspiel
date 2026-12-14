# Königgrätz with sited works, the fatigue change and breaking off

Same script as `koniggratz_1866_staff_history_script.md` (PR 16), same 32 seeds. Three rules were
added from `research/works-fatigue-breaking-off-1866.md`; the rules are in
`docs/design/combat-rules.md`. Nothing was adjusted after the run.

| | History | Script only (PR 16) | With the three rules |
|---|---|---|---|
| Prussia, all losses | 9,172 | 19,446 | 18,880 |
| of which prisoners | 278 missing | 3,865 | 3,312 |
| Second Army | 2,265 | 11,398 | 11,201 |
| Guard Corps | | 4,124 | 4,463 |
| VI Corps | | 7,239 | 6,710 |
| First Army | 5,260 | 4,907 | 4,861 |
| Elbe Army | 1,647 | 3,141 | 2,818 |
| Austria, all losses | 42,812 | 51,534 | 56,945 |
| Austrian guns lost | 187 | 169 | 228 |
| Austrian II Corps | about 6,000 | 17,086 | 17,566 |
| Austrian I Corps | about 10,000 | 2,423 | 4,330 |
| Saxony, all losses | 1,501 | 12,326 | 12,504 |
| Austro-Saxon loss per Prussian loss | 4.8 | 3.4 | 3.8 |
| Chlum taken and held (median) | 14:45 | 16:41 | 16:32 |
| Nedelist (median) | 14:30 | 15:01 | 14:54 |
| Rosberitz | 16:30 | 17:03 | 17:07 |

## What changed and what did not

The three rules made the battle run in the right order but hardly moved the totals. In the logged
battle (seed 1) the Guard now reaches the Chlum line at 14:51, overruns the guns in the works (38
taken), and drives off the battalion behind the village at 15:12. Austrian formations break off 15
times in that battle, II Corps' brigades mostly under cover of their guns.
Austrian III, VI and I Corps then counter-attack Chlum in the order history has them.

What still differs from the record:

1. **The Guard cannot hold Chlum.** One Guard brigade is repulsed by the single battalion in the
   village at 1.3 to 1 (a village multiplies the defender by 1.5), and the division is then thrown
   out by the first counter-attack at 15:15. In the record the village fell in a quarter of an hour
   and the division held it for two hours. The test counts Chlum as taken only once it is held.
2. **II Corps still loses 17,000.** Its brigades do break off, and are caught again by the next
   Prussian brigade a few hundred metres on. Most of the loss is fire, over two hours.
3. **Fire is still too deadly for both Austrians and Saxons**: 41,000 Austrian and 9,500 Saxon
   losses to fire, against about 20,600 Austrians lost other than as prisoners in history and 1,501
Saxons in all.

So the three suspects were real faults in the model, but they were not what holds the totals away
from history. The two that are left are the lethality of fire over hours at middling range, and how
much a village is worth to a battalion against a brigade. Neither was touched.

---

# Königgrätz, 3 July 1866: what the formations actually did

32 battles, seeds 1 to 32.

## Losses

| | History | Mean | Median | 5% to 95% | Min to max |
|---|---|---|---|---|---|
| Prussia, all losses | 9,172 | 18,880 | 18,834 | 14,419 to 22,756 | 14,109 to 24,269 |
| Prussia, of which prisoners | 0 | 3,312 | 3,328 | 0 to 6,726 | 0 to 7,277 |
| Prussia, of which stragglers from routs | n/a | 366 | 300 | 0 to 964 | 0 to 1,110 |
| Prussia, guns lost | 0 | 12 | 2 | 0 to 33 | 0 to 54 |
| Austria, all losses | 42,812 | 56,945 | 57,684 | 51,492 to 62,086 | 47,533 to 63,938 |
| Austria, of which prisoners | 22,170 | 10,704 | 10,816 | 7,908 to 12,825 | 7,201 to 14,367 |
| Austria, of which stragglers from routs | n/a | 1,937 | 1,864 | 1,086 to 3,067 | 1,034 to 3,468 |
| Austria, guns lost | 187 | 228 | 250 | 117 to 280 | 99 to 281 |
| Saxony, all losses | 1,501 | 12,504 | 13,204 | 8,725 to 14,379 | 8,040 to 16,005 |
| Saxony, of which prisoners | 0 | 2,295 | 2,259 | 1,002 to 3,436 | 359 to 3,901 |
| Saxony, of which stragglers from routs | n/a | 353 | 349 | 122 to 565 | 50 to 778 |
| Saxony, guns lost | 1 | 0 | 0 | 0 to 0 | 0 to 0 |
| Austro-Saxon losses per Prussian loss | 4.8 | 3.8 | 3.6 | 2.9 to 4.8 | 2.6 to 5.2 |

## Losses by formation

| | History | Mean | Median | 5% to 95% | Min to max |
|---|---|---|---|---|---|
| austria / North Army |  | 56,945 | 57,684 | 51,492 to 62,086 | 47,533 to 63,938 |
| austria / North Army / 1st Light Cavalry Division |  | 288 | 0 | 0 to 1,565 | 0 to 1,584 |
| austria / North Army / 1st Reserve Cavalry Division |  | 436 | 48 | 0 to 1,944 | 0 to 2,031 |
| austria / North Army / 2nd Light Cavalry Division |  | 454 | 374 | 34 to 1,226 | 19 to 1,640 |
| austria / North Army / 2nd Reserve Cavalry Division |  | 5 | 0 | 0 to 37 | 0 to 84 |
| austria / North Army / 3rd Reserve Cavalry Division |  | 53 | 0 | 0 to 203 | 0 to 248 |
| austria / North Army / Army Artillery Reserve |  | 1,042 | 990 | 0 to 2,165 | 0 to 2,699 |
| austria / North Army / I Corps |  | 4,330 | 4,180 | 1,152 to 9,260 | 822 to 12,068 |
| austria / North Army / II Corps |  | 17,566 | 17,671 | 12,529 to 22,461 | 8,967 to 23,468 |
| austria / North Army / III Corps |  | 10,139 | 8,855 | 6,749 to 15,287 | 6,249 to 16,259 |
| austria / North Army / IV Corps |  | 16,649 | 16,948 | 13,014 to 19,947 | 11,098 to 20,535 |
| austria / North Army / VI Corps |  | 401 | 174 | 0 to 1,186 | 0 to 3,085 |
| austria / North Army / VIII Corps |  | 4,663 | 4,342 | 1,582 to 8,839 | 1,485 to 10,088 |
| austria / North Army / X Corps |  | 917 | 892 | 586 to 1,082 | 559 to 3,757 |
| prussia / Elbe Army | 1,647 | 2,818 | 2,716 | 1,776 to 4,759 | 1,603 to 5,881 |
| prussia / Elbe Army / 14th Division |  | 747 | 638 | 213 to 1,075 | 174 to 4,241 |
| prussia / Elbe Army / 15th Division |  | 2,037 | 1,898 | 1,442 to 2,887 | 1,138 to 4,690 |
| prussia / Elbe Army / 16th Division |  | 34 | 30 | 0 to 86 | 0 to 138 |
| prussia / First Army | 5,260 | 4,861 | 4,496 | 3,622 to 8,178 | 3,314 to 10,443 |
| prussia / First Army / Army troops |  | 0 | 0 | 0 to 0 | 0 to 1 |
| prussia / First Army / II Corps |  | 1,109 | 1,075 | 1,015 to 1,280 | 953 to 1,339 |
| prussia / First Army / III Corps |  | 1 | 0 | 0 to 0 | 0 to 23 |
| prussia / First Army / IV Corps |  | 3,750 | 3,300 | 2,529 to 7,102 | 2,277 to 9,407 |
| prussia / First Army / IV Corps / 7th Division | 2,120 | 2,736 | 2,323 | 1,764 to 6,042 | 1,573 to 8,899 |
| prussia / Second Army | 2,265 | 11,201 | 10,789 | 7,292 to 15,791 | 7,024 to 16,930 |
| prussia / Second Army / Guard Corps |  | 4,463 | 3,915 | 2,968 to 7,575 | 2,772 to 7,925 |
| prussia / Second Army / I Corps |  | 29 | 6 | 0 to 149 | 0 to 160 |
| prussia / Second Army / VI Corps |  | 6,710 | 6,472 | 3,796 to 10,003 | 3,068 to 12,010 |
| saxony / North Army |  | 12,504 | 13,204 | 8,725 to 14,379 | 8,040 to 16,005 |
| saxony / North Army / Saxon Corps |  | 12,504 | 13,204 | 8,725 to 14,379 | 8,040 to 16,005 |

## What caused the losses (mean per battle)

| | Fire | Hand to hand | Prisoners | Stragglers from routs |
|---|---|---|---|---|
| Prussia | 10,646 | 4,556 | 3,312 | 399 |
| Austria | 40,991 | 3,312 | 10,704 | 1,958 |
| Saxony | 9,502 | 354 | 2,295 | 362 |

## Ammunition used (mean per battle)

| | Cartridges per infantryman | Rounds per gun |
|---|---|---|
| Prussia | 15.2 | 63.7 |
| Austria | 1.8 | 89.0 |
| Saxony | 0.4 | 52.2 |

## Losses through the day (mean, cumulative)

| Time | Prussia | Austria | Saxony |
|---|---|---|---|
| 08:00 | 0 | 0 | 0 |
| 09:00 | 314 | 780 | 30 |
| 10:00 | 1,255 | 3,438 | 63 |
| 11:00 | 2,680 | 7,312 | 96 |
| 12:00 | 4,238 | 9,909 | 131 |
| 13:00 | 5,607 | 15,136 | 3,948 |
| 14:00 | 6,766 | 19,739 | 7,345 |
| 15:00 | 11,119 | 27,607 | 9,962 |
| 16:00 | 14,841 | 37,290 | 11,402 |
| 17:00 | 18,121 | 46,113 | 12,036 |
| 18:00 | 18,789 | 53,679 | 12,443 |
| 18:30 | 18,880 | 56,945 | 12,504 |

## When the Prussians took each place

| Place | History | Taken in | Median first taken | 5% to 95% | Held at the end or passed through |
|---|---|---|---|---|---|
| Swiepwald | 08:30 | 100% | 08:20 | 08:20 to 08:20 | 100% |
| Sadowa |  | 100% | 08:19 | 08:19 to 08:19 | 100% |
| Holawald |  | 100% | 08:43 | 08:43 to 08:43 | 100% |
| Problus | 15:00 | 100% | 15:11 | 15:08 to 15:29 | 100% |
| Horenowes |  | 100% | 12:46 | 12:09 to 12:46 | 100% |
| Maslowed |  | 100% | 13:44 | 13:44 to 13:49 | 100% |
| Nedelist | 14:30 | 94% | 14:54 | 14:35 to 16:11 | 59% |
| Chlum | 14:45 | 100% | 16:32 | 16:22 to 16:51 | 100% |
| Lipa | 16:00 | 100% | 15:50 | 15:41 to 15:55 | 100% |
| Rosberitz | 16:30 | 100% | 17:07 | 17:00 to 17:36 | 100% |
| Langenhof |  | 100% | 16:13 | 16:13 to 16:17 | 100% |

## What happened (mean count per battle)

| Event | Prussia | Austria | Saxony |
|---|---|---|---|
| ammo_low | 7.4 | 29.3 | 1.0 |
| ammo_out | 20.9 | 77.2 | 1.9 |
| attack_broke_up | 1.5 | 5.7 | 0.3 |
| attack_held | 9.8 | 2.9 | 3.7 |
| attack_won_no_contact | 11.0 | 5.9 | 0.0 |
| charge_turned_back | 0.0 | 0.5 | 0.0 |
| charge_won_no_contact | 0.0 | 1.8 | 0.0 |
| exhausted | 9.4 | 13.9 | 0.0 |
| fell_back | 0.3 | 4.3 | 1.2 |
| melee_AP | 0.8 | 1.6 | 0.2 |
| melee_AR | 0.2 | 0.2 | 0.2 |
| melee_DB | 2.9 | 4.3 | 0.0 |
| melee_DR | 2.8 | 3.6 | 0.0 |
| melee_DS | 0.2 | 0.4 | 0.0 |
| melee_SO | 1.4 | 2.8 | 0.1 |
| order_dead | 16.4 | 24.2 | 4.3 |
| pursuit | 0.4 | 1.2 | 0.0 |
| rallied | 0.5 | 2.0 | 0.3 |
| routed | 0.2 | 6.5 | 1.3 |
| shaken | 0.3 | 4.9 | 0.6 |
| spent | 0.0 | 0.7 | 0.0 |
| tired | 38.4 | 47.6 | 4.1 |
| commanders killed or carried off | 0.2 | 2.5 | 0.4 |
| guns captured by assault | 176.0 | 10.5 | 0.0 |

## State of the armies at the end (mean number of units)

| | Steady | Shaken | Retreating | Routed | Tired | Exhausted | Ammunition low | Ammunition out |
|---|---|---|---|---|---|---|---|---|
| Prussia | 67.1 | 0.4 | 0.0 | 1.6 | 24.0 | 6.2 | 6.1 | 1.1 |
| Austria | 47.1 | 0.5 | 0.2 | 13.2 | 29.0 | 10.9 | 8.1 | 13.9 |
| Saxony | 6.6 | 0.0 | 0.0 | 2.4 | 3.3 | 0.0 | 0.0 | 1.0 |

