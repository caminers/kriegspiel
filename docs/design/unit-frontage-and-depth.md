# Unit frontage and depth, 1864 to 1871

Dec 12, 2026 · Chris

## Summary

The short answer: an infantryman in close order takes about **0.65 m of frontage**, and each rank about **1 m of depth**. A cavalry horse takes about **1 m of frontage and 2.4 m of length**. A field gun in action needs about **15 m of frontage**, with its limber and team in a band about **20 m deep** behind it. So a 1,000-man battalion in line is about **220 m wide but only 4 to 5 m deep**, a squadron about **70 m wide**, and a 6-gun battery about **80 m wide and 25 m deep**.

All values are recorded in the workbook `data/unit-stats-1866-1870-v0.4.xlsx`, Spacing tab, with sources S25 to S33. Confidence: **Sourced** (read in a source this session), **Recalled** (from memory, unchecked), **Derived** (calculated), **Guess** (design value).

## Per man, horse and gun (engine constants)

| Item | Game value | Range | Confidence | Source |
| --- | --- | --- | --- | --- |
| Prussian pace (Schritt), 1857 to 1871 | 0.753 m |  | Sourced | S25 |
| Austrian and French pace | 0.75 m |  | Sourced | S26 |
| Infantry width per file | 0.65 m | 0.55 to 0.70 | Derived | S29, S33 |
| Infantry depth per rank | 1.0 m | 0.8 to 1.2 | Derived | S33 |
| File closers behind rear rank | 2 m | 1.5 to 2.3 | Recalled |  |
| Battalion line total depth | 4.5 m | 3 to 5 | Sourced | S29 |
| Cavalry width per horse | 0.95 m | 0.9 to 1.0 | Sourced | S27, S30 |
| Horse length | 2.4 m | 2.25 to 2.5 | Sourced | S27 |
| Gap between cavalry ranks | 1.5 m |  | Sourced | S27 |
| Interval between squadrons | 12 m | 9 to 15 | Recalled |  |
| Interval between guns in action | 15 m | 13 to 18 | Sourced | S30, S31 |
| Limber behind gun trail | 5.5 m | 5 to 20 | Sourced | S31, S32 |
| Limber with 6-horse team, length | 13 m | 12 to 15 | Recalled |  |
| First-line ammunition wagons behind guns | 40 m | 30 to 300 | Recalled |  |

## Infantry formations (frontage x depth, metres)

| Army | Unit | Formation | Frontage | Depth | Confidence |
| --- | --- | --- | --- | --- | --- |
| Prussia | Battalion (1,000) | Line, 3 ranks | 190 to 230 | 5 | Derived |
| Prussia | Company (250) | Company column | 25 to 30 | 12 to 15 | Derived |
| Prussia | Battalion | Line of company columns | 150 to 300 | 120 to 200 | Derived |
| Prussia | Battalion | Attack column (Kolonne nach der Mitte) | 45 to 56 | 25 to 35 | Derived |
| Prussia | Skirmishers 1866 | Open order | 1.5 to 3 per man |  | Recalled |
| Prussia | Firing line 1870 | Open order | 1 to 1.5 per man |  | Recalled |
| Prussia | Supports | Behind skirmish line |  | about 113 (150 paces) | Sourced |
| Prussia | Brigade | Distance between first and second line |  | 110 to 300 | Recalled |
| Austria | Battalion (1,018) | Line, 2 ranks | 300 to 350 | 4 | Derived |
| Austria | Division (2 companies) | Division mass | 28 to 32 | 15 to 20 | Derived |
| Austria | Battalion | Line of division masses | 150 to 180 | 20 | Guess |
| Austria | Battalion | Battalion mass | 35 to 40 | 40 | Guess |
| Saxony | Battalion (about 860) | All | as Prussia, scaled |  | Guess |
| France | Battalion (about 700) | Line, 2 ranks | 220 to 250 | 4 | Derived |
| France | Battalion | Column of divisions | 80 to 90 | 25 | Derived |
| Denmark | Battalion (800) | Line, 2 ranks | 250 to 270 | 4 | Derived |
| Denmark | Company (200) | Company column, 4 sections of 25 files, 8 ranks deep | 16 to 17 | 12 to 18 | Derived |
| Denmark | Battalion (800) | Battalion column of 4 company columns | 80 closed up, to 260 at deploying intervals | 15 | Guess |

