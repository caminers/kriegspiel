# How troops stood on the field in 1866, and the smallest body worth drawing

Written 19 December 2026. The 3D view drew each brigade's battalions as plain blocks of men.
This note sets out how a division, brigade, regiment and battalion were really formed in 1866,
answers which body is the smallest the game should draw, and records what was built from it
in `scripts/troops.gd`. It changes the picture only. No rule reads it.

## The short answer

- **Smallest counter and smallest body in the rules: the battalion, battery and cavalry
  regiment.** Unchanged. The brigade stays the smallest body the player commands.
- **Smallest body drawn as figures: the company column for Prussians and Saxons (about 250
  men), the division mass for Austrians (two companies, about 300 men), the squadron for
  cavalry (about 150 horses), the single gun for artillery, standing by battery.**
- Regiments are not worth drawing as a body of their own. In 1866 a regiment was an
  administrative and command link; on the field its three battalions stood as battalions,
  very often in different lines of the brigade.
- Below the company column the period sources describe sections (Züge) and skirmish groups.
  These are drawn only as the open chain of skirmishers in front, not as separate bodies.

## What the sources say

### Prussian infantry

| Level | How it stood | Source |
|---|---|---|
| Company | Three ranks on parade. In action the third rank of each company forms a third, two-rank section (the Schützenzug) that goes forward as skirmishers. | Hozier, *The Seven Weeks' War* (1867), p. 124: "in action the third rank men of the whole battalion act as skirmishers, or three of each company form a third two-rank deep division of the company." |
| Battalion | The usual fighting shape was the two flank companies pushed out as company columns with their skirmishers in front, and the two centre companies kept together behind as a half-battalion. The half-battalion is the body the Staff History names again and again. | Boguslawski, *Tactical Deductions from the War of 1870-71* (tr. Graham, 1872): the regulation form was "skirmishers with their supports, as the first line, with half battalions in rear". Prussian Staff History (*The Campaign of 1866 in Germany*, 1872 translation): "Three Prussian battalions (six half-battalions)"; half-battalions named by their leaders throughout the Nachod and Königgrätz chapters. |
| Brigade (6 battalions) | Two lines (Treffen). The first line in company columns side by side with skirmishers out, the second in battalion columns on the centre. Battalions stood with deploying intervals when they were to fight. | Boguslawski: the first line of a brigade "was almost always formed of company-columns side by side, rarely of two companies thrown forward, followed by the other half-battalion". Staff History: Zastrow's brigades "were formed in two lines southward of Nedelist"; Obernitz "halted for his battalions to take deploying intervals". Prussian *Exerzir-Reglement für die Infanterie* (1847 text, read in the 1876 printing): brigade with company columns in the Vortreffen, half-battalions in the first Treffen, two battalions in the second. |
| Distances | Skirmish line about 150 paces ahead of its supports, supports 100 ahead of the Vortreffen, Vortreffen 150 ahead of the main line: about 400 paces (300 m) from skirmishers to main line. Lines 400 paces apart in war, 150 on the drill ground. Battalion intervals 20 paces at the rendezvous. | *Exerzir-Reglement*, as above. |
| Division | Two brigades, as a rule one behind the other or side by side by the ground, with the divisional cavalry regiment and four batteries. Never one body: the game already holds a division as its brigades, guns and horse. | Staff History, order of battle and the attacks of the 7th, 8th and 1st Guard Divisions. |

### Austrian infantry

| Level | How it stood | Source |
|---|---|---|
| Battalion (6 companies) | Three "divisions" of two companies. The fighting shape was the division mass, a closed column about 25 m wide and 22 m deep, three to a battalion in line with intervals; or the whole battalion in one mass, about 50 by 40 m. Line was largely given up after 1859. | Secondary: a modern study of the 1862 regulation (Paper Soldiers Journal). The Austrian *Exercir-Reglement* of 1862 itself was not found readable. |
| Brigade (7 battalions) | Two lines of three battalions, with the Jäger battalion thrown out in front or to a flank as the skirmish screen. | Staff History: Fleischhacker's brigade "formed in two lines and advanced on Cistowes, but detached the 13th Rifle Battalion into the wood on the right". |

### Cavalry and guns

| Arm | How it stood | Source |
|---|---|---|
| Cavalry regiment | Four squadrons (Austrian five or six), each in two ranks; in line with intervals, or in "line of columns" of squadrons or divisions with deploying intervals, or squadrons one behind another on the road. | Hozier p. 124: "the formation is always in double rank". Staff History, cavalry fight at Stresetitz. |
| Battery | Six guns Prussian, eight Austrian, in one line about 20 paces apart, batteries side by side with a gap. | Workbook, sheet "Formations" (from the frontage research, `unit-spacing`). |

