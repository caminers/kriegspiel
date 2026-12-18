# What still puts Austria over the record: killed and wounded among broken troops, 1866

Asked 17 December 2026, after PR 36: research the two things left open there, brigades that
lose more than half while steady, and fire on broken troops as they run. Measured on top of
PR 36. Both rules were built on 17 December 2026, with two corrections found in testing (section 4;
results in `tests/history/koniggratz_1866_going_back.md`).

Confidence: A = stated outright in the source. B = my reading of it. Game figures are measured,
from 8 battles (seeds 1 to 8) with temporary prints of every loss, pulse by pulse.

## Sources

- PS: Prussian General Staff, *The Campaign of 1866 in Germany* (archive.org
  campaigningerma00abthgoog), by page; where the scan's page number is unreadable, by OCR line.
- ÖK: *Österreichs Kämpfe im Jahre 1866*, vol. III, by page.
- Bog.: Boguslawski, *Tactical Deductions from the War of 1870-71* (archive.org
  tacticaldeducti00bogugoog), by page.
- Hoh.: Hohenlohe, *Letters on Infantry* (archive.org lettersoninfantr00hoherich), by page.

## 1. First, a correction

The note of PR 35 said ten Austrian brigades a battle end with more than half lost, "most of it
taken while steady". The second half of that was wrong. It came from looking every half hour.
Pulse by pulse (3 minutes), steady or shaken Austrian brigades that have already lost half lose
only about 700 men a battle more. Brigades go over half **after they break**.

## 2. Where Austria's infantry losses are, pulse by pulse (54,100 a battle)

| State of the brigade when hit | By fire | In the assault (hand to hand, laying down arms) | Taken, ridden down, strayed |
|---|---|---|---|
| Formed (steady or shaken) | 14,200 | 14,200 | 3,900 |
| Falling back (retreating) | 4,700 | 0 | 0 |
| Broken (routed) | 7,600 | 0 | 9,500 |

Against the record (ÖK 383-384):

| | Record | Game, 32 battles with PR 36 |
|---|---|---|
| Killed, wounded, and wounded left to the enemy | 21,455 | 41,048 (fire 35,668, hand to hand 5,380) |
| Missing | 7,367 | 2,734 (stragglers) |
| Unwounded prisoners | 12,677 | 12,603 |

- **The whole overshoot is killed and wounded.** Prisoners are on the record.
- **12,300 men a battle are shot after their brigade has given way**, as many as are shot in all
  the formed fighting of the day.

### The fire on troops that have given way (12,300)

