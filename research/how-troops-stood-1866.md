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

One figure still stands for 15 foot or 8 horse, four times life size.

- **Prussian and Saxon battalion in the first line:** an open chain of skirmishers along the
  front (one sixth of the men), a company column behind each flank (one third), and the
  half-battalion behind the centre (one half).
- **Prussian and Saxon battalion in the second line:** one column on the centre.
- **Austrian battalion in the first line:** three division masses side by side. **Second
  line:** one battalion mass. **Jäger battalion in front:** an open chain across most of the
  brigade's front with three small supports behind it.
- **Cavalry:** squadrons side by side in two ranks with intervals; one behind another on a
  narrow front.
- **Guns:** in line by battery with a gap between batteries.
- **On the march** (a body narrower than it is deep): a route column, battalion after
  battalion.
- **Disordered** bodies stand ragged; **broken or retreating** bodies scatter.

## Guesses and gaps, plainly

1. **Depth is squeezed.** The regulation has about 300 m from the skirmish chain to the main
   line and more to the second line. The figures stand inside the unit's footprint in the
   rules (a Prussian battalion 126 m deep, lines 190 m apart), so the chain is closer to its
   supports than it was. Widening it means changing footprints, which the rules read.
2. **The same shape is drawn whatever the unit is doing.** A battalion defending a village, in
   a wood, or standing in reserve at 08:00 is drawn as if deployed to fight in the open. The
   rules know formations (company columns, battalion columns, division masses, line) but do
   not yet tell the picture which one a body is in at a given minute.
3. **Saxons are drawn as Prussians.** The rules rate them as fighting in battalion columns;
   their 1866 regulation was not read.
4. **Austrian second line in battalion masses** is taken from the secondary study, not the
   regulation.
5. **The Prussian regulation was read in its 1876 printing** in rough Fraktur OCR; the 1847
   text was still in force in 1866 (Boguslawski), but the distances should be checked against
   an 1860s printing.
6. **Who stood in which line** comes from the scenario's standard brigade pattern
   (`tools/make_scenario.py`, `brigade_layout`), not from each brigade's record on the day.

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
