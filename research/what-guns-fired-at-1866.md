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
