# Standing corn and powder smoke: what the guns could not see, 1866

18 December 2026. Round 8 of the loop towards 15% of history. Chris chose on 17 December
(11:09 PM PT) to let corn and smoke hide infantry, after round 7 found the Second Army's
excess to be mostly gun fire (2,700 a battle against a record of 2,265 from all causes).
Mist and surprise stay out. No number was set against the battle.

Confidence: A = stated outright in the source. B = my reading of it.

## Sources

- Hoh.: Prince Kraft zu Hohenlohe-Ingelfingen, *Letters on Artillery*, by page. He commanded
  the Guard's reserve artillery at Königgrätz and writes of what he saw.
- PS: Prussian General Staff, *The Campaign of 1866 in Germany*, by page.
- Wagner, *The Campaign of Königgrätz* (1889), quoting Stoffel.

## What the record says

| # | Statement | Source | Conf. |
|---|---|---|---|
| 1 | Of the 128 guns between Chlum and Nedelist: "It was no doubt on account of the very high corn, and of the smoke produced by the rapid fire which it kept up on our batteries, that the Austrian artillery were not able to follow with the requisite attention the advance of our foremost lines of skirmishers. It was these lines which, suddenly and at almost point blank range, overwhelmed the enemy's guns with a rapid fire and captured 68 guns." | Hoh. 23-24 | A |
| 2 | The same moment again: "our skirmishers, advancing in very high corn, had approached to within 200 or 300 paces of the enemy's artillery, who could not see them on account of the thick smoke caused by his fire." An officer of the skirmishers fired trial shots at a white horse and took his elevation at 250 paces. | Hoh. 67 | A |
| 3 | Hohenlohe's own battery galloped 300 paces forward under the fire of more than 100 guns: "The enemy could not have been able to see, on account of the thick smoke produced by his fire, that we had passed under his shells, for he went on firing without changing his elevation." One man wounded. | Hoh. 65-66 | A |
| 4 | Trautenau, 27 June: "The undulating ground and the high-standing corn both sheltered and favoured the advance of the Prussian infantry, so that in spite of a very severe fire, especially from the enemy's artillery, the intervening space was crossed." | PS 107 | A |
| 5 | On the Main, July: two musketeer battalions went "against the enemy's artillery. The high corn enabled these troops to get near to the latter without much loss." | PS 459 | A |
| 6 | Königinhof, 29 June, "in fields covered with high corn": the Prussians, "like ours, were concealed in the corn". | Stoffel, in Wagner | A |
| 7 | Independent, unwatched firing "has no result except an impenetrable cloud of smoke"; a captain watches his shots from the windward flank. | Hoh. 350 | A |

Reading (B): the corn hid men in open order, who are low and scattered; the smoke was the
battery's own, and hung in front of it while it fired. Together they let skirmishers come to
200 or 300 paces unseen (1, 2). Smoke alone hid even a battery's move of 300 paces (3). Corn
alone sheltered an advance that was still under severe fire (4), so it is not made to hide
troops from guns with a clear view.

## What is built

One rule, for both sides, in `combat.gd` (`hidden_in_corn`, used where a unit picks its target):

- Where the scenario says the corn is standing (`standing_corn`, set for 3 July), guns that
  fired in the last three minutes do not see infantry in open order on open ground beyond 300
  paces (225 m, the outer figure in 2).
- Infantry that fired in the last three minutes is seen: its own smoke shows it.
- Columns and masses, cavalry and guns stand above the corn and are seen as before. Woods and
  villages are as before. Infantry is not blinded by this rule; brigades' own batteries fire
  with their brigade and are not either.
- A battery with nothing else to fire at falls silent for three minutes, its smoke clears, and
  it sees the skirmishers again.

Open order is the formation rating that already exists (the Prussian line of company columns
behind a skirmish line). Austrian division masses and Saxon battalion columns are not open
order, so the rule works for the Prussians in 1866; it will work for both sides where both
fight in open order.

Six checks in `tests/combat_checks.gd` ("Corn and smoke").

## Result, 32 battles

Seeds 1 to 32, against PR 44. Full tables in `tests/history/koniggratz_1866_corn_and_smoke.md`.

| | History | PR 44 | Now |
|---|---|---|---|
| Prussia | 9,172 | 12,457 | 11,514 |
| First Army | 5,260 | 5,510 | 5,073 |
| 7th Division | 2,120 | 2,213 | 2,213 |
| Second Army | 2,265 | 5,337 | 4,957 |
| Elbe Army | 1,647 | 1,610 | 1,484 |
| Austria | 42,812 | 48,142 | 49,831 |
| Austrian unwounded prisoners | 12,879 | 11,276 | 12,408 |
| Austrian guns lost | 187 | 177 | 177 |
| Saxony | 1,501 | 1,941 | 1,967 |
| Austro-Saxon losses per Prussian loss | 4.8 | 4.0 | 4.6 |
| Prussian guns lost | 0 | 3 | 23 |

- Prussian losses by fire fall from 8,674 to 7,719. Prussia is 26% over (was 36%).
- The ratio is back within 15% (4.6 against 4.8).
- Austria rises by 1,700 and is 16% over, just outside. The Prussian infantry that is not shot
  on the way arrives stronger.
- Within 15%: the ratio, the First Army, the 7th Division, the Elbe Army, Austrian prisoners
  and guns. Outside: Prussia 26% over (the Second Army 2.2 times its record), Austria 16% over,
  Saxony 31% over.

## Seen, not changed

- **Prussian guns lost: 23 a battle against none in the record.** The Austrian batteries now
  fire at the Prussian batteries they can see, and the game takes a gun off for every ten
  hits. The record's figure is guns taken; Hohenlohe says both artilleries "shot badly" (pp. 75-78) and his
  batteries in that duel were not wrecked. Gun against gun looks too deadly now that it
  happens. Not touched here.
- The Second Army still loses 4,957. Brigade batteries (850 a battle in round 7) are outside
  the rule, as are rifles.

## Not found

- How far off skirmishers in corn were seen by guns with a clear view.
- How long a battery's smoke took to clear. The game's three-minute pulse is used.
