# What the guns of 1866 fired at

Written 19 December 2026, after the trace of the Elbe Army's excess
(`elbe-army-excess-1866.md`): in the game a gun fires at the nearest enemy it can see, whatever
that is.

## The record

Guns came into action against the enemy's guns, at whatever range they could reach.

- Hohenlohe, commanding the Guard's reserve artillery at Königgrätz: "I ordered the batteries
  to take up a position ... against the enemy's artillery, which was posted on the hill of
  Horenowes". The first range was 4,000 paces; he closed to 1,900. "On my right and left other
  batteries also fired on it, and altogether 90 guns were firing on the target" (*Letters on
  Artillery*, p. 61).
- Nechanitz: three Saxon rifled batteries "opened fire on the two batteries of the Prussian
  advanced guard on the hill of Lubno", at 4,000 paces (Prussian Staff History, pp. 244-245).
- The Saxon battery Heydenreich, east of Tresowitz, "worked with success against the Prussian
  flank batteries of the First Army at Mokrovous and Dohalicka" (Saxon General Staff, p. 226).
- When Hohenlohe's first battery showed itself between Maslowed and Nedelist "a rapid fire
  kept up by more than 100 guns commenced" on it; south of Chlum later, "hostile batteries
  unlimber ... they opened fire on us ... a line of more than 100 guns" (pp. 65-66, 70).
- As a principle: "the artillery duel ... will always commence an action" (p. 280).

Guns that answered drew the enemy's guns off the infantry.

- "Our fire had only one effect, which was certainly essential, that of drawing upon ourselves
  the attention and the fire of the formidable line of the enemy's artillery, and of thus
  averting it altogether from the infantry" (Hohenlohe p. 68; his guns were at 1,350 paces).
- From the hill of Horenowes at very long range he fired "only just enough to draw off the
  enemy's fire from our advancing infantry" (p. 64).
- The 14th Division crossed the open to the wood of Popowitz and "the enemy's artillery caused
  but little loss, as it was engaged with the 15th Division" (Staff History p. 251): a gun line
  has one target at a time.

Guns turned on troops that came close.

- During the duel at Horenowes a battery in column of route, then a battalion climbing the
  slope, came "at a shorter range than that on which the Austrian artillery stood": "all my
  batteries began to fire at this column" (Hohenlohe p. 62; the gun line was at 1,900 paces).
- South of Chlum, with no guns yet against him, he fired on masses of infantry "about 900
  paces" off (p. 69).
- Heydenreich's battery left the Prussian batteries, changed front and drove the infantry from
  the east point of the wood of Popowitz with shrapnel at about 500 paces (Saxon staff p. 226).
- Forty guns of the Austrian IV Corps at Maslowed "played upon the Prussian battalions during
  their advance" into the Swiepwald, under their muzzles; "in vain the 18 Prussian guns
  attempted to draw the fire off from the infantry; they were 3,500 paces off" (Staff History
  p. 191).

Against this: the Holawald was shelled for hours from Lipa, at 1,200 to 1,500 m by this map,
with Prussian batteries in action behind it. Guns did fire on infantry beyond 1,000 m when
they chose to.

## The rule

