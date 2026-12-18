# An accurate map of the Königgrätz battlefield: sources, method, plan

18 December 2026. Chris asked for research on building an accurate map, after the calibration
thread said the relief is a hand-built placeholder. This is research and a plan. Nothing in
the game is changed. Height effects on fire are a separate piece of work and are left out.

Confidence: A = stated in the source or measured here. B = my reading. C = from memory, not
checked today.

## Summary

1. The placeholder is further from the real ground than the word "approximate" suggests.
   Villages sit a median 1.4 km from their true places, the battlefield is drawn about 16%
   too small and turned about 14 degrees, hills are too tall and far too smooth. Every
   distance-driven result of the history test (march times, ranges, who sees whom) rests on
   that. Measured below.
2. The real ground is free. The Czech Land Survey Office's laser-scanned ground model
   (DMR 5G, 2 m, error 0.18 m in the open) is open data under CC BY 4.0 and downloads from
   our build sandbox in one request. No satellite model is needed.
3. Today's ground is 1866's ground except for a short list of modern earthworks. Today's
   woods, roads, streams and villages are not 1866's and must be redrawn from period maps.
   Three period maps do nearly all of that: the 1840-41 cadastre (1:2,880), the Second
   Military Survey (1:28,800, 1851-52 here) and the Prussian General Staff's own plan of the
   battlefield (Berlin 1866).
4. Recommended: build in four stages, each usable on its own. Stage 1 (real relief, true
   village positions, units re-anchored) is fully automatic and is the big gain. Stages 2 to 4
   add modern outlines as scaffolding, then correct them to 1866, then add field cover.

![Placeholder against the real ground](../docs/images/koniggratz-placeholder-vs-real-relief.png)

## 1. How wrong the placeholder is (measured)

`tools/map_check.py` fetches the laser ground model and the survey's reference point for each
village, and compares them with `data/koniggratz.json` and `data/height.bin`. 31 of the
scenario's 37 places matched one survey point by name (A for all figures in this section).

| Measure | Placeholder | Real |
|---|---|---|
| Village positions after the best single shift | | median 1.4 km off, rms 1.6 km, worst 4.0 km (Milowitz) |
| Same, allowing a turn and a stretch as well | | real ground 1.16 times larger, turned 14.5 degrees; 1.0 km rms still left |
| Sadowa to Chlum | 3.6 km | 4.1 km |
| Chlum to Königgrätz | 7.7 km | 9.7 km |
| Nechanitz to Problus | 3.4 km | 6.0 km |
| Racitz to Chlum | 4.4 km | 5.4 km |
| Dub to Sadowa | 1.7 km | 2.2 km |
| Chlum above Sadowa | 108 m | 65 m |
| Maslowed above Benatek | 83 m | 50 m |
| Dub above Sadowa | 71 m | 33 m |
| Horenowes above Racitz | 34 m | 10 m |
| Height at the villages, placeholder minus real | | +22 m mean, 33 m rms, worst 76 m |
| Ground steeper than 3 degrees | 1.7% | 22.6% |
| Ground steeper than 5 degrees | 0.0% | 9.0% |
| Highest ground | 368 m (Chlum) | 338 m within 600 m of Chlum; 436 m on the ridge north of Milowitz and Cerekwitz |

