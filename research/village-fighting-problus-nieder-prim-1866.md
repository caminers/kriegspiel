# How Problus and Nieder Prim were stormed and held, and what the game does instead

19 December 2026. Chris asked to merge PR 52 and "start that research": the village fighting
on the Saxon wing, where the game still gives the Saxons three times their recorded loss. This
note sets the record of the two villages, from both sides, against what the game does with
them. Three rules were proposed; Chris chose "Build all three" the same evening, and the last
section says what was built and what it did.

Confidence: A = stated outright in the source. B = my reading or arithmetic. Game figures are
from 8 logged battles (seeds 1 to 8) on main 7418449.

## Sources

- Prussian General Staff, *The Campaign of 1866 in Germany*, pp. 251-254 ("Staff").
- Saxon General Staff, *Der Antheil des Königlich Sächsischen Armeecorps am Feldzuge 1866*,
  pp. 223-232 ("Saxon"): the defenders' own account, with the garrison placed company by
  company and its losses battalion by battalion.
- `research/fire-and-villages-1866.md` for nine other villages (who took them and how fast).

## Problus

| | Record | Source |
|---|---|---|
| Garrison | 3rd Rifles, 9th and 10th Battalions, one company of the 11th: 13 companies, about 3,000 men (B) | Saxon p. 230, A |
| How it stood | 8 companies on the edge and in a farm, 1 in support, 4 in reserve behind the two ends | Saxon p. 230, A |
| During the attack | 3 of the reserve companies sent out on both flanks to fire into the attack from the side: 11 or 12 of 13 companies firing | Saxon p. 231, A |
| Attackers | 27th Brigade, 4 battalions, joined by a fusilier battalion and 3 companies: about 5½ battalions. The 28th Brigade went past the village against the height south of it | Staff p. 252, Saxon p. 229, A |
| Approach | 1,600 paces of open ground from 14:30, under five rifled batteries until these drove off | Staff p. 252, Saxon pp. 229-230, A |
| The fight | "A lively and well-aimed fire" from the edge; the leading battalion lay down behind a bank 400 paces off and the attack on that wing stood still; the main body broke in at the centre between two battalions; fighting from farm to farm | Saxon p. 231, Staff p. 253, A |
| Over by | Before three (Piret's counter-attack on the lost village came "after three") | Saxon p. 232, A |
| Attackers' loss | 4 battalions: 21 officers, 367 men. The leading battalion alone 12 officers and nearly 200 | Staff p. 253, Saxon p. 232, A |
| Defenders' loss | 3rd Rifles about 120, 9th about 60, 10th about 30: "a little over 200" | Saxon p. 232, A |
| Unwounded prisoners | "Only most insignificant" (Saxon). The Prussians counted 300 prisoners, "the most part of whom were wounded" | Saxon p. 232, Staff p. 253, A; the two do not agree |
| What became of the garrison | Went back by order on Rosnitz. The Rifles rallied 600 paces behind the village; the 10th, "not directly attacked, rallied quickly behind Problus and marched off in firm order" | Saxon p. 231, A |

## Nieder Prim

| | Record | Source |
|---|---|---|
| Garrison | 12th Battalion, two companies of the 11th, 4th Rifles, with the 8th Battalion beside them | Saxon p. 223, A |
| How it ended | Given up as Ober Prim fell and the place was turned; the battalions went off through the gardens to Problus and up the village to the wood, "hotly followed by the enemy's fire", and were collected again by a quarter to three | Saxon pp. 223-224, A |
| Defenders' loss | Two companies about 30, 12th Battalion 40, 4th Rifles 60: about 130 killed and wounded, "not very considerable, as the troops had mostly stood under cover" | Saxon p. 224, A |
| Unwounded prisoners | 2 officers and "a small number" of men, cut off as the village was left. The Prussians counted 170 prisoners | Saxon p. 224, Staff p. 251, A |

So the two garrisons, about six battalions, lost some 340 men between them and almost no
unwounded prisoners, and cost the troops who stormed Problus more than they lost themselves.

## What the game does

| | Record | Game |
|---|---|---|
| Saxon 3rd Brigade's five battalions, all losses | about 340 in the two villages | about 1,800 a battle (B: fire 1,100, hand to hand 380, prisoners 350) |
| Storms of a village | Problus once, by one brigade, against the whole garrison | 26 storms in 8 battles, each against one battalion |
| Odds | 5½ battalions on 3¼, behind walls | 4.5 to 1 at the median, up to 10 to 1 |
| Result | Broken into at the centre, given up by order, rallied 600 paces back | "Routed" 25 times in 26, in one three-minute pulse |
| Loss in the storm | Attackers 388, defenders about 210 | Attackers 42, defenders 126, each time |
| Afterwards | Marched off formed | Followed up, 60 to 80 prisoners a battalion, then shot as they run |
| The 14th Division's loss for the day | 27th Brigade 388 at Problus, 28th Brigade about 200 in the wood | 310 for both brigades |

Three things in the rules produce this:

1. **Each battalion is stormed alone.** A garrison of three battalions is three defenders. The
   one attacked has its village weight (1.5) and its neighbours in the same village count
   half. Against it the game throws every attacking unit within reach as a partner: the 27th
   Brigade, the 28th, and battalions of the advance guard, about 14,000 men, where the record
   has one brigade at the village and the other going past it.
2. **A beaten garrison routs.** At those odds the dice give "defenders routed" nearly every
   time; close-order troops then run, are followed, and lose prisoners. The record has both
   garrisons leaving by order with the way back open, rallying a few hundred paces behind,
   and losing almost no unwounded prisoners. Prisoners came where the way out was cut:
   Chlum taken from three sides, Rosberitz entered "on all sides", the farm at Podol
   (`research/fire-and-villages-1866.md`; Staff pp. 72, 224, 261).
3. **A garrison fires with a quarter of its men.** The Saxon formation's fire fraction, 0.25,
   is one company in four out as skirmishers, which is how the record shows them in the open
   (`research/broken-brigades-and-reserves-1866.md`). In Problus 8 companies of 13 lined the
   edge and 3 more went out on the flanks to fire: about 0.85 of the garrison. The game's
   own staged case of a brigade storming a village over open ground under a battery
   (`tests/fire_episodes.gd`, case 4, built on Problus) gives the attackers a loss of 2.2%
   against the record's 9 to 10%.

## Proposed rules (general, both sides)

1. **Infantry holding a village fires as a line along its edge**, not in its field formation:
   the fire fraction of the men the village can hold becomes that of a two-rank line (0.9 in
   the combat rules table; Problus shows 0.85). Applies to any nation's infantry halted in a
   village; the capacity rule already in the game (`village_holds`) limits it. Measured
   against the staged Problus case, not the battle total.
2. **A garrison is one defender.** Formed infantry of one side in the same village weigh in
   full, not half, in the defence of any of them, and give way together.
3. **A garrison driven out with its way back open goes back formed.** It is "driven back",
   not routed, and is not followed among its ranks; it lays down its arms only when cut off,
   as now. Evidence: Problus and Nieder Prim (A, both sides), the Guard out of Rosberitz
   (Staff p. 262), against Chlum, Rosberitz and Podol for the cut-off case.

Not proposed, because the evidence here does not reach it: a limit on how many attackers can
come at one village (the 28th Brigade passing Problus is one case), and the hand-to-hand loss
inside a village. The Prussian and Saxon counts of prisoners at Problus (300 mostly wounded
against "most insignificant" unwounded) cannot both be read as the same thing; the Saxon
return for the whole day, 87 unwounded prisoners, is the firmer figure.

## What was built, and what it did

Chris chose "Build all three" on 19 December 2026. In `scripts/combat.gd`:

1. `fire_fraction`: infantry halted in a village fires with 0.85 of the men the village can
   hold (`GARRISON_FIRE`, the 11 companies of 13 at Problus), its formation's share otherwise.
   The same share spends its cartridges.
2. `_defence_weight`: formed infantry in the same village as the body attacked weighs in full.
   `_garrison_leaves`: when that body gives way or is beaten, the rest of the garrison goes
   back with it.
3. A garrison that gives way or is beaten with its way back open falls back formed, 450 m
   (`GARRISON_BACK`, the 600 paces at which the Rifles rallied behind Problus), and is not
   routed. Cut off, it lays down its arms as before.

In the history script the 3rd Brigade's order to hold its villages is now at freedom 1, so its
battalions do not leave the walls for a bayonet charge on their own (they did in the first
trial; the record has companies sent out to fire from the flanks, not to charge).

Three new checks in `tests/combat_checks.gd`; all ten check scripts pass.

**Staged cases.**

| | Record | Before | After |
|---|---|---|---|
| Brigade storms a village over 1,200 m under a battery (`fire_episodes` 4): attackers' loss | 9 to 11% | 2.2% | 12.2% |
| the same: defenders' loss | about 7% | 8.1% | 10.0% |
| the same: village taken | taken | 14 of 20 | 8 of 20 |
| Village attacked from one side (`chlum_episodes` 3): garrison made prisoner | few | | 0% |
| Village attacked from two sides: garrison made prisoner | "the greater part" | | 17% |
| Brigade against one battalion in a village | carried at once | 19 of 20 | 19 of 20 |

**32 battles.**

| | Record | Before (main 7418449) | After |
|---|---|---|---|
| Saxony, all losses | 1,501 | 4,492 | 4,702 |
| by fire | | 2,638 | 3,319 |
| hand to hand | | 928 | 700 |
| unwounded prisoners | 87 | 831 | 619 |
| Elbe Army | 1,647 | 2,833 | 3,143 |
| 14th Division | about 590 at Problus and the wood | 310 | 394 |
| Prussia, all losses | 9,172 | 12,134 | 12,775 |
| Austria, all losses | 42,812 | 35,402 | 35,852 |
| Austro-Saxon losses per Prussian loss | 4.8 | 3.4 | 3.3 |
| Problus taken | 15:00 | 15:35 | 15:29 |

The rules do what the record shows in the staged fights, and in the battle the Saxons' prisoners
and hand-to-hand losses fall and the attackers pay more. The Saxon total does not fall: what
the garrisons no longer lose as prisoners they lose to fire. Traced in 8 battles: a battalion
driven out of Problus formed walks back under the rifles of every Prussian brigade and
battalion within 300 m at once (two brigades and four battalions, some 14,000 men, in the
battle traced), and one battalion of 925 lost 700 men in a quarter of an hour that way. The
record's garrisons went back "hotly followed by the enemy's fire" and lost 130 and 210 in all.

**What is left** is therefore not in the village rules: it is how much fire a small body
draws. Every unit within range fires its whole front at the nearest enemy, however small, so a
battalion counter takes the fire of brigades whose front is five times its own. Whether a
firing line could bring more rifles to bear than its target's front allows is the next
question, and it needs its own evidence.

## Not found

- The strength on the day of the 27th Brigade's battalions and of the Saxon battalions in
  Problus (the percentages above use about 900 and 925 a battalion).
- How long the fight inside Problus lasted: only that it began after the advance of 14:30 and
  was over before three.
- A second village with both sides' losses battalion by battalion. The Staff History's loss
  tables for Podol and Gitschin are not legible in the scan.
