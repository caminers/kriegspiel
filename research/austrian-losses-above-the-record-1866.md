# Where Austria's losses above the record come from, 1866

Asked 17 December 2026, after PRs 32 and 34 were merged: with all the rules together the test
gives Austria 63,882 lost against 42,812 in the record. Find where the extra 21,000 come from.
The one rule proposed was built on 17 December 2026 (results in
`tests/history/koniggratz_1866_broken_troops.md`).

Confidence: A = stated outright in the source. B = my reading of it. Game figures are measured,
from 32 battles (totals) or from 8 battles, seeds 1 to 8, with a temporary per-unit print every
half hour (everything by unit).

## Sources

- PS: Prussian General Staff, *The Campaign of 1866 in Germany* (archive.org
  campaigningerma00abthgoog), by page.
- ÖK: *Österreichs Kämpfe im Jahre 1866*, vol. III (archive.org 10047692bsb), by page.
- Bog.: Boguslawski, *Tactical Deductions from the War of 1870-71*, by page.
- Earlier notes in this folder: `chlum-and-prisoners-1866.md`,
  `chlum-village-and-beaten-troops-1866.md`, `works-fatigue-breaking-off-1866.md`.

## 1. The 32 battles with everything merged (main 294c8fe)

| | Record | Game |
|---|---|---|
| Prussia | 9,172 | 16,654 |
| Austria | 42,812 | 63,882 |
| Austria, unwounded prisoners | 12,879 | 15,042 |
| Saxony | 1,501 | 8,035 |
| Austro-Saxon losses per Prussian loss | 4.8 | 4.3 |
| Chlum taken | 14:45 | 15:02 |

Austria by the clock: 20,676 at 14:00, 29,235 at 15:00, 40,339 at 16:00, 54,794 at 17:00,
63,882 at 18:30. By corps: II 16,583, IV 14,254, III 10,973, I 6,722, X 5,830, VIII 4,403,
VI 3,428.

## 2. Where the extra losses are in the game (8 battles)

| Measure, mean per battle | Austria | Saxony | Prussia |
|---|---|---|---|
| Infantry brigades on the field | 36 | 4 | 33 |
| Brigades that end with more than half lost | 12.3 | 1.6 | 0.1 |
| Brigades that end with more than three quarters lost | 8.6 | 0.5 | 0 |
| Brigades that end wiped out (over 95%) | 7.3 | 0.4 | 0 |
| Infantry losses | 58,621 | 7,794 | 16,398 |
| Of which the part beyond half of each brigade | 17,868 | 1,731 | 18 |
| Lost by brigades that were routed and standing still | 13,362 | 901 | 32 |
| Lost by brigades that were routed and running | 2,351 | 420 | 113 |
| Lost by steady brigades | 35,597 | 5,587 | 13,563 |

- **The extra 21,000 is the destruction of whole brigades.** Seven Austrian brigades a battle are
  wiped out to the last man, and the losses beyond half of each brigade's strength come to 17,900.
- **They are destroyed after they break, standing still.** A routed body runs 1.5 km and stops.
  It rallies only after six quiet minutes and a test (two harder for every earlier rout). If the
  enemy is still in reach it is fired on like any target, so it is never quiet, never rallies and
  never moves again. Of the half-hour looks at a routed, standing brigade, a quarter have an enemy
  within 250 m and 58% within 600 m. Infantry within 300 m takes a tenth of it prisoner each pulse
  for three pulses; below a tenth of its strength the rest surrender.
- Examples, seed 3: Thom's brigade (flank guard of II Corps) is routed north of Maslowed before
  14:00 with 5,697 of 7,286 lost and stays there until it has lost 7,285. Prohaska's loses 5,249
  of 5,250 at Sadowa. Knebel's loses 5,147 of 5,148 between 17:00 and 18:30.

## 3. What the record says about broken troops

| # | Who | What happened | Source | Conf. |
|---|---|---|---|---|
| 1 | Austrian army, all day | 41,499 men lost; no brigade is reported destroyed | ÖK 383-384 | A |
| 2 | Austrian I Corps | The worst case found: 10,000 of 20,000 in a 20 minute attack and the retreat | ÖK 361 | A |
| 3 | Brandenstein's brigade, beaten in the Swiepwald 10:30 | "Rallied behind Maslowed, and then fell back to the heights eastward of Chlum"; later marched in order and attacked again | PS 216; ÖK 347 | A |
| 4 | Poeckh's brigade, same fight | "Had suffered severely"; the débris of its battalions "rallied between the Batteries III and II", behind the gun line; retreated without fighting, together again on 6 July | PS 216; ÖK 376 | A |
| 5 | II and IV Corps at noon | Of 59 battalions: 13 intact, 8 weakened but collected and usable, 30 fighting, 8 "not to be counted on for now" | ÖK, page not noted (see `chlum-village-and-beaten-troops-1866.md`) | A |
| 6 | Regiments Nobili and Gerstner, Problus | "Dispersed", leaving 600 and 230 prisoners. "The swarms of fugitives" ran into the Saxon second line, which "let the fugitives pass through its ranks, then closed them again" and fired | PS 248 | A |
| 7 | Fleischhacker's battery and infantry, 14:30 | Fugitives driven back by hussars; "part of them fled towards" the next village "where they fell into the hands of other Prussian detachments" | PS 227 | A |
| 8 | Guard out of Rosberitz | Driven out, rallied "in minutes" at a hollow way 400 to 500 m back, behind a formed line and two batteries | PS 262 | A |
| 9 | Austrian rifle battalion at the hollow way | Routed by a charge as it turned; no further mention | PS 263 | A |
| 10 | The army after 16:30 | Streams towards the Elbe bridges and Königgrätz; covered by the cavalry and the gun line | PS about 291 (page not rechecked) | B |
| 11 | 1870, general | Repulsed troops "rallied quickly and went forward again" | Bog. 79-81 | A |

### What follows (B)

- Broken troops **went on until something of their own was between them and the enemy**: a
  village, a gun line, a second line, a hollow way, or simply distance (cases 3, 4, 6, 8, 10).
  There they rallied, often quickly.
- Those who could not get behind anything were **taken**, in hundreds, where the enemy was among
  them or across their road (cases 6, 7).
- No case shows a broken body halting in the open inside the enemy's fire and staying there.
- Brigades were wrecked for the day at a third to a half lost (cases 2, 4, 5). None was destroyed.

## Proposed (built)

1. **Broken troops keep going until they are out of the enemy's reach.** A routed body does not
   halt while a formed enemy can see it within gun range, unless a formed body of its own side
   stands between. It stops and may rally behind its own troops or out of sight. Both sides.
   The prisoner and riding-down rules stay as they are, so a body that is caught still pays.

Seen, not proposed:
- Whether fire at running men should count in full (2,351 a battle; no figure found).
- Steady Austrian brigades take 12,100 hits a battle standing within 100 m of Prussian rifles.
  Looked at before (`halting-distances-1866-1870.md`); not looked at again here.
- Saxony's 8,035 against 1,501: only 1,700 of it is of this kind. The rest is a separate question.

## Not found

- Austrian losses by corps or brigade (the table in ÖK's appendix 4 is not legible in the scan).
  Only I Corps' is known, so the game's II, III and IV Corps figures cannot be checked one by one.
- How far broken troops ran before they rallied, as a distance.
- The loss of any brigade after it broke.
