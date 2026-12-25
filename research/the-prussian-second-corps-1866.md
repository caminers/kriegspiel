# The Prussian II Corps in front of Lipa and Langenhof

Written 25 December 2026. After `when-a-lone-battalion-goes-back-1866.md` the largest gap left in the
test battle was the Prussian II Corps: 543 men lost against 1,256 in the record, most of it in the 4th
Division (349 against 861). This note looks for the missing loss gun by gun and finds two faults, one in
a rule and one in the map.

Sources: Staff = the Prussian Staff's history in English (archive.org campaigningerma00abthgoog); ÖK =
*Österreichs Kämpfe im Jahre 1866*, vol. III (archive.org 10047692bsb); ČÚZK = the Czech survey's open data
(ZABAGED). My own readings are marked as such.

## What the record says

- **What the great gun line fired at.** Too far from the main Prussian artillery, it "found the true
  target for its use" in "the enemy infantry that had come so near": 136 guns by half past ten, 160 at
  eleven, the four 8-pounder batteries 7 to 10/XI of the army's reserve among them (ÖK p. 280).
- **Prussian guns did not draw that fire.** "All endeavours still failed to induce the enemy to turn his
  guns on the Prussian batteries" (Staff p. 201); they succeeded "only imperfectly" later (p. 237).
- **Where the corps stood.** The 2nd and Fusilier Battalions of the 49th were "in and behind the village"
  of Ober Dohalitz (Staff p. 241; ÖK p. 281), the 3rd Division "in and at Mokrowous and Dohalicka" (ÖK
  p. 281).
- **What it cost.** The 49th 332 men, ten companies of the 61st 380, the 71st (8th Division) 300 (Staff
  p. 242).

## What the game did

Every Austrian battery's target, every three minutes, in four battles:

1. **The reserve batteries faced the way they had driven.** The 3rd Battery Division (32 guns) comes to
   Langenhof from the east at 11:20 and halts facing due west. Beyond 1 km a battery fires at the enemy in
   front of it, so for three hours it fired at the II Corps' reserve artillery, 1,700 m off, and never at
   Ober Dohalitz and the wood of Sadowa, 1,400 m off and a little to its right.
2. **Ober Dohalitz and Dohalicka were not on the map.** Ober Dohalitz lies against the south edge of the
   wood, so the 49th counted as standing in the wood. Shell on a wood is shared by everybody in it, and
   the 8th Division's 8,000 men took most of what was fired at the 49th.

## Changed

- **Rule, for every army** (`_target_for` and `_face_enemy` in `scripts/combat.gd`): a battery that halts
  after a move turns to the nearest enemy it can fire at, whichever way it drove there. From then on it
  keeps its front as before. No number in it. That a battery unlimbers towards its target is my reading of
  the cases above; I found no text that says so in as many words, and it hardly needs one.
- **Map** (`data/koniggratz.json`): Ober Dohalitz at today's Horní Dohalice (ČÚZK's point for it) and
  Dohalicka at its church, the only church tower between Mokrowous and Dohalitz in ČÚZK's data (my reading;
  a battery drove up "beside the church of Dohalicka" in ÖK). Both have the standard village size. Their
  houses are scattered by the game, not read from the old survey as the other villages' are.

Seven new checks at the end of `tests/combat_checks.gd`. No gun was made stronger and no order changed.

## Result

32 battles, the same seeds, before and after.

| Men lost | Record | Before | After |
|---|---|---|---|
| Prussia | 9,172 | 8,571 | 8,777 |
| First Army | 5,260 | 4,310 | 4,445 |
| II Corps | 1,256 | 543 | **687** |
| of which 4th Division | 861 | 349 | **536** |
| of which 3rd Division | 393 | 172 | 151 |
| 5th Division | 250 | 241 | 285 |
| 6th Division | 282 | 332 | 421 |
| 7th Division | 2,120 | 2,191 | 2,058 |
| 8th Division | 751 | 745 | 718 |
| Second Army | 2,265 | 2,572 | 2,629 |
| Elbe Army | 1,647 | 1,690 | 1,702 |
| Austria | 42,812 | 40,369 | 40,226 |
| Saxony | 1,501 | 1,597 | 1,610 |
| Austro-Saxon losses for each Prussian | 4.8 | 5.0 | 4.8 |

Seed for seed, with twice the standard error: 4th Division +187 (36), II Corps +144 (38), 3rd Division -21
(7), 6th Division +89 (66), 8th Division -27 (15). The totals of the three armies moved within chance.
By regiment, four battles: the 49th 84 before and 261 after (record 332), the 61st 51 and 65 (record 380).

Full results: `tests/history/koniggratz_1866_second_corps.md`.

## Open

- **II Corps is still 45% short, and most of that is the 61st Regiment.** Its companies went out of the
  wood towards Lipa at one o'clock and were shot back "from all sides" (Staff p. 241). In the game that
  attempt costs almost nothing. A fold in the ground hides three of the four battalions from the guns at
  Lipa, and the fourth is hidden by standing corn and the guns' own smoke, a rule with its own evidence
  (`corn-and-smoke-1866.md`). Whether the corn was still standing there, by an Austrian camp of huts, I
  could not find. Nothing was changed for it.
- **The 3rd Division** loses 151 against 393. The reserve batteries that used to fire its way now fire at
  the 4th.
- **The 6th Division** is now half over its record (421 against 282).
- **Other villages are missing from the map**: Neu Prim, Rosnitz, Briza, Jehlitz, Stezirek and Sowetitz
  among them. Only the two that II Corps held were added here.
