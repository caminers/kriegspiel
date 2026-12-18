# The reserve cavalry on 3 July 1866, and cavalry within rifle shot of infantry

18 December 2026. Round 5 of the loop Chris asked for (keep researching, building and testing
until the totals are within about 15% of history). After PR 41 the Second Army loses 6,633
against 2,265 in the record, and Prussia loses 1,308 unwounded prisoners a battle against next
to none. No number was set against the battle.

Confidence: A = stated outright in the source. B = my reading of it. Game figures are measured,
from 8 logged battles (seeds 1 to 8) on PR 41 unless marked.

## Sources

- ÖK: *Österreichs Kämpfe im Jahre 1866*, vol. III, by page.
- PS: Prussian General Staff, *The Campaign of 1866 in Germany*, by page.
- Bog.: Boguslawski, *Tactical Deductions from the War of 1870-71*, by page.
- Reisswitz: *Anleitung zur Darstellung militairischer Manöver mit dem Apparat des
  Kriegs-Spieles*, 1824 (archive.org reisswitz-1824), the scale of marches.

## What the game did

- In 3 battles of 8 a Prussian brigade (the 21st twice, the Combined Brigade once) gave way
  before an Austrian attack, was charged by a brigade of the reserve cavalry, broke, and with
  enemies on two sides laid down its arms: 1,600 to 1,900 prisoners each time.
- The cavalry that did it stood north of Sweti from the morning and rode through the 11th
  Division on its way to its scripted attack at 16:00.
- Infantry attacked cavalry with the bayonet and fought it hand to hand, in villages too.
- Cavalry ordered back, or drawing off, moved at a walk in line: 2 to 3 km/h measured, 100 to
  200 m in a three-minute pulse, with infantry following at the same pace and firing.

## What the record says

| # | Statement | Source | Conf. |
|---|---|---|---|
| 1 | The 1st Reserve Cavalry Division left its camp at Lochenitz at 08:00; while forming at Sweti it was ordered towards the heights of Chlum and by 09:30 stood south of Chlum, between Rosberitz and the Königgrätz high road. | ÖK 270-271 | A |
| 2 | When Chlum fell the division "had to draw out of the fire" ("musste sich aus dem Feuer ziehen"); one lancer regiment that charged the Guard "suffered enormously". | ÖK 348 | A |
| 3 | It moved to Wsestar and formed again north-west of the village; just before its charge Solms's brigade stood at Wsestar and Schindlöcker's between it and the high road. | ÖK 354-355, 366 | A |
| 4 | Gablenz moved the 3rd Reserve Cavalry Division to cover the left flank towards Stresetitz, right wing on the village, facing south-west. | ÖK 354-355 | A |
| 5 | The reserve cavalry's charges met the Prussian cavalry at Langenhof and Stresetitz; infantry companies in and beside Langenhof fired on the cuirassiers, who "swerved". Four cuirassier regiments lost 17 officers and above 300 men there; the Prussian regiments named lost about 230. | PS 278-280 | A |
| 6 | "Our cavalry charges both in the French and Austrian wars ... will probably not nearly compensate for the enormous superiority of the breechloader when in the hands of a brave and well-trained infantry." | Bog. 94 | A |
| 7 | "The power of cavalry is much restricted, as infantry, even if defeated and dispersed, still possesses great power of resistance against it"; cavalry must be kept "further back". | Bog. 157 | A |
| 8 | Against cavalry attacking in front or obliquely "the skirmishers will find it quite sufficient to draw up in line". | Bog. 179 | A |
| 9 | In a two-minute move formed cavalry covers 600 paces at the trot and 800 at the gallop; infantry in action covers 250. Beaten cavalry goes back two moves at the gallop and then at the trot. | Reisswitz, scale of marches and the rules for beaten cavalry | A |
| 10 | The cuirassiers "trotted straight on towards Langenhof" and "broke into a gallop". | PS 279 | A |

Not found: the reserve cavalry's losses for the day, and any case in 1866 of Prussian infantry
broken by a charge.

## What is changed

Script (`tests/history/koniggratz_1866.json`): the 1st Reserve Cavalry Division south of Chlum
from 09:00 (row 1), to Wsestar at 15:00 (rows 2, 3); the 3rd towards Stresetitz at 14:45 (row
4). Guessed and marked so: both afternoon hours and the spots on the game map.

Rules, for every side:

1. **Cavalry does not stand within rifle shot of formed infantry unless it means to charge.**
   Halted within the rifles' long range (600 m) of formed enemy infantry that it can see, and
   not ordered to attack with a charge in it, it draws off 500 m, in hand. Infantry sent at
   cavalry on foot finds it gone, or, if the cavalry means to charge, stands and fires. (Rows
   2, 7.) *Guess: the 500 m, the same step a battery takes.*
2. **Cavalry in action trots.** Going in to attack, drawing off, ordered back or beaten, it
   moves at 13 km/h (600 paces in two minutes, row 9), and a third faster when it runs. On an
   ordinary march it still walks. *The pace is taken at 0.73 m, from memory.*
3. **Breech-loading infantry holds against cavalry even when not formed.** Infantry that is
   disordered, shaken or taken in flank tested at -3 to stand against a charge. With
   breech-loaders it now tests at -1. (Rows 6, 7.) *Guess: the size of the change. The sources
   give the direction only.*

Five checks added.

## Result, 32 battles

| | History | Before (PR 41) | Now | Against the record |
|---|---|---|---|---|
| Prussia, all losses | 9,172 | 13,572 | 13,145 | 43% over |
| Prussia, unwounded prisoners | 0 | 1,308 | 506 | |
| First Army | 5,260 | 5,153 | 5,751 | 9% over |
| 7th Division | 2,120 | 2,304 | 2,301 | 9% over |
| Second Army | 2,265 | 6,633 | 5,636 | 2.5 times |
| Elbe Army | 1,647 | 1,785 | 1,757 | 7% over |
| Austria, all losses | 42,812 | 48,762 | 52,799 | 23% over |
| Austria, unwounded prisoners | 12,879 | 11,862 | 13,654 | 6% over |
| Austria, guns lost | 187 | 168 | 183 | 2% under |
| Saxony | 1,501 | 2,797 | 2,832 | 89% over |
| Austro-Saxon losses per Prussian loss | 4.8 | 3.9 | 4.3 | 10% under |

The ratio is now within 15%. Austria's total has gone out again. Its earlier figure was held
down by two things that were wrong: a Prussian division was being knocked out of the fight in a
third of battles, and the reserve cavalry was hardly engaged (396 lost; now 2,211, with the
Prussian Cavalry Corps losing 329 where it lost nothing before).

## Seen, not changed

By corps the game now gives Austria: II Corps 13,150, IV 11,806, III 11,144, I 4,263, X 3,641,
VIII 3,421, VI 2,651. The record has I Corps at about 10,000 (earlier notes); the others were
not found. The two reserve corps lose well under what the record implies and the three corps
the Second Army met lose well over, which is also where the Second Army's own excess is.