## What is drawn now

One figure still stands for 15 foot or 8 horse, four times life size. Foot is drawn by what it
is doing (`_doing()` in `scripts/troops.gd`), read from what the rules already know:

| Doing | When | How it stands | Evidence |
|---|---|---|---|
| Column | No formed enemy within 900 m, not fired on; marching or waiting | Every battalion closed up: Prussian column on the centre, Austrian battalion mass. A body narrower than deep is a column of route. | Regulation rendezvous and march formations. |
| Fight | A formed enemy within 900 m, or firing, fired on, halted by the enemy or hand to hand | Prussian and Saxon first line at the regulation's distances from the chain back: skirmish chain at the unit's front edge (one ninth of the men), supports 113 m behind (one eighteenth), a company column on each flank at 188 m (one third), the half-battalion at 301 m (one half). Second line in columns on the centre at 602 m. Austrians: Jäger chain and supports, three division masses a battalion, second line in battalion masses. | *Exerzir-Reglement*; Boguslawski; Staff History (above). |
| Village | Halted with its centre in a village | The men the village can hold (the rules' figure): eight thirteenths round the edge facing the front, the rest in three supports among the houses. Men it cannot hold wait in columns behind it. | Problus: 8 companies of the garrison's 13 on the edge (`village-fighting-problus-nieder-prim-1866.md`). |
| Wood | Halted in a wood with the enemy near | Just over half each first-line battalion along its front in a dense chain, the rest in two supports 70 m behind; second line in columns. | Six cases in `wood-edges-1866.md`. |
| Works | Halted in field works that cover it | First-line battalions two deep along the parapet; second line in columns. | The rules count all the men a work holds as firing. |

Cavalry stands by squadron in two ranks with intervals, or one squadron behind another on a
narrow front. Guns stand in line by battery. Disordered bodies stand ragged; broken or
retreating bodies scatter.

## Guesses and gaps, plainly

1. **The picture now runs out behind the unit's footprint.** The regulation's depth (300 m
   from chain to main line, 600 m to the second line) is drawn in full, measured back from the
   unit's front edge, which is where the rules measure the fight from. The footprint the rules
   use is shallower (a Prussian brigade about 320 m), so the main and second lines are drawn
   behind it and can stand over whatever is next in rear. The rules have not changed: making
   the footprint itself deeper would move the calibrated results.
2. **When foot shakes out is a guess.** 900 m comes from one worked example in Boguslawski
   (the enemy "deploys at from 1,000 to 1,200 paces"), not from a count of cases in 1866.
3. **Austrian distances are not from a regulation.** The Jäger chain, first and second lines
   stand at the scenario's distances (113 m and 190 m), because the 1862 *Exercir-Reglement*
   was not found readable. The division and battalion masses come from a secondary study.
4. **Saxons are drawn as Prussians.** The rules rate them as fighting in battalion columns;
   their 1866 regulation was not read.
5. **Where the edge of a wood or a work runs is not known to the picture.** The chain is
   drawn along the unit's own front, and a village garrison round a circle of the village's
   size in the rules, not along real walls and gardens.
6. **A unit is in a village or wood when its centre is,** as in the rules, so a brigade
   astride a village edge is drawn all in or all out.
7. **The Prussian regulation was read in its 1876 printing** in rough Fraktur OCR; the 1847
   text was still in force in 1866 (Boguslawski), but the distances should be checked against
   an 1860s printing.
8. **Who stood in which line** comes from the scenario's standard brigade pattern
   (`tools/make_scenario.py`, `brigade_layout`), not from each brigade's record on the day.
9. Cavalry and guns do not yet change shape on the march (guns limbered, cavalry in column of
   squadrons) unless their footprint is narrow.

## Sources

- Prussian General Staff, *The Campaign of 1866 in Germany*, tr. von Wright and Hozier
  (London 1872). archive.org `campaigningerma00abthgoog`.
- H. M. Hozier, *The Seven Weeks' War* (London 1867), vol. I, p. 124.
- A. von Boguslawski, *Tactical Deductions from the War of 1870-71*, tr. Lumley Graham
  (London 1872).
- *Exerzir-Reglement für die Infanterie der Königlich Preussischen Armee* (1847, printing of
  1876). archive.org `exerzierregleme02kriegoog`.
- W. Balck, *Tactics*, vol. I (tr. Krueger, 1911), for later practice only.
- Paper Soldiers Journal, notes on Austrian infantry formations of 1866 (secondary, web).
