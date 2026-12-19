# Calibrating on the real ground, round 1: broken brigades and the Saxon reserve

19 December 2026. Chris asked to merge the re-sited battle (PR 51) and start re-calibrating the
rules on the real ground. This round takes the largest gap, the Saxon corps, which lost 6,142
men a battle in the game against 1,501 in the record. Nothing here was set against the
battle's totals: one defect in the rules is mended and the Saxon reserve gets the orders the
record gives it.

Confidence: A = stated outright in the source. B = my reading of it. Game figures are means of
32 battles (seeds 1 to 32) unless a line says 8.

## Sources

- Prussian General Staff, *The Campaign of 1866 in Germany* (London 1872), archive.org
  `campaigningerma00abthgoog`, "Staff" below.
- Saxon General Staff, *Der Antheil des Königlich Sächsischen Armeecorps am Feldzuge 1866 in
  Oesterreich* (Dresden 1869), archive.org `derantheildeskn01genegoog`, "Saxon" below. New to
  the project. Fraktur, rough OCR; the per-battalion loss table cannot be read.

## What the record says the Saxons lost

| | Officers | Men | Source |
|---|---|---|---|
| Saxon corps, 3 July | 59 | 1,489 | Saxon, loss summary (A) |
| of whom dead, with those who died of wounds | 24 | 400 | (A) |
| wounded | 32 | 1,002 | (A) |
| unwounded prisoners | 3 | 87 | (A) |
| 1st Infantry Division (2nd and 3rd Brigades) | 40 | 971 | (A) |
| 2nd Infantry Division (Leib and 1st Brigades) | 19 | 463 | (A) |
| Reiter Division | | 36 | (A) |
| Guns lost | | 1 | (A) |
| Austrian VIII Corps | about 92 | about 2,813 | Saxon (A), 558 of them unwounded prisoners |
| Prussian 14th, 15th and 16th Divisions | | about 1,650 | Saxon and Staff (A) |

So the two sides of this wing lost about the same number to each other's fire, and the Saxons
gave up fewer than a hundred unwounded prisoners.

## What the game did, and why

Measured with a new switch, `tests/montecarlo.gd --pairs`, which tallies every loss by fire
under victim, firer, weapon, range band and hour (8 battles).

1. **A broken brigade stood within reach for two hours.** The 3rd Brigade is shown as
   battalions, because the record has it in two villages. In all 8 battles it failed the
   brigade-break test about 15:30. The rule then sent each battalion back one kilometre and
   made the brigade "past obeying" until every battalion had rallied. One battalion had
   usually laid down its arms, so that never happened; the others ignored the order to
   retreat at 15:30 and the corps order at 16:15, stood in and behind the wood south-east of
   Problus, and were shot by the First and Second Armies as they came up: 1,310 of the 4,262
   Saxon losses to ordinary fire fell after five o'clock, to brigades that never fought the
   Saxons in the record.
2. **The reserve and the garrisons left their posts.** Under the rule for supports on local
   initiative, the 1st Brigade marched off at 12:39 to support the Leib Brigade's attack, stood
   600 m west of Ober Prim and lost 1,700 men in the battle traced; battalions left Problus and
   Nieder Prim to support their neighbours in most battles. The record has the 1st Brigade as
   "the last reserve" behind Nieder Prim until after two (Staff p. 250, A), the Crown Prince
   choosing which brigade went forward (Staff pp. 246-247; Saxon p. 210 with its note on why
   he sent the 2nd and not the 1st, A), and the 3rd Brigade in its villages until ordered out
   about three (Staff pp. 244, 252-253, A).

## What was changed

**Rules (general, both sides).** `scripts/combat.gd`, brigade break:

- The battalions of a broken brigade do not halt within sight and reach of formed enemy
  troops. They go back a kilometre at a time (`BREAK_BACK`) until their own formed troops or
  the ground cover them. This is the rule already in force for a broken brigade fought as one
  counter (`_in_reach_of`, from the evidence in `research/austrian-losses-above-the-record-1866.md`:
  Brandenstein's and Poeckh's brigades, the Guard out of Rosberitz, the fugitives at Problus);
  a brigade shown as battalions was simply left out of it.
- A battalion that has laid down its arms, or is down to a remnant under 20 men, no longer
  counts among the brigade's battalions, so the rest can re-form.
