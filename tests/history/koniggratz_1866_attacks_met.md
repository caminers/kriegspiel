# Königgrätz with the rules for meeting an attack

Same 32 seeds as `koniggratz_1866_later_attacks.md`. Three changes, all from
`research/how-the-attacks-on-chlum-were-met-1866.md`. No number was set against the battle.

1. **The fire that meets an attack goes by what the defenders can see.** Open-order infantry
   fires its rapid fire on an attack it sees coming from any side; before, only on one coming
   within 60 degrees of where the counter faced.
2. **Infantry on the march halts to receive an attack** it sees coming, and fires as troops
   standing do. Both sides. Troops ordered away keep going.
3. **The script.**
   - The 1st Guard Division no longer goes to Rosberitz whole: one brigade goes, the other holds
     the brow at Chlum with the division's guns (Staff pp. 259-260).
   - Prussian I Corps' advanced guard (the 1st Brigade stands in for it) goes straight on to the
     brow south of Chlum at 15:00 with its batteries, instead of halting north of the village
     (Staff pp. 264-265).
   - The 11th Division's right brigade goes to the height by Rosberitz (Staff p. 268;
     Österreichs Kämpfe III p. 360).
   - Austrian I Corps forms up to its right at 15:30 while VI Corps attacks, and attacks at 16:00
     (Österreichs Kämpfe III p. 359). Where it formed and both hours are guesses, marked so.

## Checks

`tests/combat_checks.gd`, four new: open-order infantry fires on an attack at its flank;
close-order infantry taken in flank fires no volley; infantry on the march halts and fires;
troops ordered away do not halt. All four check scripts report no failures; smoke and the staged
fights ran clean.

## Results

| | History | Before (later attacks) | Now |
|---|---|---|---|
| Prussia, all losses | 9,172 | 16,397 | 15,396 |
| of which prisoners | 278 missing | 1,358 | 1,130 |
| Second Army | 2,265 | 8,985 | 7,891 |
| Guard Corps | 1st Guard Division 1,060 | 3,804 | 2,894 |
| VI Corps | | 5,092 | 4,927 |
| Prussian I Corps | | 90 | 70 |
| First Army | 5,260 | 4,721 | 4,818 |
| Elbe Army | 1,647 | 2,691 | 2,687 |
| Austria, all losses | 42,812 | 48,421 | 48,731 |
| of which unwounded prisoners | 12,879 | 11,077 | 11,158 |
| Austrian guns lost | 187 | 214 | 202 |
| Austrian I Corps | about 10,000 | 1,511 | 1,905 |
| Austrian VI Corps | | 1,678 | 1,384 |
| Austrian X Corps | | 3,325 | 1,656 |
| Saxony, all losses | 1,501 | 7,925 | 7,932 |
| Austro-Saxon losses per Prussian loss | 4.8 | 3.5 | 3.7 |

| Place | History | Before, median | Now, median | 5% to 95% | Retaken for a time |
|---|---|---|---|---|---|
| Chlum | 14:45 | 15:10 | 15:17 | 15:05 to 15:59 | 0% (was 9%) |
| Nedelist | 14:30 | 14:46 | 14:46 | 14:43 to 15:10 | 25% |
| Problus | 15:00 | 15:20 | 15:24 | 15:14 to 15:42 | 0% |
| Lipa | 16:00 | 15:53 | 15:53 | 15:47 to 16:05 | 0% |
| Rosberitz | 16:30 | 17:09 | 17:08 | 16:57 to 17:27 | 3% |

With the two rules alone and the script as it was (a run made on the way, same seeds): Prussia
16,148, Austria 52,493, Guard Corps 3,840, Austrian I Corps 1,579. The rules bite across the
whole field (Austrian II and IV Corps lost 2,000 and 1,200 more), not specially at Chlum.

## What it shows

- The Guard's losses fall by a quarter and Chlum is no longer taken late in any battle: the
  latest is 15:59 where it was 16:49. It is never retaken, where the Austrian history has a
  regiment in the upper village for a time.
- **The reserve's attacks still cost little**: Austrian I Corps 1,900 against some 10,000, VI
  Corps 1,400. Three things in the logged battle (seed 3), none touched:
  - Prussian I Corps is not there. Sent straight on at 15:00 from between Wrchownitz and
    Benatek, its leading brigade reaches the brow a little before 17:00, at about 2.8 km an
    hour across country. The record has its advanced guard in line there before Austrian I
    Corps attacked, so by about 16:00. Either the advanced guard was well ahead of the corps at
    15:00, which the record does not say, or the game's troops cross country too slowly.
  - The Guard brigade in front is spent. It halts, fires and then gives way before contact
    (15:54 before Waldstätten, 16:24 before Ringelsheim): its test to stand is at 6 or 7 on two
    dice, for exhaustion, disorder and losses.
  - The reserve gets away free. Its brigades reach the height about 16:20, are ordered back at
    16:30 and "break off under cover". The record's 10,000 fell in the attack and "on the
    retreat by Rosberitz and Wsestar".

## Open

- How fast formed troops crossed country, and where I Corps' advanced guard was at 15:00.
- What troops lost when they went back under fire and pursuit.
- Whether tired, disordered troops in a position gave way before an attack reached them.
- Prussian losses in the Second Army (3.5 times the record) and the Saxons' (five times).
