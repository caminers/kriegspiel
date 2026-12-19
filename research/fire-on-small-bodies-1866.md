# How much fire a small body draws, and how the game's fire differs by weapon

19 December 2026. After the village rules (PR 53) the Saxon total did not fall, because
battalions going back formed were shot by every brigade within 300 m. Chris said yes to
research on how much fire a small body should draw, and added four points the same evening:
300 m is at the limit of the Prussian rifle and the Austrians, as he remembered, still had
many smooth-bores; rates and ranges must differ by weapon; effective ranges are firing-range
figures for a practised shot; and training, experience, morale and fatigue pull rate and
accuracy well down. This note answers all of that. No rule is built; two trial switches,
off by default, size the causes.

Confidence: A = stated in the source. B = my reading or arithmetic. Game figures: 8 battles
with `--pairs` for the tallies, 32 battles (seeds 1 to 32) for totals, on PR 53's code.

## How the game's fire differs by weapon now

| | Prussia | Austria | Saxony | Source of the weapon figure |
|---|---|---|---|---|
| Rifle | Dreyse needle gun, breech-loader | Lorenz M1854, rifled muzzle-loader | Rifled muzzle-loader, Minié type | Workbook, Small arms sheet |
| Practical rate, rounds a minute | 5 to 6 | 1 to 2 | 1 to 2 | Workbook |
| Aimed range | 200 m at a point target, volleys further; sighted to 527 m | 300 m; sighted to 675 m | 300 m | Workbook |
| Game: fire rating | 8 | 3 | 4 | Game ratings sheet, all marked "Guess" |
| Game: rounds a minute for ammunition | 3.0 | 1.0 | 1.2 | scenario "supply" |
| Game: rifles open at | 250 m | 300 m | 300 m | scenario ratings |
| Game: share of men firing in the field | 0.35 | 0.20 | 0.25 | formation table |

The Austrian infantry of 1866 did not carry smooth-bores. Every line battalion had the Lorenz
rifle, which outranged the needle gun and was the more accurate weapon; what it lacked was
rate of fire and loading lying down. The smooth-bores on this field were guns: Saxon
12-pounders and part of the Austrian reserve. So on range the game has the two sides the
right way round, and on rate it gives Prussia about three times the Austrian rate where the
weapons give three to five times.

What the game does not have:

- **Effect falling with range.** A rifle hits 1.5 times as hard inside 100 m and then at one
  flat rate out to its opening range, and not at all beyond. Of all rifle hits in 8 battles
  84% fell between 100 and 300 m and 15% inside 100 m.
- **Fatigue.** Moving halves fire, shaken troops fire at three quarters, disordered troops
  at half, a standing fire fight slackens to a quarter after six minutes, and short
  ammunition cuts it. Fatigue lowers weight in hand-to-hand fighting only; it does not touch
  fire. Training and experience are inside the one fire rating, which is a guess.

## What the record says about range and volume

- "Nor did the infantry fire tell except at close quarters"; the Prussian army's cartridges
  fired in the battle "barely exceeded one per man" (Hozier, A; in
  `research/fire-and-villages-1866.md`). The game's Prussians fire 6.6 a man.
- Volleys were opened at 350 paces, 263 m, and file fire at 250 (Staff p. 136, A).
- The needle gun's point-blank range was 280 m (Balck, *Tactics* I, p. 153, A).
- At Problus the leading Prussian battalion lay down behind a bank 400 paces, 300 m, from
  the village and "kept up a rapid fire on the skirts of the village" until the others came
  up (Staff p. 253, Saxon General Staff p. 231, A): fire at 300 m was used, and did not
  decide the fight.
- "In 1866 the Austrian artillery inflicted 16% of our losses" (Balck I, p. 167, A; the whole
  war, not this battle alone). In the game guns give 60% of the hits Prussians take by fire.
- A firing line put about 1.3 rifles on each metre of front; a brigade of six battalions
  attacked on 1,500 m (Balck I, pp. 235-236, A, from the later German regulations). The
  game's Prussian brigade fires 1,050 rifles on a 655 m front, 1.6 a metre.