## Cavalry and artillery

| Army | Unit | Formation | Frontage | Depth | Confidence |
| --- | --- | --- | --- | --- | --- |
| All | Squadron (150) | Line, 2 ranks | 60 to 75 | 6 to 10 | Sourced |
| All | Squadron | Column of Züge | 15 to 20 | 60 | Sourced |
| Prussia, Saxony, France | Regiment (4 to 5 squadrons) | Line | 300 to 400 | 8 | Derived |
| Austria | Regiment (6 squadrons) | Line | about 420 | 8 | Sourced |
| All | Regiment | Column of squadrons | 70 | 60 to 300 | Derived |
| Prussia, Saxony, France | Battery (6 guns) | In action, guns and limbers | 75 to 100 | 20 to 25 | Derived |
| Denmark | Battery (8 guns) | In action, guns and limbers | 105 to 125 | 20 to 25 | Derived |
| Denmark | Squadron (90 to 115) | Line, 2 ranks | 43 to 55 | 8 | Derived |
| Austria | Battery (8 guns) | In action, guns and limbers | 105 to 150 | 20 to 25 | Derived |
| All | Battery | Including first-line wagons |  | 40 to 60 | Derived |
| All | Battery (6 guns) | Column of route |  | 200 to 300 long | Derived |

## What this means for the map

At 1 map unit = 100 m, frontages show well (a battalion line is 2.2 units wide), but true depths are tiny (a line is 0.045 units deep), too thin to see or click. The proposal is to compute combat and movement on the true footprint and draw each counter with a minimum visible depth, for example 25 m, shown as a display floor. The elastic counter can then switch between true values for each formation from this table.

The prototype's current footprints are close for batteries and cavalry. Its battalion footprints (Prussia 250 x 200 m, Austria 170 x 40 m) match the combat formations here (line of company columns, line of division masses).

## Gaps and how sure this is

- The per-man and cavalry figures agree across several independent sources, so I treat them as solid.
- The Prussian 1847 drill book (1876 printing, S28) is online, but its OCR could only be read in part. It confirmed the 150-pace support distance but not the regulation file width or company column distances. Balck's *Tactics* (1911) has a table of front per file for every army but could not be read past its introduction here. Both are the best next checks.
- Danish 1864 formations follow the 1863 Danish drill regulations as described in [S46, Krigsvidenskab.dk](https://krigsvidenskab.dk/emne/omkring-eksercerreglementet-af-1863-en-efterrationalisering): a company of 200 in four sections, each 25 files in two ranks, and a battalion of four companies. Batteries had 8 guns. The Danish regulation file width, pace length and the intervals between sections and companies were not found, so those use the general constants. Saxon formations are still assumptions. The Danish rows are in workbook v0.5.
- Sources: [S25 Schritt](<https://de.wikipedia.org/wiki/Schritt_(Einheit)>), [S26 pace lengths](https://www.miniatures.de/pace.html), [S27 Austrian cavalry formations](https://www.cavallerie.at/exkurs-zum-verst%C3%A4ndnis-der-kavallerie/klassische-formationen-und-ver%C3%A4nderung-der-taktik/), [S28 Prussian Exerzier-Reglement](https://archive.org/details/exerzierregleme02kriegoog), [S29 Reisswitz 1824 blocks](https://kriegsspielorg.wordpress.com/articles-2/equipment-for-kriegsspiel/), [S30 Reisswitz tables](https://github.com/exterkamp/kriegsspiel/pull/93), [S31 NPS artillery manual](https://www.nps.gov/gett/getinvolved/upload/19th-Century-Artillery-Manual-v2.pdf), [S32 Limbers and caissons](https://en.wikipedia.org/wiki/Limbers_and_caissons), [S33 TMP frontage thread](http://theminiaturespage.com/boards/msg.mv?id=469336&page=2).
