# Where the Saxon brigades stood on 3 July 1866

18 December 2026. Round 7 of the loop Chris asked for (keep researching, building and testing
until the totals are within about 15% of history). After PR 43 Saxony loses 2,807 against 1,501
in the record. No rule is changed here and no number was set against the battle.

Confidence: A = stated outright in the source. B = my reading of it. Game figures are measured,
from 8 logged battles (seeds 1 to 8) on PR 43 unless marked.

## Sources

- PS: Prussian General Staff, *The Campaign of 1866 in Germany*, by page.

## What the game did

- Fire on the Saxons was 1,750 a battle, of it 1,520 from rifles inside 250 m, and 1,135 of that
  between 14:00 and 15:00.
- The 1st Brigade took 1,025 of it. It started at (14.4, 6.5), south of Nieder Prim and in front
  of the whole corps, and the 15th Division's attack at 14:15 went over it: fired on by the
  27th, 29th and 30th Brigades, broken at 14:21 in the battle looked at.
- The game's starting places were a pattern laid round the corps (two divisions side by side),
  not taken from the record.

## What the record says

| # | Statement | Source | Conf. |
|---|---|---|---|
| 1 | Before the Elbe Army had defiled through Nechanitz (11:00) the Saxon corps "had already taken up its position on the heights of Problus". | PS 244 | A |
| 2 | The 2nd Division "was stationed in a sheltered position, with its right wing behind Problus, the Leib Brigade on the right, the 1st Brigade on the left wing". | PS 244 | A |
| 3 | The 1st Division's position "extended from Stresetitz to Nieder-Prim". The 2nd Brigade had withdrawn from Lubno, Popowitz and Tresowitz "to a reserve position between Problus and Stresetitz on the right wing of the 2nd Division". | PS 244 | A |
| 4 | The 3rd Brigade had the 3rd Rifles and the 9th and 10th Battalions in Problus, the 11th and 12th in Nieder-Prim, with the 4th Rifle Battalion. | PS 244 | A |
| 5 | For the first counter-attack "the Leib Brigade was ordered up from Problus". | PS 246 | A |
| 6 | At a quarter to one the 2nd Brigade was ordered up; at half past one it "arrived on the left wing of the Leib Brigade, on the meadows southward of Nieder-Prim". | PS 247 | A |
| 7 | When Ober-Prim was lost "the 1st Brigade, the last one which stood as reserve behind the latter village [Nieder-Prim], was sent to occupy the abattis along the south skirts of the wood between Problus and Charbusitz". | PS 250 | A |
| 8 | The battalions of the 3rd Brigade in Nieder-Prim "disputed the ground step by step, but were forced back on Problus"; 170 Austrians and Saxons were taken there. | PS 251 | A |

So the 1st Brigade was never in front. It stood behind the villages all day and was the last
reserve (2, 7). The troops in front were the 3rd Brigade's five battalions in the two villages (4).

## What is changed

Scenario (`tools/make_scenario.py` PLACED, `data/koniggratz.json` regenerated), game map km:

| Brigade | Was | Now | From |
|---|---|---|---|
| 3rd | (14.6, 8.4) | (14.4, 7.45), between Problus and Nieder Prim | 4 |
| 2nd | (14.6, 7.4) | (15.3, 8.5), between Problus and Stresetitz | 3 |
| Leib | (14.2, 7.5) | (15.1, 7.9), behind Problus | 2, 5 |
| 1st | (14.4, 6.5) | (15.1, 7.25), behind Nieder Prim | 2, 7 |

The record gives the places by village; the spots behind the villages are read off the game map
(B). The places are those of 11:00 and are used from the start at 08:00; the 2nd Brigade's
morning out at Lubno and Popowitz is left out.

Script (`tests/history/koniggratz_1866.json`): one event added, the 2nd Brigade's march at 12:45
to the meadows south of Nieder Prim (6). Its attack at 13:45 and the rest are as before.

Check (`tests/orders_play.gd`): "single units being shaken no longer come to the player one by
one" counted any message with "is shaken", and so counted a commander's own report ("1 of my
brigades is shaken") when the dice gave him a shaken brigade. It now leaves reports out. The
rule it guards is unchanged.

## Result, 32 battles

Seeds 1 to 32, against PR 43. Full tables in `tests/history/koniggratz_1866_saxon_positions.md`.

| | History | PR 43 | Now |
|---|---|---|---|
| Prussia | 9,172 | 12,677 | 12,457 |
| First Army | 5,260 | 5,602 | 5,510 |
| 7th Division | 2,120 | 2,240 | 2,213 |
| Second Army | 2,265 | 5,318 | 5,337 |
| Elbe Army | 1,647 | 1,758 | 1,610 |
| Austria | 42,812 | 47,763 | 48,142 |
| Austrian unwounded prisoners | 12,879 | 11,050 | 11,276 |
| Austrian guns lost | 187 | 175 | 177 |
| Saxony | 1,501 | 2,807 | 1,941 |
| Austro-Saxon losses per Prussian loss | 4.8 | 4.0 | 4.0 |

- Saxony falls from 87% over to 29% over (fire 1,169, hand to hand 346, prisoners 373).
- Within 15%: Austria's total, prisoners and guns, the First Army, the 7th Division, the Elbe
  Army. Outside: Prussia 36% over, all of it the Second Army (2.4 times its record); Saxony 29%
  over; the ratio 16% under.

## Tried in this round and dropped

Three rules were built on the Second Army's losses and taken out again.

- **Guns finding the range.** Hohenlohe is clear that it took time and that before 1868 a
  moving target at an unknown range "could not be hit" (*Letters on Artillery*, pp. 174,
  310-312). Built with batteries an hour in position knowing their ground; 8 battles showed no
  movement in the totals, and the size of the effect would have been my guess. Dropped.
- **Breech-loaders firing lying down.** Stoffel on Königinhof, quoted by Wagner: the Austrians
  "were compelled to stand up and show themselves when they loaded". Built at 35% of the hits
  (Rohne's figure for prone against standing targets, in Balck, *Tactics* I). It brought
  Prussia to 11,441 over 8 battles, but the game's fire fight at 200 m is already about 7 to 1
  in the needle gun's favour and the same passage gives "five or six Austrian bodies for every
  dead Prussian". The advantage is already in the ratings; this would count it twice. Dropped.
- **Answering rifle fire from beyond effective range.** The Second Army takes about 850 a
  battle from Austrian rifles at 250 to 300 m, where the needle gun (250 m) does not fire.
  Letting halted infantry answer at long-range effect did not lower Prussian losses and put
  Austria up by 2,800 over 8 battles. Dropped.

## Seen, not changed

Where the Second Army's 5,300 come from, per battle (8 battles on PR 43): guns 2,700 (inside
400 m 630, 400 to 1,000 m 1,100, beyond 980), rifles 1,600 (850 of it at 250 to 300 m),
hand to hand 550, fire taken closing 350. It is spread over many small fights; no one pair of
brigades costs more than 230. Hohenlohe's account of why the gun line between Chlum and Nedelist
did so little to the Guard is the speed of the advance and "the very high corn, and the smoke"
(*Letters on Artillery*, pp. 23-24). The second is of a kind with the mist and surprise that
Chris has ruled out, so it is not proposed.

## Not found

- Saxon losses by brigade.
- The Saxon corps' places between 08:00 and 11:00, beyond the 2nd Brigade's outposts.