- A broken brigade still obeys an order to withdraw, and nothing else (`scripts/main.gd` for
  the player's orders, `tests/montecarlo.gd` for the script). Its brigadier "is taking it out
  of the fight" already; an order that says where to is one he can carry out. Staff
  pp. 252-254 (A): the Saxon brigades beaten at Ober Prim went back by order, formed.

Two new checks in `tests/combat_checks.gd`.

**The history script.** A new script task, `hold`, gives troops the game's own order to hold
at freedom level 2 (`reactions.note_order`), which stops them marching to support others on
their own; any later order lifts it. Five such orders for the Saxon corps, each with its page:
the three brigades behind Problus until they are ordered up, the 3rd Brigade's battalions in
Problus and Nieder Prim, the Leib Brigade after its attack, the rallied brigades behind the
hill, the rearguard in the wood.

## Result

| | Record | Before (main 1398ea6) | Rules and holds | With the two orders corrected |
|---|---|---|---|---|
| Saxony, all losses | 1,501 | 6,142 | 4,471 | 4,492 |
| by fire | | 4,249 | 2,802 | 2,638 |
| hand to hand | | 536 | 763 | 928 |
| unwounded prisoners | 87 | 1,187 | 807 | 831 |
| guns lost | 1 | 11 | 11 | 0 |
| Elbe Army | 1,647 | 2,390 | 2,586 | 2,833 |
| Austrian VIII Corps | about 2,900 | 2,705 | 3,055 | 4,062 |
| Prussia, all losses | 9,172 | 11,753 | 11,899 | 12,134 |
| Austria, all losses | 42,812 | 34,649 | 35,518 | 35,402 |
| Austro-Saxon losses per Prussian loss | 4.8 | 3.5 | 3.4 | 3.4 |
| Problus taken | 15:00 | 15:30 | 15:34 | 15:35 |

Step by step: the brigade-break rule alone 5,581; with the order to withdraw obeyed 5,141;
with the orders to hold 4,471. All ten check scripts pass on the rules.

**Two Saxon orders corrected by the record** (last column):

- The 2nd Brigade's order at 13:50 was an attack on the Hradek wood. The record has it halted
  level with the pheasantry by its brigadier, throwing out skirmishers, when the Austrian
  fugitives and the 68th Regiment's volleys struck it (Saxon pp. 211-213, A). It is now an
  advance to that spot.
- The 2nd Division's batteries were sent with the rearguard into the wood south-east of
  Problus, stopped short of it and were overrun: 11 Saxon guns lost a battle against 1 in the
  record. The record has the last batteries taking "fresh positions to the north of the
  Problus-Charbusitz wood" (Staff p. 254, A). They now go there, and the Saxons lose no guns.

These two did not move the Saxon total; with the 2nd Brigade standing, VIII Corps and the
15th Division fight longer round Ober Prim and both lose more.

## What is still wrong on this wing

The Saxons still lose three times the record. In 8 battles after the first two changes the
ordinary fire that hit them was 2,323 a battle, nearly all Prussian rifles inside 300 m between
one and four o'clock, while Saxon rifles cost the Prussians about 280. Per rifle the game gives
the needle gun in company columns four times the effect of the Saxon rifle against it (fire
0.35 x 8 x 1.2 against 0.25 x 4.2 x 0.8). The record's losses on this wing were about even.
Other open points:

- Saxon formation. The workbook's "battalion columns" is a guess. Looked at and left alone:
  one company in four out as skirmishers is the 0.25 of the men firing that the entry has, and
  a half-battalion column is as dense as an Austrian division mass. The record shows both: the
  Leib Brigade's 15th Battalion "in columns of companies, with a double line of skirmishers"
  (Staff p. 247, A), the 2nd Brigade's leading battalions in column one behind the other with
  one company each thrown out as skirmishers, and the 2nd Rifles deploying into line to fire
  volleys (Saxon pp. 211-214, A).
- Prisoners 831 against 87: the garrison battalions are stormed in Problus and Nieder Prim at
  odds of four to eight to one, routed and followed up, 60 to 80 prisoners each, and the 1st
  Brigade is routed in the rearguard's wood with 300 to 400. The record has Problus defended
  house by house and 300 prisoners there, "the most part of whom were wounded" (Staff p. 253,
  A), so most of the record's prisoners are among its wounded.
- The 27th Brigade lost 21 officers and 367 men storming Problus (Staff p. 253, A); the whole
  14th Division loses 310 in the game. The Saxon rifles do too little as well as suffering
  too much.
- The `--pairs` tally counts hits, so a remnant of one man that is still fired at runs up
  figures that are not losses: read late hours with care.
- Attacks that break up in the last 100 m cost the Saxons several hundred men at a time.
- Elsewhere, unchanged by this round: the 7th Division destroyed in a third of battles,
  Austrian prisoners and guns at half the record, the Second Army at 1.9 times.
