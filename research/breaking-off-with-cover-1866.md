# Breaking off with something to cover the move, 1866

18 December 2026. Round 6 of the loop Chris asked for (keep researching, building and testing
until the totals are within about 15% of history). After PR 42 Austria loses 52,799 against
42,812 in the record and the Second Army 5,636 against 2,265. No number was set against the
battle.

Confidence: A = stated outright in the source. B = my reading of it. Game figures are measured,
from 8 logged battles (seeds 1 to 8) on PR 42 unless marked.

## Sources

- PS: Prussian General Staff, *The Campaign of 1866 in Germany*, by page.
- The table of ten cases in `research/works-fatigue-breaking-off-1866.md`, section 3.

## What the game did

Killed and wounded among Austrian infantry, per battle, by what the brigade was doing in the
three minutes in which it was hit:

| State | Killed and wounded |
|---|---|
| Steady and halted | 9,810 |
| Steady, attacking or moving | 6,958 |
| **Ordered back, but held in contact** | **6,680** |
| Ordered back and moving | 1,979 |
| Retreating (morale) | 2,568 |
| Routed and moving | 4,152 |

- The third row is about 100 brigade-pulses a battle, five hours of brigades standing in a fire
  fight they had been ordered out of. Prohaska's brigade 1,889, Fleischhacker's 890,
  Württemberg's 845, Brandenstein's 618, Poeckh's 435.
- "Cannot break off" was said 131 times in the 8 battles. In 112 of them the brigade had
  something to cover it (a formed line, guns, cavalry or the ground); in only 19 had it nothing.
  "Breaks off" was said 187 times, 25 of them with nothing to cover it.
- The rule (PR 18) was a morale test: two harder with no cover, one easier for each kind of
  cover, one harder taken in flank or rear. Its dice values were marked as first guesses when it
  was built: "their dice values are not in any source I have read".

## What the record says

The earlier table has ten cases. In six something covered the move and every one got away:
Klein-Ginolitz (PS 136-137), Abele's brigade at Gitschin (137), Austrian II Corps on 3 July
(216-217, 220), the Saxon corps from Problus (252, 255, 265), the Saxon battalions from
Nechanitz (185), Knebel's brigade at Burkersdorf (104). Two had nothing to cover them and were
caught: the Guard in Rosberitz (261-263) and Fleischhacker's brigade, charged in flank (227-228).
In two the order did not arrive (138, 234).

Two more, found for this note:

| # | Statement | Source | Conf. |
|---|---|---|---|
| 1 | Wiesenthal, 4 July: on Goeben's order to break off, "one battalion, a battery, and a squadron were first sent to a reserve position eastward of Wiesenthal under cover of which the troops which had been engaged were successively withdrawn and the dead and wounded removed from the field". | PS 400 | A |
| 2 | Schweinschädel, 29 June: Wittich ordered the 47th "to break off this engagement, and to follow straight to Miskoles"; the batteries "followed the musketeer battalions of the 52nd Regiment under cover of the Fusiliers". Only some volunteers stayed and went on firing. | PS 161 | A |

So eight covered withdrawals, eight got away (A for each case, B for the count as a rule). I
found no case in the staff history of a body ordered back, with a formed line, guns or cavalry
behind it and the enemy in its front only, that could not come away. The failures are the
uncovered, the outflanked, and those the order did not reach.

The staff history still calls the act "critical" (PS 136-137), and the game keeps what made it
so: the fire taken on the way back, the pursuit, and the test for those with nothing behind them.

## What is changed

One rule, for both sides, in `combat.gd` `_break_off`:

- A formation ordered away that has something to cover the move, with the enemy in its front
  only, breaks off without a test.
- With nothing to cover it, it tests as before (two harder). Taken in flank or rear it tests as
  before whatever covers it (cover one easier each, flank or rear one harder).

Nothing else is touched: what counts as cover, the fire it takes going back, the disorder of an
uncovered withdrawal.

Checks in `tests/combat_checks.gd`: covered with the enemy in front it got away 200 times in
200; with nothing behind it 51 in 200; with the same cover but taken in flank 83 in 200.

## Result, 32 battles

Seeds 1 to 32, against PR 42. Full tables in `tests/history/koniggratz_1866_break_off.md`.

| | History | PR 42 | Now |
|---|---|---|---|
| Prussia | 9,172 | 13,145 | 12,677 |
| First Army | 5,260 | 5,751 | 5,602 |
| 7th Division | 2,120 | 2,301 | 2,240 |
| Second Army | 2,265 | 5,636 | 5,318 |
| Elbe Army | 1,647 | 1,757 | 1,758 |
| Austria | 42,812 | 52,799 | 47,763 |
| Austrian unwounded prisoners | 12,879 | 13,654 | 11,050 |
| Austrian guns lost | 187 | 183 | 175 |
| Saxony | 1,501 | 2,832 | 2,807 |
| Austro-Saxon losses per Prussian loss | 4.8 | 4.3 | 4.0 |

- Austria is back within 15% (12% over). II Corps falls from 13,150 to 9,214 and III Corps from
  11,144 to 9,857; IV Corps does not move (12,136).
- "Cannot break off" in the 8 logged battles fell from 131 to 49.
- Prussia falls less than Austria, so the ratio slips from 4.3 to 4.0, just outside 15%.
- Within 15% now: Austria's total, prisoners and guns, the First Army, the 7th Division, the
  Elbe Army. Outside: Prussia 38% over (the Second Army 2.3 times its record), Saxony 87% over,
  the ratio 17% under.

## Seen, not changed

- IV Corps loses 12,000 and is not helped by this rule. Where it loses them is not measured
  yet.
- The Second Army's excess is spread over the Guard (2,476) and VI Corps (2,451).
- Brigade counters still fight whole where the record has advanced guards of a few companies.

## Not found

- Any count of how often an ordered withdrawal failed. The rule rests on eight named cases.
- A covered withdrawal that failed with the enemy in front only. If one turns up the rule
  should go back to a test.