| | Falling back | Broken |
|---|---|---|
| All | 4,700 | 7,600 |
| The body had moved less than 100 m in the last 3 minutes | 4,100 | 3,250 |
| Enemy infantry on two sides of it (the game's "cut off") | 2,200 | 3,300 |
| Shooter within 100 m | 200 | 2,500 |
| Hit eight pulses (24 minutes) or more after it broke | | 4,000 |

Two things in the game produce this.

- **A body that goes back first wheels about at 30 degrees a minute.** `counter.gd` `advance`
  turns the counter to face where it is going before it moves, at `TURN_DEG_PER_MIN` 30. A brigade
  that breaks or is driven back therefore stands six minutes with the enemy at close range before
  it takes a step. 7,350 of the 12,300 fall on bodies that had hardly moved.
- **A broken body with the enemy on two sides is shot, not taken.** It lays down its arms only as
  the result of a hand-to-hand fight, or when it gives way before one in cover. Under fire alone
  it runs from one enemy towards the other for as long as it lasts.

## 3. What the record says

| # | What | Source | Conf. |
|---|---|---|---|
| 1 | The Austrian army lost 14% at Königgrätz; "individual Austrian corps in 1866 from 25 to 33 per cent"; some Prussian corps in 1870 33 to 40% | Bog. 111 | A |
| 2 | 1870: "the loss was always the greatest for the troops which made a direct attack"; III Corps a third on 16 August, the 1st Guard Division the same on the 18th; regiments at Wörth and Spicheren a quarter to 40% | Bog. 108-109 | A |
| 3 | Austrian I Corps, the worst case of 3 July: 10,000 of 20,000 | ÖK 361 | A |
| 4 | Austrian VI Corps at Nachod: 7,145 men, "of whom about 2,500 were taken prisoners" | PS 98 | A |
| 5 | Schweinschädel: the hardest-hit Prussian battalion lost "more than 33 per cent", the next 20% and 25% | PS, OCR line 9486 | A |
| 6 | Fire on men running: the French "when retreating under the murderous fire of our breechloading guns and rifles, suffered losses which we escaped" | Bog. 108 | A |
| 7 | Sedan: an attack on two companies "died away. Only a few survivors turned to fly, and were shot down by the pursuing fire of the infantry" | Hoh. 46-47 | A |
| 8 | St Privat: nine French battalions rose and retired; "our shells wrought great destruction among these masses, as they fled up the slope" | Hoh., OCR line 3184 | A |
| 9 | Schweinschädel: Austrian columns came to 60 paces of the Prussian line; "here, however, their columns halted and faced about" | PS, OCR line 9164 | A |
| 10 | A Guard company "which had retreated from Rosberitz, halted and fronted" beside the covering line | PS 263 | A |
| 11 | Troops with the way out cut were taken, not shot down: Rosberitz 3,000 prisoners, "entered on all sides"; Wsestar 700; the 11th Division nearly 5,000 from troops whose road it crossed; fugitives "fell into the hands of other Prussian detachments" | PS 285, 286-287, 291, 227 | A |

### What follows (B)

- **Fire on men going back was deadly** (6, 7, 8). Nothing supports weakening it.
- **Turning to go back took no time.** Columns "halted and faced about" (9), a retreating company
  "halted and fronted" (10). Facing about is a turn by each man where he stands. No account has a
  body standing for minutes at close range while it turns.
- **Broken troops with the enemy on two sides were taken** (11).
- Whole corps were out of the fight at a quarter to a third lost, and one at a half (1, 3, 4).
  The game has ten Austrian brigades a battle over half.

## Proposed (built, see section 4)

1. **Troops going back face about at once.** A body that falls back, breaks, or is ordered to
   withdraw turns about without the wheel and moves in the same pulse. Both sides.
2. **Broken troops under fire with enemy infantry on two sides lay down their arms.** The same
   rule as now applies after a hand-to-hand fight (four in ten taken, the rest get out as they
   can), applied to a body already falling back or broken. Both sides. This will raise prisoners,
   which are on the record now, and lower killed and wounded.

Seen, not proposed:
- Formed Austrian brigades lose 14,200 a battle in the assault stage, 4,900 of it in single
  pulses that cost a brigade four tenths or more (laying down arms). Not looked into here.
- A test under fire comes only at a tenth lost in one pulse and on passing a quarter and a half
  lost. With broken troops out of the way this may matter; it could not be measured here.

## 4. Built, and what testing showed

- Rule 1 as proposed (`counter.gd` `advance`).
- Rule 2, first for every body falling back or broken: Prussian prisoners went from 841 to 5,628,
  because brigades falling back in hand about Chlum were counted. The record has the Guard go out
  of Rosberitz with the enemy on three sides and leave 70 prisoners (PS 261-263). So the rule is
  for broken (routed) troops only.
- With that, Prussian prisoners were still 2,079: the game called a body "cut off" with enemy
  infantry on two sides a right angle apart, which a village attacked on three sides always is.
  Rosberitz was held against three sides and left with 70 prisoners; an hour later it was "entered
  on all sides" and gave 3,000 (PS 285). **"Cut off" now means an enemy straight behind** (within
  45 degrees), as seen from the enemy in front. This also governs the older surrender rules.

## Not found

- How many of the Austrian killed and wounded fell on the retreat.
- A drill regulation for facing about (the two accounts above are what I have).
- Austrian losses by brigade.
