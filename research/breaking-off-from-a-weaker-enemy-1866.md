# Breaking off from a weaker enemy

Written 25 December 2026. In two test battles of 32 a Saxon brigade of 4,700 men could not get away
from one Prussian battalion, and surrendered (`the-storm-of-problus-1866.md`, Open). This note asks why.
Two rules are changed, for every army.

Sources: Staff = the Prussian Staff's history in English (archive.org campaigningerma00abthgoog);
Saxon = the Saxon General Staff's account (archive.org derantheildeskn01genegoog). My own readings are
marked as such.

## What the record says

- **The case itself.** After its attack on the pheasantry the Leib Brigade was threatened in flank by a
  Prussian battalion coming out of the wood. "The 13th Battalion faced towards the wood, and the others
  retreated" (Staff p. 247; the same in Saxon pp. 207-208). One battalion of five was its rearguard.
  Between one and half past the brigade stood behind the pheasantry, at Ober Prim and in the cherry
  plantation east of Nieder Prim, in order.
- **An hour later the 2nd Brigade did the same.** The 2nd Rifles "came forward from the second line and
  covered the menaced flank"; with the 5th Battalion they let the brigade "make good its retreat"
  (Staff p. 248; Saxon p. 214).
- **Wiesenthal, 4 July.** One battalion, a battery and a squadron were sent back to a position "under
  cover of which the troops which had been engaged were successively withdrawn" (Staff p. 400).
- **Schweinschädel, 29 June.** The musketeers went under cover of their own fusiliers (Staff p. 161).
- **The case that looks against it is not.** Fleischhacker's brigade was charged in flank and thrown
  back (Staff pp. 227-228), but by Alvensleben's whole brigade, not by a weaker enemy.
- **How the Saxon brigades stood.** In two lines: the Leib Brigade attacked with the 15th Battalion,
  the 13th in support, and "as second line the 14th and 16th" (Saxon p. 203); the 2nd Brigade with
  three battalions in front and two behind (Saxon p. 212).

## What the game did

**1. The whole Saxon infantry fought as if it were marching on a road.** The rules took any infantry
narrower than it is deep for a march column. A Saxon brigade in two lines stands about 420 m wide and
429 m deep, so for those few metres all four counted as march columns all day: 5% of the men fired
instead of 25%, and they were hit as a denser target. No other brigade in the battle was caught by it. In
one battle a Prussian battalion hit 480 men of the Leib Brigade between one and two o'clock and lost 15.

**2. A force could not be its own rearguard.** The rule asked only what other troops, guns or ground
covered the move. With none, or with the enemy on its flank, the brigade had to pass a hard test every
three minutes, however weak that enemy was.

**3. When it did get away it went the wrong way.** It stepped straight back from the enemy, 500 m north
into the next Prussians, instead of along its road.

## Changed

In `scripts/combat.gd`:

1. **March column.** Infantry counts as a march column only when it is less than half as wide as it is
   deep. The game draws a march column at 0.35 and no brigade formed to fight is below 0.98; a half is
   chosen to lie between the two.
2. **A rearguard of its own.** Infantry ordered back that has at least twice the men of all the formed
   enemy infantry and cavalry within 400 m goes without a test, wherever they stand. *Twice* is my
   reading: the part that stays is then no weaker than the enemy, and no larger than the part that goes.
   The cases show the act, not the figure; the Leib Brigade had about four times the enemy near it.
3. **It keeps to its road.** Behind such a rearguard it marches on, and where the road runs past the
   enemy it bears off just enough to open the distance.

A force without that strength still tests as before. Eight new checks are at the end of
`tests/combat_checks.gd`.

## Result

32 battles, the same seeds.

| | Record | Before | March column only | Both |
|---|---|---|---|---|
| Saxony, all losses | 1,501 | 2,030 | 2,070 | **1,578** |
| Saxony, median | | 1,856 | 1,679 | 1,606 |
| Saxony, worst battle | | 5,657 | 6,246 | **2,096** |
| Prussia, all losses | 9,172 | 8,703 | 8,986 | 8,949 |
| Austria, all losses | 42,812 | 42,023 | 42,243 | 42,220 |
| Elbe Army | 1,647 | 1,563 | 1,738 | 1,813 |
| of which 14th Division | 740 | 394 | 367 | 387 |
| of which 15th Division | 655 | 678 | 773 | 768 |
| of which 16th Division | 149 | 490 | 598 | **658** |
| First Army | 5,260 | 4,325 | 4,336 | 4,329 |
| Second Army | 2,265 | 2,816 | 2,912 | 2,807 |
| Austro-Saxon losses for each Prussian | 4.8 | 5.2 | 5.1 | 5.1 |

- All three armies are within 5% of the record.
- Both changes are needed. The first lowers the ordinary battle but leaves five battles above 3,000; the
  second removes those.
- By brigade, in four battles: the Leib Brigade loses 458 (594 before, 296 in the record), the 2nd 443
  (558; 387 in the record).
- In the two bad battles the Leib Brigade now breaks off at 13:03 and stands east of Nieder Prim by
  13:40, where the record has it.
- Austria hardly moves. The rearguard rule is used there late in the day, by brigades going back from
  single Prussian battalions.
- Hours of the villages are unchanged (Problus 14:59, Chlum 14:47).

Full results: `tests/history/koniggratz_1866_breaking_off_rearguard.md`.

## Open

- **The 16th Division is further from its record: 658 against 149.** One of its battalions, I./IR 29, goes
  forward alone on its own initiative, keeps after the Leib Brigade and stands for an hour within range of
  two Saxon brigades, which now shoot back. In the three battles traced for this (seeds 6, 10 and 20) it
  loses 445 men, against 109 before; in four ordinary ones 114 against 93. The next question is when a single battalion should stop following.
- I found no case of a much stronger force that tried to break off and could not. If one turns up the
  rule should go back to a test.
- The 14th Division still loses about half its record.