A unit that fires as a battery (artillery, a horse battery, or a brigade's battery while the
brigade's rifles have nobody in reach) picks its target in this order:

1. the nearest enemy it sees, if that enemy is inside 1,000 m (`GUNS_TURN_M`);
2. failing that, the nearest enemy artillery it sees within its longest range;
3. failing that, the nearest enemy it sees, as before.

`combat.gd`, `_target_for` and `_guns_choose`. Four checks.

The 1,000 m is an estimate. The cases of guns turning on infantry run from 500 to perhaps
1,500 paces (375 to 1,100 m); the Holawald says the figure could be higher. A first build let
guns answer guns only inside effective range (2,200 m), reading the "3,500 paces, in vain" of
the Swiepwald that way. It was dropped: the duels at Lubno and Horenowes were at 4,000 paces.

## Thirty-two battles

| | Record | Before (PR 61) | With the rule |
|---|---|---|---|
| Prussia | 9,172 | 10,628 | 10,304 |
| of it fire | | 7,996 | 7,665 |
| First Army | 5,260 | 4,045 | 3,901 |
| II and III Corps | | 408 | 365 |
| 7th Division | 2,120 | 2,611 | 2,610 |
| Second Army | 2,265 | 3,942 | 3,777 |
| Elbe Army | 1,647 | 2,640 | 2,627 |
| 16th Division (the advance guard) | | 1,226 | 1,169 |
| Austria | 42,812 | 36,406 | 36,146 |
| of it unwounded prisoners | 12,879 | 10,262 | 10,087 |
| guns | 187 | 130 | 124 |
| Saxony | 1,501 | 2,488 | 2,394 |
| Losses per Prussian loss | 4.8 | 3.8 | 3.9 |
| Rounds a gun, Prussia / Austria / Saxony | | 28 / 85 / 64 | 25 / 81 / 60 |

Prussia is 12% over (was 16%), Austria 16% under (was 15%), Saxony 59% over.

Eight battles with tallies, hits by guns a battle:

| | Before | With the rule |
|---|---|---|
| On Prussian infantry and cavalry | 4,040 | 3,355 |
| On Prussian batteries and divisional troops | 107 | 804 |
| On Austrian infantry and cavalry | 1,745 | 1,183 |
| On Austrian batteries | 363 | 774 |

## What it does not do

- The Elbe Army hardly moves. The battalion on the edge of the wood of Popowitz is shelled as
  before (426 hits from beyond 1,000 m, was 433). The Austrian guns that do it, the batteries
  of Brigades Mondel and Knebel and the 3rd and 4th Battery Divisions of the Army Artillery
  Reserve, fire at nothing else all afternoon. The rule would send them at any Prussian
  battery they could see within 3.4 km, and the II Corps' reserve artillery stands 2.4 km from
  them by the trace, so I infer they cannot see the First Army's guns from where they stand, and the battalion in the
  wood is the only enemy in their sight. That is a matter of where those batteries are sited
  on the real ground, not of the rule. Not traced further.
- Guns still make 58% of the fire hits on Prussians (Balck: the Austrian artillery caused 16%
  of the Prussian loss). What a gun fires at was not the cause of that. What its fire does is:
  loss from gun fire does not depend on the size of the target, and "the artillery of both
  sides shot badly" (Hohenlohe pp. 75-76).
- Hits on Prussian batteries and divisional troops rise to about 800 a battle. The record has
  batteries standing under 100 guns with one man wounded (Hohenlohe p. 66). The divisional
  troops are counters of guns, cavalry and pioneers together, so part of this is the counter;
  the rest is the same over-effect of gun fire.

## Open

- Where the Austrian centre's batteries stand, and what they can see from there.
- The effect of gun fire by range and by the size and depth of the target.
- The 1,000 m, from more cases.

Results: `tests/history/koniggratz_1866_gun_targets.md`.

## Corrected, 23 December 2026: the nearest enemy in sight

The rule above sent a battery at the enemy's guns whenever no enemy stood inside 1,000 m. On
the real ground with the gun line on the brow that left the wood of Sadowa (the Holawald on
this map) almost unshelled: 1,200 to 1,500 m from the battery in front of Lipa, with Prussian
batteries in sight further off. In 32 battles the 8th Division lost 345 men (record about 760),
II Corps 167 (record 34 officers and 1,322 men), the First Army 2,367 (record 5,260).

Read again, the record does not carry a preference for guns:

- At the wood of Sadowa, with three rifled batteries of the 8th Division in action on the
  ridge towards Cistowes, "all endeavours still failed to induce the enemy to turn his guns
  on the Prussian batteries, and thereby lessen the very severe fire which his numerous
  artillery kept up against the wood" (Prussian Staff History p. 201).
- "The Prussian Artillery could only imperfectly succeed in drawing the fire of the Austrian
  batteries off from the Infantry"; the battery in front of Lipa "poured an incessant shower
  of shrapnels and shells, not only on the Sadowa wood, but also on the reserves which stood
  behind it" (pp. 236-237). The infantry stood "for more than five hours in so destructive a
  fire of artillery" (p. 241).
- The Swiepwald case above (p. 191) is the same: guns 3,500 paces off could not take the fire
  from infantry under the muzzles.
- At Horenowes the battalion that drew every gun was nearer than the gun line (Hohenlohe
  p. 62).
- Where Hohenlohe's guns did take the fire "altogether from the infantry" (p. 68), that
  infantry was the Guard's skirmishers in the high corn, whom the Austrian gunners "could not
  see ... on account of the thick smoke" (p. 67). The game has that as its own rule
  (`corn-and-smoke-1866.md`).
- The duels at 4,000 paces (Lubno, Horenowes) were fought while nothing nearer was in sight.
- Hohenlohe's order on the hill of Horenowes, to fire "only just enough to draw off the
  enemy's fire from our advancing infantry" (p. 64), is what he meant to do; he does not say
  that it worked, and calls the fire at that range useless.

Every case fits one rule: **a battery fires at the nearest enemy it sees.** The steps for
guns and the 1,000 m (`GUNS_TURN_M`, an estimate) are taken out of `combat.gd`; `_target_for`
is the same for every arm again. Two checks replace the four.

Thirty-two battles (`tests/history/koniggratz_1866_guns_at_the_nearest.md`):

| | Record | Before | Nearest in sight |
|---|---|---|---|
| Prussia | 9,172 | 8,049 | 9,126 |
| First Army | 5,260 | 2,367 | 3,012 |
| 7th Division | 2,120 | 1,295 | 1,394 |
| 8th Division | about 760 | 345 | 712 |
| II Corps | 1,356 | 167 | 267 |
| Second Army | 2,265 | 3,483 | 3,873 |
| Elbe Army | 1,647 | 2,199 | 2,241 |
| Austria | 42,812 | 37,628 | 37,903 |
| Saxony | 1,501 | 2,558 | 2,635 |
| Losses per Prussian loss | 4.8 | 5.0 | 4.5 |

The 8th Division comes to its figure. II Corps does not: in the game the 4th Division stands
behind the wood all day, where the record has it sent into the wood at noon.