Not found in the texts read (Balck, Boguslawski, Hohenlohe's *Letters on Infantry*): hit
rates by range for the 1866 rifles in battle; any statement of how far behind a firing line
troops could fire past it. That troops do not fire through a formed body of their own is
taken as plain fact.

## What the game does to a small body

1. **A battalion counter draws eight times the rifle fire per man that a brigade counter
   does** (0.53 hits per man against 0.063, 8 battles). Up to ten different units fired on
   one battalion in an hour.
2. **Half of all rifle hits are fired through the firers' own formed troops**: 52% over the
   whole field, 60% of those on battalion counters, 55% of those on the Saxons. Every unit
   fires at the nearest enemy within range whatever stands between. Brigades are 650 m wide
   and 320 m deep, range is measured between edges, and counters overlap, so the second and
   third lines of an attack and the brigades beside it all reach the same battalion. The
   game already has the test (`_screened`: a formed body of one's own side on the line
   between two units) and uses it to say when broken troops are covered from the enemy. It
   is not applied to fire.
3. Geometry alone does not limit the fire. A battalion 200 m wide can be reached by about
   2,200 rifles standing two deep on a half circle 200 m off, and two brigades supply 2,100
   firers. So a rule that caps rifles by the room to stand would hardly bite; the fault is
   the fire that passes through other troops, not the number that could in theory bear.

## Two trials (32 battles each; switches off by default)

| | Record | PR 53 | No rifle fire through own formed troops | Rifles at half effect from 100 m to opening range |
|---|---|---|---|---|
| Prussia, all losses | 9,172 | 12,775 | 11,190 | 12,398 |
| Second Army | 2,265 | 4,640 | 3,602 | |
| First Army | 5,260 | 4,992 | 4,884 | |
| Elbe Army | 1,647 | 3,143 | 2,704 | 2,947 |
| Austria, all losses | 42,812 | 35,852 | 29,035 | 28,326 |
| of which unwounded prisoners | 12,879 | 5,579 | 4,824 | 5,096 |
| Saxony, all losses | 1,501 | 4,702 | 3,786 | 4,006 |
| Austro-Saxon losses per Prussian loss | 4.8 | 3.3 | 3.0 | 2.7 |
| Prussian cartridges a man | about 1 | 6.6 | 3.2 | 6.4 |
| Problus, Chlum, Lipa taken | 15:00, 14:45, 16:00 | 15:29, 14:42, 15:50 | 15:29, 14:42, 15:50 | 15:29, 14:42, 15:50 |

`--set=combat.trial_no_through=1` (since replaced by the built rule, see the end of this note) and `--set=combat.trial_mid_range=0.5`.

- Stopping fire through own troops halves the Prussian cartridges, takes a fifth off the
  Saxon loss and 1,600 off the Prussian, most of it in the Second Army, and moves no place's
  hour. It also takes 6,800 off the Austrians, who were already 7,000 short.
- Halving rifle effect beyond 100 m does much less for the Saxons, leaves the cartridges
  where they were, and costs the Prussians more prisoners (their fire stops fewer attacks).
  The record supports fire telling mainly at close quarters, but I found no figure to set
  the fall by, so 0.5 here is only a probe.

## What this means

- **Proposed: troops do not fire through a formed body of their own side** (rifles; guns on
  higher ground are a separate question). It is a physical fact, the test exists in the
  game, and it is the largest single cause of the fire small bodies draw.
- **Not proposed yet: effect falling with range, and fatigue lowering fire.** Both are
  right in principle, and Chris's points stand: the game has neither. Each needs a figure
  from the record before it is built: hit rates by range for the needle gun and the Lorenz
  (Plönnies' trials and the Prussian musketry school are the places to look), and something
  on tired troops' fire.
- **The Austrian shortfall is a separate matter and gets worse as the fire is corrected.**
  Austria is 7,000 under the record on PR 53 and 13,800 under in the first trial, and the
  gap is prisoners (4,800 against 12,879) and guns (107 against 187): the retreat and
  pursuit, not the fire fight. With less fire killing them, more should be taken, and they
  are not. That is the next thing to trace once the fire is settled.
- The Saxons are still 2.5 times the record after the first trial. No single cause is left
  there that I can name.

## Built: no rifle fire through own formed troops

Chris chose "Build it, then trace Austria" (18 December, evening). The rule as built
(`combat.masked`): infantry whose straight line to its target passes through a formed body
of its own side keeps its rifles silent, spends no cartridges and does not tire as in a
fire fight; its own guns still fire. "Through" means through the body itself. The trial
switch above also counted a line passing within 200 m of a friend's flank, which is wider
than the fact warrants, so the built rule takes off less than the trial did. Broken troops
running back mask nobody. Four checks in tests/combat_checks.gd; all ten check scripts pass.

32 battles on top of the nerves and fatigue scale (PR 55); full tables in
tests/history/koniggratz_1866_no_fire_through.md.

| | History | PR 55 | With the rule |
|---|---|---|---|
| Prussia, all losses | 9,172 | 12,792 | 12,108 |
| Second Army | 2,265 | 4,635 | 4,322 |
| Elbe Army | 1,647 | 3,130 | 2,772 |
| First Army | 5,260 | 5,027 | 5,014 |
| Austria, all losses | 42,812 | 33,797 | 28,504 |
| of which to fire | | 24,392 | 19,649 |
| of which prisoners | 12,879 | 6,120 | 5,668 |
| Austria, guns lost | 187 | 102 | 102 |
| Saxony, all losses | 1,501 | 4,508 | 4,021 |
| Austro-Saxon losses per Prussian loss | 4.8 | 3.1 | 2.8 |
| Prussian cartridges a man | about 1 | 6.4 | 4.0 |

Prussian cartridges fall by more than a third and every Prussian and Saxon figure moves
toward the record. Austria moves away: 14,300 under the record now, of which 7,200 are
prisoners never taken. The fire fight is no longer what is wrong with Austria's total; the
retreat is.
