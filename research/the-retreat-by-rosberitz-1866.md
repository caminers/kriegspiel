# What the Austrian retreat cost, and what it cost in

Written 19 December 2026, on Chris's ask to work on the retreat after 16:30 "costing almost
nothing". Sources: the Prussian staff history (Staff), *Österreichs Kämpfe im Jahre 1866* III
(ÖK), A. L. Wagner, *The Campaign of Königgrätz* (Project Gutenberg 50554).

## The finding: the shortfall is not men shot

> **Corrected the same day.** The Austrian staff counts its missing with the dead, and they are
> a steady third of the killed and wounded in every defeat of the campaign
> (`the-austrian-missing-1866.md`). Counted so, Austria is about 5,000 short in men hit as well
> as 4,200 short in unwounded prisoners. The table and the two paragraphs below are left as
> first written; their conclusion that the killed and wounded are already right is wrong.

Austria's loss by kind, the record (ÖK III pp. 383-384, as the history test holds it) against
32 battles on main d4b4f03:

| | Record | Game | |
|---|---|---|---|
| Killed and wounded (wounded prisoners included) | 22,523 | 24,070 | 7% over |
| Unwounded prisoners | 12,879 | 8,658 | 4,200 short |
| Missing | 7,410 | 1,067 | 6,300 short |
| All | 42,812 | 33,795 | 9,000 short |

So the game already shoots and bayonets as many Austrians as were hit. What it does not do is
take or lose 10,500 unwounded men from the ranks. Fire on the retreat is not the lead; making
it deadlier would put the killed and wounded further over.

The same shape shows in every fight of the campaign that Wagner gives figures for: of the
Austrian loss, prisoners were about 2,500 of 7,510 at Nachod, 2,500 of nearly 6,000 at Skalitz
and 4,000 of about 7,000 at Gitschin; for Königgrätz he reckons 19,800 prisoners in 44,200.
A third to a half of a beaten Austrian force's loss in 1866 was men taken, not men hit. In the
game it is a quarter.

## Where the game's retreat differs from the record (8 battles followed)

- By half hours after 15:30 the Austrian army loses 4,200, 5,000, 1,900, 3,800, 2,900 and
  1,200. At 17:00 its infantry is on the march a mean 1.9 km from the nearest formed Prussian.
- Austrian I Corps: the record has the columns stopped on the slope, "a standing fire in which
  they suffered severely", then "so shaken ... that they gave up their position and retreated
  into the village" of Rosberitz, where "at first the enemy held his ground with great
  obstinacy", the Prussians "entered the village on all sides, whereupon the greater part of its
  defenders laid down their arms. About 3,000 prisoners" (Staff pp. 265, 285). A column that came
  out of the east end of Rosberitz for the high road lost 700 prisoners to flank fire from
  Wsestar and a bayonet charge (p. 286). ÖK has the corps lose 10,000 of 20,000 "in the fight
  ... and on the retreat by Rosberitz and Wsestar" (III p. 361).
- In the game the three brigades reached the hill between 16:06 and 16:24 and at 16:30 were
  ordered straight back on Königgrätz, past Rosberitz, breaking off "under cover of the ground".

## Built

- **Script.** I Corps' three brigades attack 15 minutes earlier (the Prussian account tells
  the fights of this part of the day up to a quarter past four, Staff p. 269, and has Rosberitz
  retaken during the cavalry fight that followed); at 16:06 they go back into
  Rosberitz and hold it until the army's order to retreat at 16:45; the rest of the corps goes
  at 16:30 as before. No clock time is given for any of this in either account; the hours are
  my reading and are marked so in the script.
- **Rule.** A body with a second formed enemy across its way back is not covered: breaking off
  is a morale test for it, as for a body taken in flank (`combat.gd`, `_break_off`). Before, a
  wood, a village or a fold behind it let it go without a test even when the enemy stood there.
  Evidence: Rosberitz, Wsestar, and Rosnitz, where 13 officers and 600 to 700 men "cut off" were
  taken (Staff pp. 285-290). One new check.

## Result, 32 battles

| | Record | main d4b4f03 | Now |
|---|---|---|---|
| Austria, all losses | 42,812 | 33,795 | 34,080 |
| Austria, unwounded prisoners | 12,879 | 8,658 | 8,974 |
| Austria, missing (stragglers) | 7,410 | 1,067 | 1,093 |
| Austrian I Corps | 10,000 | 5,929 | 6,662 |
| Austrian VI Corps | | 4,200 | 3,510 |
| Prussia, all losses | 9,172 | 11,154 | 11,437 |
| Second Army | 2,265 | 3,866 | 4,116 |
| Losses per Prussian loss | 4.8 | 3.3 | 3.3 |

I Corps moves a tenth of the way to its record and the army hardly at all: what the Prussians
now take at Rosberitz they no longer take from VI Corps beside it. The Prussian rise of 280 is
the longer fight round Rosberitz. All ten check scripts pass.

## What is left, and what I would look at next

1. **The missing, 7,410.** The game loses stragglers only from routed bodies: 0.2% a pulse, a
   tenth of the body at most, and half come back when it rallies. An army beaten and retreating
   through the evening lost six times that. What the 7,410 were (dead not found, men drowned at
   the Elbe, men who left the ranks, prisoners not counted) has to be found before a rule can be
   written: ÖK III and the Austrian loss lists.
2. **Prisoners, 3,900 short.** Staff p. 291 gives the 11th Division "nearly 5,000 prisoners and
   52 guns" in two hours from troops whose way back it crossed; p. 284 has the retreating masses
   in "a most alarming" disorder, cavalry riding over the infantry. In the game a formed
   brigade marching away is never taken, however it is crowded and crossed.
3. Whether a column in the game can be stopped by other columns in its way. As far as I can
   see units pass through each other, so the retreat is never jammed as it was. Not yet checked.

Full tables: `tests/history/koniggratz_1866_retreat_by_rosberitz.md`.
