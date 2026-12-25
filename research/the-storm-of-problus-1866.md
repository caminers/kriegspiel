# The storm of Problus

Written 24 December 2026. `the-saxon-brigades-1866.md` found that taking Problus cost the Prussians
388 men in 1866 and about 35 in the game. This note asks why. Orders only are changed, no rule.

Sources: Saxon = the Saxon General Staff's account (archive.org derantheildeskn01genegoog); Staff =
the Prussian Staff's history in English (archive.org campaigningerma00abthgoog).

## What the record says

- **The 14th Division was formed behind the Lubno hill by half past one** (Staff p. 251; one o'clock in
  Saxon p. 228), and stood ready in and by the Popowitz wood by half past two (Staff p. 251).
- **Schwarzkoppen's 27th Brigade attacked at half past two**, over 1,600 paces of open ground, under
  shell from the Saxon guns and then the fire of the garrison (Saxon p. 229; Staff p. 252). Its
  leading battalion lay down behind a bank 400 paces out until the others came up. They broke in
  between the 3rd Rifles and the 10th Battalion about three (Saxon p. 231).
- **The garrison left only after that**, by order, and gathered 600 paces behind the village
  (Saxon p. 231).
- **Cost.** The brigade's four battalions lost 21 officers and 367 men, the garrison just over 200
  (Saxon p. 232).
- **Nieder Prim had been given up first**, after half past two, when Hiller's brigade threatened its
  west side; its garrison had gathered on the hill by a quarter to three (Saxon pp. 223-224).
- **The 2nd Brigade led the right column of the retreat** from about a quarter to three (Saxon
  pp. 240-241).

## What the game did

The storm never took place. The 14th Division was ordered forward at 13:00 from beyond the Bistritz,
five kilometres back, so it was fifty minutes late at every point after that. When the garrison
marched out on its order at 15:00, the 27th Brigade was still 900 m away. It then walked into an empty
village.

## Changed

In `tests/history/koniggratz_1866.json`:

1. The 14th Division sets out at 12:10, which brings it behind the Lubno hill at 13:30.
2. Its two brigades attack at 14:30, the record's hour (14:35 before).
3. The garrison of Nieder Prim leaves at 14:38 for the hill of Problus (14:50, and into the village,
   before). The minute is my reading of "after half past two" and "a quarter to three".
4. The 2nd Brigade marches off at 14:45 (15:00 before).

The order to the garrison of Problus stays at 15:00. With the attack on time it now comes just after
the break-in, as it did in the record.

## Result

32 battles, the same seeds.

| | Record | Before | After |
|---|---|---|---|
| Problus taken (median) | 15:00 | 15:07 | **14:59** |
| 27th Brigade, whole day (four battles) | 388 at Problus | 35 | 210 |
| Garrison of Problus (four battles) | just over 200 | 22 | 135 |
| Prussia, all losses | 9,172 | 8,680 | 8,703 |
| Elbe Army | 1,647 | 1,535 | 1,563 |
| of which 14th Division | 740 | 170 | **394** |
| of which 15th Division | 655 | 742 | 678 |
| of which 16th Division | 149 | 624 | 490 |
| First Army | 5,260 | 4,348 | 4,325 |
| Second Army | 2,265 | 2,797 | 2,816 |
| Austria, all losses | 42,812 | 40,916 | 42,023 |
| Saxony, all losses | 1,501 | 2,115 | 2,030 |
| Austro-Saxon losses for each Prussian | 4.8 | 5.1 | 5.2 |

The rise of the 14th Division (224, give or take 60) and the fall of the 16th (133, give or take 79)
are more than chance. The changes in the armies' totals are not.

Full results: `tests/history/koniggratz_1866_storm_of_problus.md`.

## Open

- **A brigade can be held fast by one battalion.** In two of the 32 battles the Leib Brigade, 4,700
  men, cannot break off from a single Prussian battalion after its noon attack. It stands there until
  Hiller's brigade arrives, and surrenders. Those two battles cost Saxony 4,523 and 5,657; the other 30
  average 1,826. In the record the brigade drew back in order at one o'clock.
- The storm still costs under half its record, about 155 of the 210. In the game the brigade closes at once, without the
  halt under fire 400 paces out.
- The 16th Division, whose battalions form the advance guard, still loses three times its record.