Reading (B): the centre around Chlum, Lipa and Cistowes is close (under 300 m). The error
grows outward, so it falls on approach marches: the Elbe Army's from Nechanitz, the Second
Army's from the north, and the retreat to Königgrätz. The placeholder's hills are single
smooth domes, so it has almost no ground steep enough to slow a march or hide a battalion,
where the real field has folds everywhere. The long ridge in the north (the picture's top)
is missing altogether.

Consequence (B): results of the history test were tuned on this ground. When the real map
goes in, the test must be re-run as a new baseline before anything is tuned again.

## 2. Elevation

| Source | What it is | Accuracy | Terms | Reachable from the sandbox |
|---|---|---|---|---|
| DMR 5G, Czech Land Survey Office (ČÚZK) | Bare ground from airborne laser scanning, 2009-2013; served as a 2 m grid | 0.18 m in the open, 0.30 m under forest (A, service description) | Open data, CC BY 4.0, credit "ČÚZK" (A for the Office's spatial data in general; B that the 2023 opening covers this product by name) | Yes. One request returned the whole 28 x 24 km frame at 20 m (A) |
| DMR 4G, DMP 1G (same office) | 5 m ground grid; surface with trees and roofs | coarser | same | Yes (services listed; not fetched) |
| Copernicus GLO-30 | Radar surface model, 2011-2015, 30 m. Includes trees and buildings | under 4 m (90%) stated | Free with a credit line | Yes. Fetched and compared |
| SRTM, FABDEM and others | 30 m class | as Copernicus or worse | FABDEM is non-commercial (C) | not tried |

Measured here (A): Copernicus minus the laser ground over the frame is +2.9 m on average,
6.9 m rms, and more than +20 m over a twentieth of the area. That twentieth is woods and
villages: the radar sees treetops and roofs. For a game where a 10 m fold decides whether
guns can see, that rules it out when the laser ground is free.

**Recommendation: DMR 5G only.** Heights are in the Baltic datum used on Czech maps.

### What in today's ground is not 1866's

Laser scanning removes trees and buildings but keeps earthworks. To take out (B, list to be
completed from the survey's own layers when building):

- motorway and main-road embankments and cuttings (the D11 north of Hradec Králové and the
  D35 towards Sadová cross the field), and railways built after 1866;
- quarries, sand pits, dumps and reservoirs;
- straightened and embanked stream beds (Bistritz, Trotina, Elbe);
- the levelled site of the Königgrätz fortress, demolished from the 1880s (C).

The Land Survey Office's map database ZABAGED (open, CC BY 4.0, queryable from the sandbox)
has each of these as its own layer: roads by class, railways, quarries, dumps, water bodies.
Method: buffer those outlines, cut the ground out inside them, and fill across from the edges.
At a 25 m game grid most road earthworks nearly vanish anyway; the fill matters for the large
ones.

The scan also keeps what survives of 1866: Holas's dig at "fortified point no. 3" near Chlum
traced 781 m of trench by geophysics, and battery positions are still to be seen in places.
Those are a check on where the works in `koniggratz.json` are put.

## 3. Maps of the ground as it was

| Map | Date, scale | What it gives | Where, terms |
|---|---|---|---|
| Imperial imprints of the Stable Cadastre | 1840-41 here; 1:2,880 | Every parcel, coloured by use: arable, meadow, pasture, wood, garden, built. Every building, road, stream and pond. Holas calls it the most reliable map source for the battlefield | ČÚZK archive viewer, free to view. A scan of a sheet costs 25-60 Kč. Reproduction allowed free with credit to the Ústřední archiv zeměměřictví a katastru (A) |
| Second Military Survey | Bohemia 1842-52, this area 1851-52; 1:28,800 | Built on the cadastre, so positions are sound; adds relief by hachures, road classes, woods as the army saw them. Fifteen years before the battle | Viewers at oldmaps.geolab.cz and Arcanum/Mapire; originals in the Austrian State Archives. View only; both refuse our sandbox (A), a person's browser works |
| "Plan des Schlachtfeldes von Königgrätz", in four quarters | Berlin 1866 | The Prussian General Staff's plan of the field, made that year: the closest map in date. The sister plan of Gitschin is 1:25,000; this one's scale is not in the catalogue (B: the same) | Leibniz-Institut für Länderkunde, Leipzig, through the Deutsche Digitale Bibliothek. The scans are CC BY-NC-SA 4.0 |
| "Das Schlachtfeld von Königgrätz" | 186?, 1:28,800, copperplate | An Austrian-scale plan of the field | Hungarian Military History Institute map room (Hungaricana). Viewing free; publishing needs permission |
| Lettow-Vorbeck's plan | Berlin 1896-1902, 1:25,000 | Positions and movements of both armies on a clean base | same collection |
| Third Military Survey, sections | 1869-85, 1:25,000 | First state survey after the battle; better relief; shows what changed soon after | ČÚZK archive viewer, same terms as the cadastre |
| Plan 1 in the history of the 3rd Magdeburg Infantry, No. 66 | regimental history | The Swiepwald stand by stand, with kinds and ages of trees (used by Holas) | not yet found online (B) |
| Austrian staff history, vol. 3, plans | Vienna 1868 | Austrian positions by hour | Text volume digitised in Munich (no copyright, non-commercial use). Whether its folded plans were scanned is not confirmed |

Not useful: the First Military Survey (18th century) is 176-336 m out after fitting in the two
Czech test areas published; small encyclopaedia maps (the Meyers plan on Wikimedia is 729
pixels wide).

How good the old maps are (A, Czech studies): the Second Survey took its ground plan from the
cadastre and its triangulation and is "relatively accurate"; no figure in metres was found for
Bohemia. So the fit must be checked here: each sheet is pinned to today's ground by points
that have not moved (church towers, crossroads in village centres, parish boundary stones,
parcel corners still in today's cadastre), and the leftover error at spare points is recorded
with the sheet. That number is the honest accuracy of every outline traced from it.

On rights (B, not legal advice): the 1840-1866 maps are long out of copyright; the terms above
attach to the scans. The plan is to commit no scans, only what we trace from them, with the
source and sheet named for every feature. That keeps the repository CC BY 4.0. It is also why
ZABAGED is preferred to OpenStreetMap for modern outlines: OpenStreetMap's licence would bind
the traced data to share-alike terms, and its query servers are not reachable from the sandbox.

## 4. What changed, layer by layer

| Layer | Today's data as a start | What 1866 needs | Evidence so far |
|---|---|---|---|
| Relief | DMR 5G | modern earthworks out (section 2) | measured |
| Streams, wet ground | ZABAGED water lines | old meanders of the Bistritz and Trotina, mill ponds, the wet meadows along them | cadastre shows meadow parcels and ponds (A); regulation since is B |
| Woods | ZABAGED forest (1,140 pieces in the frame) | outlines of 1866 and what stood inside | Swiepwald: 107.4 ha today, about 7 ha different in 1866. Inside it in 1866: tall conifers about 30%, oak and fir about 23%, a felled clearing with stacked wood about 14.5%, young broadleaf about 11%, mixed about 11%, alder thicket about 3%. Meadows on its north and west, fruit trees on its north and east edges (A, Holas 2023) |
| Villages | ZABAGED buildings | 1866 footprints, far smaller; churches, walled yards, orchards round them | cadastre shows every building (A) |
| Roads | ZABAGED roads | the 1866 net by class: the Königgrätz-Jičín high road, metalled roads (Chlum to Maslowed was one), field tracks, sunken lanes | Second Survey classes roads (A); Holas for Chlum-Maslowed (A) |
| Field cover | none | arable (standing corn on 3 July), meadow, pasture, orchard | cadastre gives use by parcel for 1840 (A); that it held to 1866 is B, to be checked against the 1866 plan. Replaces the single `standing_corn: true` switch |
| Works | none | the batteries and trenches of 2 July | staff histories, Holas, and their traces in the laser ground |

The Swiepwald figures matter beyond the map: a wood that is one seventh open clearing and one
tenth thicket is not one uniform block for sight and movement. That is for a later rules
thread; the map should simply carry the stands.

## 5. Turning it into game data

Today: `data/height.bin` is 281 x 241 heights at 100 m; woods are five ellipses and villages
37 points in `koniggratz.json`; roads and streams are drawn on `assets/topo.png` and have no
effect; all of it is in kilometres from a south-west corner that corresponds to no real place.

Proposed (B):

- **A real frame.** State in the scenario's `map` block the projection (UTM zone 33N,
  EPSG:32633) and the real coordinates of the south-west corner. First guess E 536,400,
  N 5,558,000 for the same 28 x 24 km: it holds Milowitz, Cerekwitz, Racitz, Nechanitz and
  the fortress (see the picture). Game coordinates stay "km east and north of the corner", so
  the engine does not change, and any real-world position converts by subtraction.
- **Height grid at 25 m.** Measured against the 20 m ground: a 100 m grid loses 1.9 m rms and
  7.3 m at the worst hundredth, enough to erase the folds men sheltered in; a 40 m grid loses
  0.6 m and 2.3 m. At 25 m the file is 1,121 x 961 samples, 4.3 MB. `terrain.gd` reads the
  cell size from the scenario already; the drawn mesh can use every other sample if a million
  vertices is too heavy.
- **A ground-cover grid** on the same cells, one byte each: open arable, meadow, wet meadow,
  pasture, orchard or garden, wood (by stand type), village, water. `combat.gd` then looks up
  a cell where it now tests five ellipses.
- **Lines and outlines** in a data file: roads with class, streams with width, village and
  wood outlines with names. Each feature carries its source sheet and a confidence letter.
- **`topo.png` drawn from those same files** by `tools/make_map.py`, so what the player sees
  is what the rules use.
- **Units re-anchored.** Deployment anchors in `tools/make_scenario.py` and the scripted
  objectives name places; they move with the places. Positions given as bare coordinates need
  converting by hand, checked against the staff plans.

## 6. Recommended plan

| Stage | What | Needs | Result |
|---|---|---|---|
| 1 | Real frame, DMR 5G at 25 m, true village positions, units re-anchored, history test re-run as the new baseline | nothing but the sandbox | true distances, heights and slopes. The largest single gain |
| 2 | Modern earthworks filled; today's streams, woods and village outlines brought in from ZABAGED, each marked "modern, not checked for 1866" | sandbox | woods and villages with real shapes in place of ellipses and points |
| 3 | 1866 corrections traced from the 1866 Prussian plan, the Second Survey and the cadastre: wood edges, village footprints, roads by class, old stream courses | someone to view and save about a dozen map scans the sandbox cannot reach | the 1866 field, with a measured fit error per sheet |
| 4 | Field cover by parcel, Swiepwald stands, works; then the rules that use them (road and marsh effects on marching are not built) | stage 3; rules threads | cover and going that vary across the field |

Stage 1 should be its own pull request because it moves every unit and resets the history
test. Stages 2 to 4 change little that the test depends on until rules use them.

Open points for Chris:

1. Whether to start stage 1 now. It will shift the history test's numbers.
2. Stage 3 needs map images. View-and-trace keeps to "free sources only"; buying cadastre
   scans (25-60 Kč a sheet) would be easier and is not free.
3. Whether 28 x 24 km is still the right extent once the frame is real.

## Stage 1 as built (18 December 2026)

Chris asked for stage 1 the same day. What was done:

- Frame: UTM zone 33N, south-west corner E 536,000, N 5,559,500, 28 x 24 km (moved from the
  first guess above so that the armies' starting places fit). Recorded in the scenario's
  `map` block and in `tools/map_frame.py`.
- `tools/make_map.py` now fetches DMR 5G at 25 m for `data/height.bin` (1,121 x 961 samples)
  and draws `assets/topo.png` from the same ground. The drawn surface uses every other sample;
  the rules use them all.
- The 37 villages stand at the survey's reference points. The Swiepwald, Holawald, the wood
  east of Sadowa and the Briza wood are ellipses with the place, area and proportions of
  today's forest outlines (the Swiepwald 105 ha, against 198 ha on the old map). The Prim
  wood was not identified and only moved with its villages. The Bistritz, Trotina and Elbe
  follow today's courses. Roads are still straight lines between villages.
- Everything sited relative to villages (deployment anchors, placed brigades, works,
  headquarters, the history test's objectives) was moved by `tools/migrate_to_real_map.py`:
  each point is shifted by the shift of the villages near it, weighted by the inverse square
  of distance, so it keeps its compass offset from them; facings are turned to keep pointing
  at the same ground. One anchor was set by hand (the 7th Division, north of Benatek facing
  the wood).
- Not done, as planned for later stages: modern earthworks are still in the ground; nothing
  was checked against 1866 maps; march start times in the history test were not re-timed.
- All checks pass. New baseline of the history test, 32 battles:
  `tests/history/koniggratz_1866_real_ground.md`. Prussia 8,471 (was 11,538; record 9,172),
  Austria 41,966 (was 49,932; record 42,812), Saxony 496 (was 1,967; record 1,501). The
  totals are near the record by the accident of two errors pulling opposite ways, not by
  calibration: the southern wing now fights far too little and the centre and right carry
  the day's losses.

## Sources

- ČÚZK elevation services, incl. DMR 5G description and accuracy: https://ags.cuzk.cz/arcgis2/rest/services/dmr5g/ImageServer
- ČÚZK open data, CC BY 4.0, from 1 July 2023: https://www.cuzk.gov.cz/Uvod/Produkty-a-sluzby/Otevrena-data/Otevrena-data-zakladni-informace.aspx
- ČÚZK download service record for DMR 5G: https://geoportal.gov.cz/php/micka/record/basic/CZ-CUZK-ATOM-DMR5G-ETRS89?dlang=eng
- ZABAGED map database service: https://ags.cuzk.cz/arcgis/rest/services/ZABAGED_POLOHOPIS/MapServer
- ČÚZK archive viewer (cadastre imprints, Third Survey): https://ags.cuzk.gov.cz/archiv/ ; prices and reuse: https://www.cuzk.gov.cz/Urady/Zememericky-urad/Dalsi-informace/UAZK/Cenik-UAZK.aspx
- Copernicus DEM: https://dataspace.copernicus.eu/explore-data/data-collections/copernicus-contributing-missions/collections-description/COP-DEM
- M. Holas, "Austro-Prussian War of 1866, Landscape Archaeology of the Battlefield of Sadowa-Königgrätz", Archaeologia Polona 61 (2023), 7-29: https://journals.iaepan.pl/apolona/article/download/3177/3425/22778
- V. Kessler and J. Šrámek, on the battlefield's cemeteries and its change since: https://dspace.cuni.cz/bitstream/20.500.11956/212135/1/Vojtech_Kessler_9-33.pdf
- D. Mach, bachelor thesis, historical atlas of the battle (Charles University 2019): https://dspace.cuni.cz/handle/20.500.11956/106694
- Plan des Schlachtfeldes von Königgrätz, quarters (IfL Leipzig): https://www.deutsche-digitale-bibliothek.de/item/PD3S5EEY7JZDK3IWUSMW2TXGMSLRIKKG and https://www.deutsche-digitale-bibliothek.de/item/LAL7ML3G5XWZF7OWHZVDMNRCUD3UNJQO
- Plan des Schlachtfeldes von Gitschin, 1:25,000 (Bundesarchiv): https://www.deutsche-digitale-bibliothek.de/item/OJFHQKR27PK2QMFDNOAEMSKXT5LFZK3R
- Das Schlachtfeld von Königgrätz, 1:28,800: https://maps.hungaricana.hu/en/HTITerkeptar/25914 ; Lettow-Vorbeck plan: https://maps.hungaricana.hu/en/HTITerkeptar/25917
- Second Military Survey sheet near Cerekwitz (index entry): https://wustl.oldmapsonline.org/en/Bříšťany
- Österreichs Kämpfe im Jahre 1866, vol. 3 (Munich copy): https://www.deutsche-digitale-bibliothek.de/item/UZEGNHDMCL6QJQDJC2UDY7AOKE5THDOI
- Accuracy of the old surveys: https://www.gim-international.com/content/article/positional-accuracy-of-old-maps ; Vichrová and Čada 2011: https://ojs.cvut.cz/ojs/index.php/gi/article/view/gi.6.43/2532
