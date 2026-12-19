# Where beaten troops go, and how a wood is lost: the Saxon wing at Königgrätz

Written 19 December 2026. Sources: the Prussian staff history (*The Campaign of 1866 in
Germany*, cited as Staff with its page) and the Saxon General Staff's own account (*Der Antheil
des Königlich Sächsischen Armeecorps am Feldzuge 1866*, cited as Saxon with its page; the
German is Fraktur read by machine, so I give the sense and not the letter).

## The question

On the real ground the game costs the Saxon corps about 3,900 men a battle; it lost 1,501. Eight
battles followed unit by unit (main at dbbedbf) put the surplus in three places.

| Where | Game, a battle | Record |
|---|---|---|
| 1st Brigade in the wood east of Problus, 15:30 to 16:00 | 974 of its 1,144 for the day | "about 150 men, 54 of them of the 1st Rifles" (Saxon p. 237) |
| Problus garrison (two of its three battalions), mostly after it has left the village | 734 and 565 | just over 200 for the three battalions (Saxon pp. 229-232) |
| Leib Brigade | 833, of which 607 before 13:00 | the 2nd Infantry Division (Leib and 1st Brigades) lost 19 officers and 463 men all day |

## What the record says happened in the wood

1. The 1st Brigade held the west front of the abatis with the 3rd Battalion on the right and the
   4th on the left in first line, part of the 1st Battalion feeding the skirmish line, the 2nd in
   reserve inside the wood, and the 1st Rifles at the corner towards Bor. The south edge was held
   by Austrians of VIII Corps (IV./Reischach, the 24th Rifles). (Saxon pp. 235-236.)
2. Hiller's 28th Brigade, having reached the crest while the first fight for Problus was still
   going on, attacked the west edge with three battalions in front and one on the flank. "The
   abattis was carried at the first onset, and the enemy, who retreated but very slowly, forced
   back into the interior of the wood." (Staff p. 270.) The Saxons say the attackers were over the
   abatis "almost at the same time" as they were into Problus, "3 o'clock" (Saxon p. 235).
3. "The latter being of considerable extent, it was feared that the troops might lose their
   touch; the Prussian battalions were, therefore, soon halted", and the pursuit left to two
   companies and some skirmishers (Staff p. 270).
4. The brigade, "anxious for its left flank", went back diagonally through the wood in a
   delaying fight; the 4th Rifles left after a quarter to four; the 1st Rifles held the corner at
   Bor until after a quarter to four, when Canstein's battalions appeared on their flank and rear,
   then assembled outside the wood and cheered the Crown Prince (Saxon pp. 236-237). "By 4 o'clock
   this wood was completely cleared" (Staff p. 272).
5. Cost: Hiller's brigade 10 officers and 190 men on the approach and in the wood; the Saxon 1st
   Brigade about 150 (Saxon p. 237; Staff p. 270 gives the Prussian figure and claims prisoners,
   the number unreadable in my copy).
6. The same thing in the Swiepwald: detachments of the 7th Division driven out were "rallied ...
   and led forward again" at once (Staff p. 234), and the division held the north of the wood for
   six hours.

In the game the brigade stood on the south edge, was struck there by both brigades of the 15th
Division at 2.3 to 1, **routed** (losing 330 to the bayonet), and was then ridden down for
400 prisoners while it ran.

## What the record says about the garrison

The garrison of Problus went back by order as the attack came in and rallied behind the Saxon
batteries on the road from Bor to Briza, north-east of the village (Saxon p. 234), although
Hiller's brigade was by then on the height south-east of it.

In the game a body that gives way goes **straight away from whoever beat it**, and the
battalions of a brigade that has broken up keep going back straight away from the nearest formed
enemy. With Prussians east and south-east of Problus, the garrison's battalions were sent
north-west, through the gap behind the attackers, and wandered about the Prussian rear until
17:00 or 18:00, shot at by one brigade after another. In one battle followed on the map the 5th
Battalion went from Problus to the Popowitz wood, then to the Sadowa road, and ended with one
man.

## Built

Two general rules and four changes to the battle's script.

- **A body going back does not go further into the enemy's country.** Each army has a line of
  retreat (a point in the scenario: the Elbe at Königgrätz for the North Army and the Saxons, Dub
  for the First Army, Nechanitz for the Elbe Army, Zizelowes for the Second). Pushed from the
  side away from it, a body goes straight back as before. Pushed from the side of it, it slides
  off sideways across the enemy's front. I found no body in the record that fell back away from
  its own army (the cases above; Brandenstein's brigade behind Maslowed and Poeckh's between the
  batteries, Staff p. 216). `combat.gd`, `_away` and `rear_of`.
- **Infantry beaten in a wood and not cut off is forced back through it, not routed.** Whoever
  is cut off in a wood still lays down his arms, as before. `combat.gd`, `through_wood`.
- Script: the 1st Brigade stands on the west front of the wood, not the south edge; the 14th
  Division's two brigades and the advance guard's left attack from 14:35 (they were ready at
  half past two, Staff p. 251; the Saxons have the attack from half past two and Problus entered
  about three, which is also the hour the test takes for Problus; it was 15:00, and Problus fell
  at 15:29); the 15th Division goes for the wood at 14:50; the garrison's order to leave is at
  15:00 with the corps' order to retreat (it was 15:30, marked a guess).

## Not built

- The abatis itself. The game's field works are breastworks that shelter men from fire and
  double them hand to hand; an abatis is an obstacle, and this one was "carried at the first
  onset". Nothing is added for it.
- The Leib Brigade's noon attack (about 600 lost, the record perhaps 300 for its whole day). It
  wins its fights and pays in closing fire against single battalions. Left for the next round.

## Result

32 battles, seeds 1 to 32, against the same 32 before (the branch with the advance guard on
time). All ten check scripts pass, with four new checks.

| | Record | Before | After |
|---|---|---|---|
| Saxony, all losses | 1,501 | 3,912 | 2,929 |
| Saxony, by fire | | 2,461 | 1,874 |
| Saxony, hand to hand | | 684 | 946 |
| Saxony, unwounded prisoners | 87 | 722 | 99 |
| Saxony, guns lost | 1 | 1 | 4 |
| Prussia, all losses | 9,172 | 11,352 | 11,163 |
| Elbe Army | 1,647 | 2,513 | 2,526 |
| Austria, all losses | 42,812 | 33,981 | 33,702 |
| Austria, unwounded prisoners | 12,879 | 9,012 | 8,601 |
| Austrian I Corps | | 4,958 | 5,886 |
| Problus taken | 15:00 | 15:29 | 15:06 |
| Losses per Prussian loss | 4.8 | 3.4 | 3.3 |

The Saxons are now at twice the record, not 2.6 times. What is left is fire (1,874) and the
hand-to-hand bill in village and wood (946, up because the fights at Problus and in the wood
now both happen in full). The Saxon guns lost rise from 1 to 4 a battle and want a look. The
rest of the field moves little; Austria is still about 9,000 short.

Full tables: `tests/history/koniggratz_1866_falling_back.md`.
