# Kriegspiel combat rules v0.1

Dec 8, 2026 · Chris

## Purpose and design principles

Combat is resolved by the computer umpire in pulses of 2 to 5 minutes, from simple published formulas and visible dice, so the player can predict outcomes and learn why the needle gun beat the bayonet. Every number in this v0.1 is a first guess for testing unless marked otherwise.

- **Scale.** Map units are battalions, batteries and cavalry regiments; brigades are the smallest commanded unit. Combat happens between map units; brigades decide who fights.
- **Physical first.** Fire depends on how many men can actually shoot (frontage and formation), range, rate of fire and how dense the target is. The elastic counters already carry frontage and depth, so the rules use them directly.
- **Mêlée is mostly a morale contest.** In 1866 and 1870 one side usually broke before bayonets crossed. Assaults are decided by fire on the approach and a closing test; true hand-to-hand is the rarer outcome.
- **Transparent luck.** Reisswitz-style dice: before an assault the player gets a staff estimate of the likely outcome, the full dice tables are in the manual, and a fixed seed means reloading never changes a result.
- **Teaching through reports.** Every combat result produces a short report that names the causes (range, formation, cover, rating), so a lost attack explains itself.
- **Data driven.** All ratings come from the unit stats workbook (Game ratings, Formations, Small arms, Artillery tabs), so balancing is a spreadsheet job, not a code change.

## Core mechanics: dice, seed, tick order and unit state

All combat uses six-sided dice with printed faces, rolled from one fixed scenario seed, and is resolved in the same order every minute.

### Reisswitz-style dice

Reisswitz's 1824 Kriegspiel used special dice whose faces showed results rather than numbers, with a different die for each range or each force ratio (recalled, to be checked against the Leeson translation). We copy the idea:

- **Fire die**: faces ×0.25, ×0.5, ×1, ×1, ×1.5, ×2 (average ×1.04). Multiplies a fire result.
- **Odds dice**: one die per force ratio band for mêlée, each face a named result (see Mêlée). The player does not see the die before an assault, only a staff estimate (see Mêlée).
- **Morale test**: two ordinary dice (2d6) against a target number, so ratings 1 to 10 give a smooth spread from 3% to 100% pass.

### Fixed seed

- Each battle has one seed, stored in the scenario and the save file.
- Each roll is drawn from a hash of (seed, tick, unit id, roll type), not from a running sequence. Results do not depend on the order the code checks units, which keeps multiplayer clients and replays identical.
- Reloading a save replays the same luck, so there is no save-scumming. A "new luck" option changes the seed for a fresh replay.

### Order of a combat pulse

Movement and orders run every minute. Combat resolves in pulses of 2 to 5 minutes (3 by default), using the per-minute rates in this doc multiplied by the pulse length. Longer pulses play faster; shorter ones give finer control in close fights.

1. Movement and formation changes complete (from the orders system).
2. All fire is calculated at once from start-of-pulse positions, so both sides shoot simultaneously.
3. Casualties are applied.
4. Morale tests for units that crossed a trigger.
5. Assaults: closing tests, then mêlée for units that made contact.
6. Routs, retreats and pursuit move.
7. Rally and reform attempts.
8. Reports go up the chain (delayed by the orders system's courier rules).

### Unit state carried by every map unit

| Field | Values | Notes |
| --- | --- | --- |
| Strength | men or guns now, and at start | Drives firers and mêlée weight |
| Formation | from the Formations tab | Sets frontage, depth, fire fraction, target density |
| Order | Formed, Disordered | Disorder is a formation problem, not fear |
| Morale state | Steady, Shaken, Retreating, Routed | Fear and will to fight |
| Ammunition | Full, Low, Out | Logistics hook |
| Fatigue | Fresh, Tired, Exhausted | Cavalry also Blown after a charge |
| Losses this battle | killed and wounded, missing, prisoners | Split kept for campaign mode |

## Small arms fire

A firing battalion inflicts casualties per minute equal to firers in hundreds × Fire rating × range factor × target density × cover × firer state × fire die. With the v0.3 ratings this gives a Prussian battalion about 7 times the Austrian fire at 200 m, which sits near the 1866 infantry loss ratios (recalled, needs checking).

```latex
\text{Casualties per minute} = \frac{\text{Strength} \times \text{Fire fraction}}{100} \times \text{Fire} \times R \times D \times C \times S \times \text{die}
```

### Firers come from the formation

The elastic counter's frontage decides how many men can shoot. Each formation in the Formations tab gets two new numbers: the fire fraction (share of men able to fire) and target density (how easy it is to hit). \[GUESS\] on every value.

A brigade counts as a march column (5% of its men fire, and it is a denser target) only when it is less than half as wide as it is deep. Until 25 Dec 2026 anything narrower than it was deep counted, and that caught the four Saxon brigades, which stand 420 m wide and 429 m deep when formed to fight.

| Formation | Fire fraction | Density as small arms target | Density as artillery target | Mêlée modifier |
| --- | --- | --- | --- | --- |
| Line, 2 or 3 ranks | 0.9 | 1.0 | 0.6 | 0 |
| Prussian line of company columns with skirmishers | 0.35 | 0.8 | 0.8 | 0 |
| Skirmish line alone | 1.0 | 0.4 | 0.3 | −3 |
| Austrian line of division masses | 0.2 | 1.3 | 1.3 | +1 attacking |
| Attack column, battalion mass | 0.1 | 1.5 | 1.5 | +1 attacking |
| Square or rallying square | 0.25 | 1.5 | 2.0 | +3 against cavalry |
| March column, limbered battery | 0.05 | 1.5 | 2.0 | −3 |
| Cavalry in line | 0 | 1.2 | 1.0 | charge rules |
| Cavalry in column | 0 | 1.5 | 1.5 | charge rules |

### Range factor R

Ranges come from each unit's Effective and Long fire range in the Game ratings tab (Dreyse 250 m and 600 m, Lorenz 300 m and 650 m, Chassepot 500 m and 1,200 m).

| Band | Distance | R |
| --- | --- | --- |
| Close | up to 100 m | 1.5 |
| Effective | 100 m to Effective range | 1.0 |
| Long | Effective to Long range | 0.3 |
| Beyond | past Long range | no fire |

The Lorenz's extra 50 m matters: between 250 m and 300 m Austrians fire at full effect while Prussians are at 0.3. The Chassepot's 500 m effective range is what made 1870 attacks so costly for the Germans.

### Cover C and firer state S

| Target cover | C | Firer state | S |
| --- | --- | --- | --- |
| Open ground, standing | 1.0 | Formed and Steady | 1.0 |
| Lying down (breech-loaders only, they can reload prone) | 0.6 | Moved this tick | 0.5 |
| Woods, orchards, standing crops | 0.6 | Shaken | 0.75 |
| Village buildings, walls | 0.4 | Disordered | 0.5 |
| Shelter trench or field works | 0.3 | Low ammunition | 0.5 |
| Out of sight (reverse slope, dead ground) | no fire | Rain, mist or heavy smoke | 0.75 |

Muzzle-loaders such as the Lorenz cannot lie down and fire, so Austrians who go to ground stop shooting. That is a real 1866 difference the game should teach.

### Worked example at 200 m

A Prussian line battalion (1,000 men, Fire 8, line of company columns) and an Austrian line battalion (1,000 men, Fire 3, line of division masses) exchange fire in the open for one minute. Fire die shows ×1 for both.

| Firer | Firers | Fire | R | D | C | Casualties per minute |
| --- | --- | --- | --- | --- | --- | --- |
| Prussian | 350 | 8 | 1.0 | 1.3 | 1.0 | 36 |
| Austrian | 200 | 3 | 1.0 | 0.8 | 1.0 | 5 |
| Austrian, Prussians lying down | 200 | 3 | 1.0 | 0.8 | 0.6 | 3 |

An Austrian assault that spends 5 minutes crossing from 400 m to contact would lose roughly 150 to 200 men to one battalion's fire before any bayonet work, and fail its closing test long before it arrives if two battalions are firing. That matches the pattern of the Swiepwald and Chlum fighting in outline (recalled, not yet checked against unit loss returns).

### Ammunition

Each unit tracks rounds per man \[GUESS: Prussian about 80 carried, Austrian about 60\]. Every minute of fire spends rounds at the weapon's rate times fire fraction. Below a quarter the unit is Low; at zero it is Out and cannot fire until resupplied from battalion carts or ammunition columns. Prussian officers feared the needle gun would waste ammunition, so national doctrine can add a fire discipline rule.

## Artillery fire: gun types and ammunition

A battery inflicts casualties per minute equal to guns × Fire rating ÷ 16 × range factor × ammunition factor × target density × cover × state × fire die. An 8-gun Austrian 4-pdr battery (Fire 8) firing shrapnel at Prussian company columns 1,500 m away causes about 4 to 6 casualties a minute, enough to wreck a battalion in an hour and to force morale tests much sooner.

```latex
\text{Casualties per minute} = \frac{\text{Guns} \times \text{Fire}}{16} \times R \times A \times D \times C \times S \times \text{die}
```

### Gun types

Gun type sets range, rate, battery size and which ammunition can be fired. Values come from the Artillery and Game ratings tabs.

| Gun | Nation, war | Loading | Effective / max range m | Canister range m | Guns per battery | Ammunition available |
| --- | --- | --- | --- | --- | --- | --- |
| 4-pdr C/64 rifled | Prussia 1866, 1870 | Breech | 2,000–2,500 / 3,500 | 400 | 6 | Shell (percussion), shrapnel, canister |
| 6-pdr C/61 rifled | Prussia, Saxony 1866, 1870 | Breech | 2,500 / 3,800 | 400 | 6 | Shell (percussion), shrapnel, canister |
| 12-pdr smoothbore | Prussia, Saxony 1866 | Muzzle | 900–1,100 / 1,800 | 450 | 6 | Round shot, shell, shrapnel, canister |
| 4-pdr M1863 rifled | Austria 1866 | Muzzle | 2,000–2,500 / 3,375 | 400 | 8 | Shell, shrapnel (to 1,500 m), canister, incendiary |
| 8-pdr M1863 rifled | Austria 1866 | Muzzle | 2,500 / 3,750 | 450 | 8 | Shell, shrapnel, canister |
| Rockets | Austria 1866 | Frames | 600 / 1,500 | none | 8 | Explosive, incendiary |
| Canon de 4 and de 12 La Hitte | France 1870 | Muzzle | 1,000–1,500 / 3,000 | 400–500 | 6 | Shell with 2-zone time fuze, shrapnel, canister |
| Mitrailleuse | France 1870 | Breech, volley gun | 1,000–1,800 / 3,400 | none | 6 | 25-round plates |
| Krupp 4-pdr and 6-pdr C/67 | German states 1870 | Breech | 2,500 / 3,500–3,800 | 400 | 6 | Shell (percussion), shrapnel, canister |

Breech-loading Krupp guns get +10% rate and can serve from behind cover more easily. The workbook shows sources split on how much of the Prussian artillery was still smoothbore in 1866 (25% to 75%); the Königgrätz order of battle should fix this per battery.

### Ammunition types

Each battery fires one ammunition type per tick. The battery commander picks it automatically by range and target unless the player or brigade order says otherwise. Note that "case" or "case shot" is the same thing as canister, while "spherical case" is the British name for shrapnel.

| Ammunition | Usable range | A against troops in the open | A against troops in villages or woods | A against a battery | Special effect |
| --- | --- | --- | --- | --- | --- |
| Common shell, percussion fuze | full range | 0.8 | 1.0 | 1.2 | Best for counter-battery and buildings. Soft or wet ground halves A (shells bury). |
| Common shell, time fuze | full range | 1.0 | 0.8 | 1.0 | French La Hitte only bursts inside its fuze zones (1,400–1,600 m and 2,750–2,950 m for the 4-pdr); elsewhere A = 0.3 |
| Shrapnel | 500 m to 1,500–2,000 m | 1.3 | 0.6 | 0.8 | Strongest against men in the open; needs a correct fuze setting, so green batteries get A −0.3 |
| Round shot (smoothbore) | to 1,800 m | 0.6 | 0.5 | 1.0 | Bounces: double effect on targets deeper than 50 m (columns, masses) |
| Canister | up to canister range | 3.0 | 1.0 | 1.5 | Point-blank defence; the main way guns stop a charge |
| Incendiary | to 1,500 m | 0.3 | 0.5 | 0.3 | Sets villages on fire (fire spreads, defenders must leave) |
| Rockets | to 1,500 m | 0.3 | 0.3 | 0.2 | Morale test for green troops and horses even when casualties are low |
| Mitrailleuse plates | to 1,800 m | 2.0 vs targets deeper than 30 m, else 0.7 | 0.4 | 0.3 | Very narrow beaten zone (3.75 m wide at 500 m) |

Range factor R for artillery: 1.2 from canister range out to 1,000 m, 1.0 to Effective range, 0.3 to Max range.

### Counter-battery, deployment and massing

- Fire against a battery is split: half the result is crew lost, and every 10 points knocks out one gun (a gun with too few crew also stops). A battery that loses a third of its guns tests morale.
- Unlimbering takes 2 minutes, limbering 1 minute; a battery limbered or moving is a column target (density 2.0).
- A battery cannot fire at what it cannot see; topography and the reported versus true view both apply. Observing from heights such as Chlum is a real advantage.
- Several batteries under one artillery commander get +1 Fire when firing at the same target (grand battery). This rewards the Austrian massed gun line of 1866 and the German artillery mass of 1870.
- Artillery casualties count 1.5 times toward morale triggers for troops rated Morale 5 or below.

### Data the unit stats workbook should add

- Ammunition carried per gun in the limber and the battery wagons, by type, for each gun.
- Which fuzes each gun really had in 1866 (the v0.3 note says Prussian rifled guns had percussion fuzes only; check whether Prussian shrapnel was issued at Königgrätz).
- Shrapnel effective range per gun, and canister range for the smoothbores.
- Fire fraction and density for each formation (the table above), as two new columns in the Formations tab.
- Rounds per man carried and in battalion carts, per nation.

## Mêlée and assault

An assault is decided in three steps: fire on the approach, a closing test for each side, and only if both stand, a mêlée on the odds die. Most assaults end at the closing test, as they did historically.

### Infantry assault sequence

1. **Order.** A battalion assaults only under a brigade order to attack that position, or on its own when its brigade commander's Initiative and Aggression allow (orders doc rules).
2. **Approach.** The battalion moves at assault pace (about 100 m a minute \[GUESS\]) and takes fire every tick, including the defender's Close band at ×1.5 in the last 100 m.
3. **Attacker closing test** at 100 m: 2d6 morale test with −1 for every 5% of strength lost during this approach, +1 in attack column, +1 if the brigade commander leads it in person and has Leadership 7 or more.
   - Fail by 1 or 2: the attack stalls and goes to ground or exchanges fire at 100 m.
   - Fail by 3 or more: the battalion falls back Disordered and Shaken.
4. **Defender closing test**: −1 if the attacker has at least twice its mêlée value, −2 if attacked in flank, +2 in a village, wood edge or works, +1 if it has a breech-loader and is Steady.
   - Fail: the defender falls back before contact. The attacker takes the ground, Disordered.
5. **Mêlée** if both pass: roll the odds die for the force ratio.

### Mêlée value

```latex
\text{Mêlée value} = \frac{\text{Strength}}{100} \times \text{Mêlée rating} \times \text{modifiers}
```

| Situation | Multiplier |
| --- | --- |
| Attacking a flank | ×1.5 |
| Attacking the rear | ×2 |
| Defender in village, walled farm or field works | ×1.5 (works ×2) |
| Attacking uphill or across a stream | ×0.8 |
| Disordered | ×0.5 |
| Shaken | ×0.75 |
| Tired / Exhausted | ×0.9 / ×0.7 |
| Formation mêlée modifier (Small arms fire table) | +10% per point |

### Odds dice

Divide the attacker's value by the defender's, pick the die for that band and roll it. A = attacker, D = defender.

| Odds band | Face 1 | Face 2 | Face 3 | Face 4 | Face 5 | Face 6 |
| --- | --- | --- | --- | --- | --- | --- |
| Below 1:2 | A routs | A routs | A repulsed | A repulsed | A repulsed | Stand-off |
| 1:2 to 2:3 | A routs | A repulsed | A repulsed | Stand-off | Stand-off | D driven back |
| 2:3 to 1:1 | A repulsed | A repulsed | Stand-off | Stand-off | D driven back | D driven back |
| 1:1 to 3:2 | A repulsed | Stand-off | Stand-off | D driven back | D driven back | D routs |
| 3:2 to 2:1 | Stand-off | D driven back | D driven back | D driven back | D routs | D routs |
| 2:1 to 3:1 | D driven back | D driven back | D routs | D routs | D routs | D routs |
| 3:1 or more | D driven back | D routs | D routs | D routs | D routs | D surrenders |

| Result | Attacker loses | Defender loses | Afterwards |
| --- | --- | --- | --- |
| A routs | 15% | 3% | Attacker Routed |
| A repulsed | 10% | 5% | Attacker falls back 200 m, Disordered, Shaken |
| Stand-off | 5% | 5% | Both Disordered; mêlée continues next tick unless one side breaks off |
| D driven back | 3% | 10% | Defender falls back 200 m, Disordered; attacker takes the ground, Disordered |
| D routs | 5% | 15% | Defender Routed; attacker Disordered, may pursue |
| D surrenders | 3% | 10% killed and wounded, 40% prisoners | Rest of defender Routed; upgraded from D routs whenever the defender is surrounded or its retreat is blocked |

### Staff estimate before an assault

The player never sees the dice in play. Before ordering an assault the player can ask for a staff estimate: the likely result in words ("should carry the village at heavy cost", "likely to be repulsed") and an expected loss range. The estimate is worked out from the real odds, then blurred by the Staff rating of the officer making it: Staff 9 or more is almost always right, Staff 4 or less can be badly wrong. It uses the reported view, so enemy reserves nobody has seen are left out. Comparing estimates with results is how the player learns to predict.

### Cavalry charges

- **Pace.** Cavalry approaches at walk or trot and charges the last 200 m at the gallop in one tick. Only a Formed, Steady, unblown regiment can charge.
- **Momentum.** A regiment that galloped at least 150 m gets ×1.5. Cavalry receiving a charge at the halt gets ×0.5, so cavalry should always countercharge.
- **Lances** add +1 Mêlée rating in the first mêlée tick only.
- **Cavalry against cavalry** uses the odds dice. The winner is Disordered and Blown, so the side with the last formed reserve to throw into the flank usually wins, as in the great cavalry fight around Stresetitz late in Königgrätz (recalled).
- **Cavalry against infantry.** The infantry gets a reaction volley at Close range (×1.5, and ×1.5 again for breech-loaders). The cavalry then takes a closing test. Steady formed infantry adds +2 to its own closing test (+3 in square); Disordered, flanked or march column infantry takes −3. Formed breech-loader infantry was almost never ridden down in 1866 or 1870, and the rules should show that.
- **Cavalry against artillery.** A battery that can fire canister at the cavalry does so at ×3. A battery limbered, firing elsewhere or charged in the flank cannot, and on D routs its guns are captured (von Bredow's charge at Mars-la-Tour in 1870 is the model, recalled).
- **After any charge** the regiment is Blown for 10 minutes: no charging, ×0.5 in mêlée, and it must rally before charging again.

### Pursuit and prisoners

- Formed cavalry within 500 m of a routing unit may pursue: each tick of pursuit takes 10% of the routers as prisoners and 5% as casualties \[GUESS\].
- Infantry pursues for one tick only, then halts Disordered.
- Routers who must cross a river, bridge or defile lose an extra 10% a tick as prisoners. This is how most of the 22,000 Austrian prisoners at Königgrätz (recalled figure) should arise, with the Elbe at their backs.

## Local initiative and defender reactions

Commanders on the spot react to an enemy without waiting for orders, on both sides, at the end of every combat pulse. The direction of each rule comes from the 1866 record; most of the numbers are judgement and are marked so. The full research report with every source is `research/defender-reactions-1866.md`.

### What the 1866 record supports

| Finding | Source | Confidence |
|---|---|---|
| Prussian infantry stood, held fire to about 300 m or closer, then counter-struck locally at company or battalion scale | [Moltke's 1861 memorandum and the Prussian staff history on the Swiepwald](https://battlefieldanomalies.com/category-austro-prussian-war-1866campaign/the-fighting-in-the-swiepwald-wood/) | Primary, for behaviour |
| The needle gun fired about three rounds to the Lorenz's one | [Contemporary Austrian journal via ÖMZ 6/2010](https://www.bmlv.gv.at/pdf_pool/omz/oemz2010_06.pdf) | Secondary |
| Austrian brigades in contact left their ground to charge with the bayonet, in about 10 of 20 named cases without orders; one clearly succeeded | [Skalitz](https://en.wikipedia.org/wiki/Battle_of_Skalitz) and [Trautenau](https://en.wikipedia.org/wiki/Battle_of_Trautenau), both summarising Wawro | Tertiary; the tally is our own |
| Austrians lost about 4 men to 1 Prussian in the frontier battles (29,500 to 6,980), Podol 8 to 1 | [ÖMZ 6/2010](https://www.bmlv.gv.at/pdf_pool/omz/oemz2010_06.pdf), from both staff histories | Secondary |
| Austrian I Corps lost 279 officers and 10,000 men of 20,000 in its counter-attack at Chlum | [Österreichs Kämpfe III](https://archive.org/details/10047692bsb) | Primary. "In 20 minutes" is unverified |
| Saxons defended by fire and counter-attacked only on their corps commander's order | [Wagner, The Campaign of Königgrätz](https://www.gutenberg.org/files/50554/50554-h/50554-h.htm) | Secondary, no contrary case found |
| Prussian support from the neighbouring division took 60 to 90 minutes at the Swiepwald | Prussian staff history clock times, interval derived | Primary, one case |
| Benedek's recall of II and IV Corps took 2 to 3.5 hours to take effect; the reserve attacked 30 to 45 minutes after release | Wagner and staff history clock times, intervals derived | One battle |

Not found in any usable source: the range at which Austrian infantry opened defensive fire, canister ranges, assault durations in minutes, brigade strengths on the day, and Austrian losses by corps or brigade other than I Corps.

### Rules

1. **Sight from the edge.** A unit sees, and is seen, from the edge of its footprint nearest the other unit as well as from its centre. *Modelling correction, not a historical number.*
2. **Alarm.** A brigade that sees a formed enemy marching at it within 1 km reports up its chain, at most once in 30 minutes. *Judgement.*
3. **Rapid fire against an assault.** Infantry standing its ground and attacked from the front fires 1.5 minutes at its full rate as the attack closes, half as much again with breech-loaders, before the attacker's closing test. *The 1.5 minutes is calibrated: staged 200 times, an Austrian brigade assaulting a standing Prussian brigade succeeds 11% of the time (record: about 1 in 10) and loses 10 men to 1 (record: 4 to 8 to 1 for whole actions).*
4. **Numbers count.** A defender whose mêlée weight is 2 or 4 times the attacker's adds 1 or 2 to his closing test. A unit fights hand to hand once a pulse at most. *Judgement.*
5. **Counter-charge.** A steady, halted brigade with a formed enemy stalled within 150 m (cavalry: 300 m) may charge. Its commander decides once per enemy, and again only if that enemy starts to waver. He tests 2d6 at or under Aggression plus doctrine: Austria +1, Prussia −2, Saxony −2. Further: +1 at odds of 3 to 2, +1 if the enemy is shaken or disordered, −2 from a village or wood, −1 per point of Caution above 6. Never out of field works, never at worse odds than 2 to 3. After two pulses or 400 m the brigade returns to its ground. *The ranking of the nations is evidence-shaped. The doctrine numbers are set so that an average Austrian brigadier charges 58% of the time (record: about half) and a Prussian or Saxon 17%.*
6. **Support.** An uncommitted brigade within 1.5 km of a hard-pressed neighbour of its corps, with no enemy within 600 m of its own front, may move up. Its commander tests every 15 minutes: 2d6 at or under Initiative + 1, +1 Prussia, −1 Austria, +1 in the same division. One who fails reports the trouble and asks for orders. Troops of another corps are helped only from within 750 m, and only in an army whose habit of initiative is high (Prussia); elsewhere the commander reports and asks for orders without a test. *At Königgrätz Ramming, asked for help by the corps beside him about 14:00, asked for the army commander's orders and sent guns; III and X Corps' intact brigades beside the break-in at Chlum retreated round the reserves; one brigade of X Corps joined I Corps' ordered attack of its own accord (Österreichs Kämpfe III pp. 354-360; research/attacks-on-chlum-after-1445-1866.md). Prussian cases across corps were not looked at again.* A support with Aggression plus doctrine of 7 or more attacks with the bayonet; otherwise it closes and fires. It goes home after two quiet pulses or when the enemy draws off. If its neighbour is out of the fight (no longer within 600 m of the enemy) and the formed enemy within 400 m has at least twice the men of its own side there, its commander takes it back to where it came from; in contact it has to break off first (25 Dec 2026, `research/when-a-lone-battalion-goes-back-1866.md`; *twice and 400 m are judgement, the same as for a force that leaves its own rearguard*). *The national ranking is evidence-shaped; the 15 minute interval gives an average Prussian neighbour about 20 minutes to decide and an Austrian about 90, against 60 to 90 minutes (with the march) and 2 to 3.5 hours in the one battle that can be clocked.*
7. **Orders come first.** A unit carrying out an order is never diverted. "Hold" at freedom level 1 forbids all of it; level 2 allows the counter-charge only.

### Effect on the Königgrätz history test

32 scripted battles, seeds 1 to 32. The reaction rules were not tuned to this test.

| | History | Reactions off | Reactions on |
|---|---|---|---|
| Prussia, all losses | 9,172 | 28,830 | 33,121 |
| Austria, all losses | 42,812 | 46,514 | 52,280 |
| Saxony, all losses | 1,501 | 10,279 | 13,747 |
| Austro-Saxon losses per Prussian loss | 4.8 | 2.0 | 2.1 |

The battle as a whole is still about three times too costly for Prussia, with or without reactions. The largest single error is 13,000 Prussian prisoners against none in history, which comes from Prussian brigades attacking singly and routing, not from the reaction rules.

## Attacks in company, the decision to close, and how a repulse ends

Three rules for every army, from the 1866 record. The research report with every source and confidence mark is `research/division-attacks-1866.md`.

### What the 1866 record supports

| Finding | Source | Confidence |
|---|---|---|
| Beaten or thrown back, Prussian infantry lost 2 to 6% of its loss as missing in three of four cases (Swiepwald 1.8%, Rosberitz 6.4%, Trautenau 6.4%); Langensalza is the exception at 54% | Prussian staff history loss tables; [historyofwar.org](https://www.historyofwar.org/articles/battles_trautenau.html) | Primary for Königgrätz, tertiary for the rest |
| Beaten Austrian attacks lost 27 to 52% of their loss as prisoners (I Corps 27%, Skalitz 41%, Podol 48%, the army at Königgrätz 52%), with or without troops behind them | *Österreichs Kämpfe* III; [historyofwar.org](https://www.historyofwar.org/articles/battles_skalitz.html) | Primary and tertiary |
| Prussian infantry fought as a skirmish line fed from company columns; Austrian infantry closed in battalion masses to 50 or 60 paces | [Bennett 2022](https://durham-repository.worktribe.com/OutputFile/1195145) | Secondary |
| A Prussian division came into action advanced guard first, the main body and reserve behind it on the same axis: 4 battalions of the 7th Division at 08:30, 12 by 10:00 | [Prussian staff history on the Swiepwald](https://battlefieldanomalies.com/category-austro-prussian-war-1866campaign/the-fighting-in-the-swiepwald-wood/) | Primary, one division |
| Prussian brigades that met a position too strong for them stopped and fired, and the decision came from a flank (Gitschin, Skalitz, Problus) | [Moltke's 1861 memorandum](https://germanhistorydocs.org/en/from-vormaerz-to-prussian-dominance-1815-1866/helmuth-von-moltke-memorandum-on-the-effect-of-improvements-in-firearms-on-battlefield-tactics-1861.pdf); Wikipedia summarising Wawro | Primary for doctrine, tertiary for cases |

| The 1st Guard Division attacked Chlum with a skirmish screen, four battalions in first line, one brigade behind a wing, another in echelon and a battalion in reserve; at Problus the second brigade stood 300 paces behind the first; the 11th and 12th Divisions were in two lines | [Prussian General Staff history](https://archive.org/details/campaigningerma00abthgoog) | Primary |
| Thrown out of Rosberitz after 45 minutes at a few paces, the Guard left 70 prisoners, re-formed outside the village and held the next hollow; the Austrian columns following "halted and commenced a standing fire" | Prussian General Staff history | Primary |
| Austrian columns broke 60 to 150 paces from the Prussian line (Skalitz, Gitschin) | Prussian General Staff history | Primary |
| Langensalza: second-line troops; the prisoners were garrisons cut off in buildings and loose infantry ridden down in the open before it could form | Prussian General Staff history | Primary |

Not found: the frontage of a division in attack, Austrian defensive opening ranges, and Austrian losses by corps (the appendix is missing from the scanned text).

### Rules

1. **Attacks in company.** Brigades in contact with the same defender go in together: one closing test by the leading brigade, one fight at their combined weight, one result for all. Formed troops within 400 m count at half: attackers if they are part of the attack, defenders if they have no enemy of their own in contact. *400 m covers the one measured distance between lines (300 paces, 225 m). The half weight is the staff estimate's long-standing convention; judgement.*
2. **The decision to close.** At even weight or better an ordered attack goes in. At worse odds the brigadier tests 2d6 at or under Aggression plus doctrine (Austria +1, Prussia −2, Saxony −2), −1 per point of Caution above 6, +1 against a shaken or disordered enemy. He keeps to the decision for 15 minutes against the same enemy. If he declines, the brigade halts in contact, fires, and he reports the position too strong to storm. *The test is rule 5 of the reactions section, unchanged: an average Austrian storms 58% of the time, a Prussian or Saxon 17%. "Even weight" is judgement.*
3. **Beaten open-order infantry falls back.** Infantry whose formation is marked open (Prussia's line of company columns) retreats instead of routing when it loses a hand-to-hand fight as attacker or defender, or gives way before contact. It still routs under fire and when its brigade breaks. *Evidence-based for behaviour: four Prussian cases, the contrary one (Langensalza) explained by the staff history.*

Not built, because the record is against it: supports behind a beaten line shielding it from capture.

### Effect on the Königgrätz history test

32 scripted battles, seeds 1 to 32, the same seeds as the reactions test. The rules were written from the record above and were not adjusted after this run.

| | History | Before (reactions-evidence branch) | With these rules |
|---|---|---|---|
| Prussia, all losses | 9,172 | 33,121 | 23,596 |
| of which prisoners | 278 missing | about 13,000 | 4,960 |
| of which Second Army | 2,265 | not recorded | 14,072 |
| Austria, all losses | 42,812 | 52,280 | 62,252 |
| of which prisoners | 22,170 | not recorded | 11,254 |
| Saxony, all losses | 1,501 | 13,747 | 14,994 |
| Austro-Saxon losses per Prussian loss | 4.8 | 2.1 | 3.3 |
| Chlum cleared (median) | 14:45 | not recorded | 16:23 |

Prussian brigades now halt in front of a position too strong for them about 13 times a battle and break up less than once (0.9 routs a battle). The remaining Prussian prisoners come from brigades broken by fire and then ridden down by cavalry. Three gaps are untouched by these rules: the Second Army still loses six times its historical figure, because the script sends VI Corps and the Guard against corps that in history were caught changing position; Austrian and Saxon losses are now too high, mostly from fire; and Chlum still falls ninety minutes late.

## Morale, disorder, rout and rally

A unit passes a morale test when 2d6 is at or under its Morale rating + 2 + modifiers; Morale 7 passes 83% of the time unmodified, Morale 4 passes 42%. Disorder is tracked separately: a brave battalion can still be a jumble after a wood fight.

### When a unit tests

- It loses 10% or more of its current strength in one combat pulse.
- Its total losses first pass 25%, then 50%.
- It is charged, or makes a closing test in an assault.
- It is attacked in flank or rear, or its retreat route is cut.
- A friendly unit within 300 m routs.
- Its brigade commander is killed or wounded.

### Modifiers

| Situation | Modifier |
| --- | --- |
| Each 10% of starting strength already lost | −1 |
| Shaken already | −1 |
| Disordered | −1 |
| Flank or rear threatened | −2 |
| In a village, wood edge or works | +1 |
| Brigade commander within 400 m with Leadership 7 or more (+2 at 9 or more) | +1 |
| Friendly formed unit in support within 300 m behind | +1 |
| Exhausted | −1 |
| National trait (from the orders doc), e.g. Italian-raised Austrian regiments desertion risk | as rated |

### Results

| Outcome | Effect |
| --- | --- |
| Pass | No change |
| Fail by 1 or 2 | Shaken: fire ×0.75, will not advance or assault until it recovers |
| Fail by 3 or 4 | Retreating: falls back 300 m in good order but Disordered and Shaken, then halts |
| Fail by 5 or more, or rolls 12 | Routed |

### Disorder

A unit becomes Disordered after crossing woods, villages, streams or broken ground, after any mêlée, after a charge, after passing through another unit, and after a Retreating result. Disordered units fire ×0.5, fight ×0.5 and cannot charge. A battalion reforms after 3 minutes halted and not in mêlée; a brigade commander with Skill 7 or more cuts that to 2 \[GUESS\].

### Rout and rally

- Routed units move away from the enemy at double pace, ignore orders, cannot fire and lose 2% a tick as stragglers (counted as missing; many return after the battle in campaign mode).
- Broken troops do not halt in the enemy's sight and reach. A routed unit runs 1.5 km at a time and runs on while a formed enemy sees it within the reach of his weapons, unless a formed body of its own side stands between (within 200 m of the line). Only when covered or out of reach can it rally. *On 3 July 1866 beaten brigades rallied behind Maslowed and behind their gun line, the Guard out of Rosberitz behind a line in a hollow way, and the fugitives at Problus passed through the second line, which closed again (Prussian staff history pp. 216, 248, 262; research/austrian-losses-above-the-record-1866.md). The 1.5 km and the 200 m are guesses.*
- A routed unit that has been out of enemy fire for 3 minutes tests to rally each tick at Morale −2, with the brigade commander's bonus. Success leaves it Shaken and Disordered; it recovers to Steady after 10 more quiet minutes.
- A unit that routs twice in a battle rallies at −4.

### Brigade break

When half the battalions of a brigade are Retreating or Routed, the brigade commander tests using the lower of the commander's Leadership and the brigade's average Morale. Failure means the whole brigade withdraws and the commander treats the current order as impossible, reporting this through the orders system. This is the link between combat and the obedience rules: a broken brigade cannot obey however good its orders were.

### Commanders under fire

- A commander whose unit is under effective fire or in mêlée risks being hit: 1% per combat pulse, 3% when leading an assault or a rally in person \[GUESS\].
- Leading in person gives the Leadership bonus to closing and rally tests, so a bold brigadier trades personal risk for steadier troops.
- When hit, roll a die: 1 to 3 lightly wounded (stays, Energy −1), 4 or 5 badly wounded (leaves the field), 6 killed.
- A commander lost triggers morale tests in his units. The senior subordinate takes over with his own ratings from the order of battle (default 5 where unknown), and orders in progress pass to him after a courier delay.
- Combat loss is the only way command changes mid-battle, since commanders cannot be relieved.

## Field works, fatigue and breaking off (built 14 Dec 2026)

Evidence for all three is in `research/works-fatigue-breaking-off-1866.md` (Prussian General Staff
history). Numbers marked *guess* have no source yet.

### Field works

- A work is a sited feature in the scenario: position, facing, length, and what it holds (guns in
  its emplacements, men behind its breastwork).
- A unit is in a work when its centre is within the work's length plus 50 m (*guess*).
- The work covers the share of the unit it can hold (capacity divided by the unit's guns or men, at
  most all of it). For that share the small arms factor is 0.3 and the weight in a melee is doubled
  (both unchanged from the old rule); the rest of the unit has only the cover of the ground.
- It covers only against fire and assault from the half of the compass it faces. From flank or rear
  it gives nothing.
- Königgrätz has Batteries 1 to 6 and the small work at the north entrance of Chlum, placed from
  the staff history (pp. 170-171, 221). Stated there: where each lay; two works of one company each
  at Battery 3; 320 paces of breastwork at Battery 1; two batteries in work 3 and one in work 4.
  *Guesses*: eight guns for the other emplacements, a company (170 men) for rifle pits, the facings,
  and where Battery 6 lay on the game map.
- Not built: villages "placed in a state of defence" on named sides. A village still covers all round.

### Fatigue

- Fighting fatigue is 0.15 a minute in a real fire fight (was 0.5). It is set from the two long
  fights the staff history times, both ending with troops "worn out" but in action: the 7th
  Division's six hours in the Swiepwald (0.18 would bring it exactly to Exhausted) and the 1st
  Guard Division's two and a half hours at Chlum and Rosberitz after a six hour march (0.13).
- Tired troops weigh the same in a melee as fresh ones (was 10% less). Exhausted troops weigh 15%
  less (was 30%; *guess*, the record gives no measure).
- Exhausted infantry is not taken into a new assault: it halts and fires until rested. Exhausted
  cavalry already could not charge or pursue. Exhausted troops still march at 65% pace.
- March rate: infantry 4 km/h, halved in a deployed line (a counter four times wider than deep).
  Infantry in columns, a brigade in two lines of battalion columns included, marches at the full
  rate. *Reisswitz (1824) reckons 200 paces in two minutes on the march; on 3 July 1866 brigades in
  columns crossed 2 to 3 km of open country under shell fire at 3.4 to 4.4 km/h
  (research/march-rates-and-retreat-losses-1866.md). The slope and weariness factors and the
  three-quarter rate of cavalry and guns in a wide counter are still guesses. No road effect.*
- Not built: horses tiring faster than men (the record says so but gives no rate).

### Breaking off

- Applies to a formation that is halted in contact with a formed enemy (within 150 m) and whose
  order is to withdraw or retreat. Each pulse it takes a morale test.
- The test is 2 harder with nothing to cover the move, and 1 easier for each kind of cover present:
  a formed friendly line standing within 400 m with no other enemy on its hands; friendly guns with
  ammunition within 1,200 m of the enemy and seeing him; formed friendly cavalry within 600 m; ground
  (a wood or village 500 m behind, or a fold that hides that point from the enemy). It is 1 harder
  if the enemy is on its flank or rear.
- Pass: it steps 500 m clear, round the enemy if he lies on its road, and marches on. With no cover
  at all it goes disordered. Fail: it fights on where it stands and tries again next pulse.
- With something to cover the move and the enemy in its front only, it goes without a test
  (18 Dec 2026, `research/breaking-off-with-cover-1866.md`).
- **A rearguard of its own** (25 Dec 2026, `research/breaking-off-from-a-weaker-enemy-1866.md`).
  Infantry with at least twice the men of all the formed enemy infantry and cavalry within 400 m
  leaves part of itself facing them and goes without a test, wherever they stand and whatever is
  behind it. It keeps to its road, and where that runs past the enemy it bears off just enough to
  open the distance. The record gives the act; "twice" is a reading (the part that stays no weaker
  than the enemy and no larger than the part that goes).
- The kinds of cover are the ones named in the ten cases in the research note. Their weights (2,
  1, 1), and the distances, are *guesses*.
- Not built: a test for troops under fire beyond contact range (they simply march and are shot at),
  and a penalty for an order that arrives late.

## Fire over time, supports and villages (built 14 Dec 2026)

Evidence is in `research/fire-and-villages-1866.md`. Numbers marked *guess* have no source. The
staged fights are in `tests/fire_episodes.gd`.

### Fire

- **Rifles open inside effective range only.** There is no small arms fire beyond it (before, at
  30% out to 600 m). Prussian infantry at Chlum opened at 350 paces. Each nation uses the
  "effective" range in the unit stats workbook; the Austrian and Saxon opening ranges have not been
  found.
- **Hot fire.** A firing line shoots at 44% of its best rate (before, 25%). This is set so that
  Prussian infantry empties a 60-round pouch in 45 minutes at point blank against an enemy who
  keeps coming, as three Guard companies did in Rosberitz. Staged: 59 rounds.
- **A standing fire fight slackens.** When a halted body has fired for two pulses (*guess*) at a
  halted enemy, its fire falls to 25% of the hot rate, in rounds and in effect. It is hot again the
  moment either side moves. The record says the men went to ground and gives no measure, so the 25%
  is set from one staged fight: a brigade holding a wood for six hours against two brigades at
  150 m must lose no more than the 7th Division did in the Swiepwald (15%, with assaults and guns
  on top). Staged: 14.4% (before these rules, 25%).
- **Guns unchanged.** Staged, a two-hour duel at 3 km and an hour under 40 guns at 1,500 m in a
  village both cost nothing already.

### Supports

- Formed troops within 400 m count half in an attack or a defence only if they can see the enemy
  concerned. Behind a crest they count for nothing (Appiano's battalions at Chlum).

### Villages

- A village covers the infantry it can hold: two ranks at 0.75 m a file round its edge, about
  4,200 men for the game's 250 m villages (Problus, the largest garrison in the cases read, had
  3 3/4 battalions). All of one side's infantry in the village share it. Men beyond that number
  stand in the open. Village sizes are the game's placeholder (*guess*).
- The cover itself is unchanged: small arms factor 0.4, weight in a melee 1.5.

### Staged fights, before and after

| Fight | Record | Before | After |
|---|---|---|---|
| Point blank for 45 minutes, enemy coming on | 60 rounds a firing man | 34 | 59 |
| Brigade in a wood, two brigades at 150 m, six hours | at most 15% lost | 25% | 14% |
| 5,500 men cross 1,200 m under a battery and storm a village held by 3,750 | taken; 9% lost | taken 18 of 20; 3% lost | taken 17 of 20; 4% lost |
| Gun duel at 3 km, two hours | little harm | none | none |

The Problus attack still costs the attacker less than half the record's loss. Not adjusted.

## Where troops halt in front of an enemy (built 14 Dec 2026)

Evidence is in `research/halting-distances-1866-1870.md` (25 cases from 1866 and 1870). The staged
approaches are in `tests/halting_episodes.gd`. Both rules apply to every side.

- **The decision is taken at rifle range.** Infantry heading for an enemy it can see halts at the
  effective range of its own rifles (Prussia 250 m, Austria and Saxony 300 m in the unit stats
  workbook), not at 100 m. If its order is to attack, the brigadier decides there whether to storm,
  by the same test as before. If he will not, or the order is only to advance, it stands there and
  fires. The research proposed the defender's range; the unit's own is used because troops halted
  beyond their own reach could not "engage by fire" at all. Counter-charges by defenders and joint
  attacks start from the same distance. Troops that come on an enemy unseen still stop at 100 m.
- **The attack crosses that ground under fire.** An attack that goes in takes the defenders'
  ordinary fire, at the hot rate, for the time it needs to march from where it stood (or from the
  edge of the defenders' range, if that is nearer) to 150 m, and then the rapid closing fire as
  before. Nothing new is assumed here: it is the old fire formula over a distance and a pace.
- **Nobody stays halted inside 100 paces (75 m) in the open.** If two formed bodies are that close
  at the end of a pulse and neither is in hand to hand fighting, moving, or covered by a wall, a
  wood or a work, the one that came up under orders draws back to its firing distance; if both did
  or neither did, the weaker. It has to face about first, so this takes several minutes. Guns are
  left out: a battery that close is overrun by the existing rule.
- **Not built:** any protection for troops lying down (no figure found). The 1.5 for fire inside
  100 m is unchanged; it now falls on attacks going in and on fights across a wall or wood edge.

## Gun lines, open-order flanks and cut-off troops (built 14 Dec 2026)

Evidence is in `research/chlum-and-prisoners-1866.md` (26 facts from the two staff histories). The
staged fights are in `tests/chlum_episodes.gd`. All three rules apply to every side.

- **A battery is not weighed as infantry.** In the decision to storm and in the fight itself a
  gun line counts nothing hand to hand; only infantry supports within 400 m that can see the
  attacker count. The guns still fire as before. The 1st Guard Division took 55 guns between Chlum
  and Nedelist, most of them by skirmishers running in.
- **Open-order infantry turns to meet what it sees.** Infantry whose formation is marked open
  (company columns behind a skirmish line: Prussia in 1866) is taken in flank or rear only when it
  cannot see the attacker or is already fighting hand to hand on another side. Close-order infantry
  is taken in flank as before. This applies to infantry assaults, cavalry charges and the odds a
  brigadier judges by eye.
  It applies to the fire that meets an attack as well: such infantry fires its rapid fire on an
  attack it sees coming from any side. Companies out of Rosberitz "halted and fronted" beside the
  line in the hollow way (Staff pp. 262-263; research/how-the-attacks-on-chlum-were-met-1866.md).
- **Infantry on the march halts to receive an attack.** A body under orders that sees an attack
  coming at it halts and fires as troops standing do, for both sides. Troops ordered away keep
  going. The Guard's line south of Chlum "quietly and steadily awaited" the columns from Rosberitz
  (Staff p. 262).
- **Infantry in the open does not wait for the bayonet.** When infantry attacks infantry in the
  open and both pass their tests, the odds die still says who gives way, but neither side loses men
  hand to hand; the cost is the fire on the way in and on the way back. In villages, woods and
  works, and for cavalry and guns, the hand-to-hand table applies as before. *"Bayonets were never
  once crossed in the open field, and but seldom in village or wood fights" (Boguslawski p. 81);
  research/bayonets-in-the-open-1866-1870.md.*
- **Hand-to-hand losses are measured on the smaller body.** Each side loses its share (3% to 15%)
  of the smaller of the two bodies in contact, so a brigade that overruns a battery or a squadron
  pays on their numbers and not on its own. Equal bodies lose as before. *Reasoned from what the
  shares mean; guns were taken where their teams had been shot down (Hohenlohe, Letters on
  Artillery p. 77). `research/southern-wing-and-small-bodies-1866.md`.*
- **Cavalry keeps out of rifle shot unless it means to charge.** Cavalry halted within 600 m of
  formed enemy infantry that it can see draws off 500 m, in hand, unless it has an order to attack
  and can still charge. Infantry sent at cavalry on foot finds it gone, or stands and fires if the
  cavalry means to charge. In action (attacking, drawing off, ordered back, beaten) cavalry trots
  at 13 km/h; on the march it walks. Infantry with breech-loaders that is not formed tests at -1,
  not -3, to stand against a charge. *Österreichs Kämpfe III p. 348; Boguslawski pp. 94, 157;
  Reisswitz 1824 (600 paces at the trot in two minutes). Guesses: the 500 m and the size of the
  breech-loader change. `research/cavalry-and-rifles-1866.md`.*
- **Troops going back face about at once.** A body that falls back, breaks or is ordered to withdraw
  turns where it stands and moves in the same pulse; only formed troops under an ordinary order
  wheel. Columns "halted and faced about" at 60 paces (Staff, Schweinschädel).
- **Broken troops fired on with their way out cut lay down their arms**: four in ten, once until
  they rally. Troops falling back in hand do not (research/losses-of-broken-troops-1866.md).
- **Men lay down their arms only when their way out is cut.** "Cut off" means a second body of formed
  enemy infantry or cavalry within 400 m straight behind (within 45 degrees), as seen from the enemy
  in front; enemies on the flanks leave the rear open (the Guard out of Rosberitz, three sides, 70
  prisoners, against 3,000 when it was entered on all sides: Staff pp. 261-263, 285). The "surrounded and
  surrendered" result now needs that; without it the beaten side runs instead. Troops in a village,
  wood or work who are routed in a melee, or give way before one, while cut off lay down their
  arms: four in ten are taken (the figure the surrender result already used; the record says only
  "the greater part" at Rosberitz, so it is a *guess* and probably low).
- **Not built:** beaten troops staying shaken for the day (no duration in the sources).

## How guns are defended and taken (built 14 Dec 2026)

Evidence is in `research/guns-defended-and-taken-1866.md` (22 cases from the two staff histories,
Hohenlohe and Boguslawski). The staged fights are in `tests/gun_episodes.gd`. Both rules apply to
every side.

- **A battery under effective rifle fire limbers up and goes, or loses its guns.** When formed enemy
  infantry has a battery as its target inside that infantry's effective rifle range, the battery
  limbers up at once and drives 500 m straight away from it at a trot, and its order is dead: it
  comes into action again where it halts. It stays only if it is ordered to hold at freedom 1
  (stand fast), if its way out is cut (the same test as for surrender), or if it cannot see the
  infantry. A battery that goes is under the rifles for one minute instead of the whole pulse; the
  guns that fire knocks out are the guns whose teams are down, and they are left to the infantry
  that shot them. A battery that stays takes the full fire, and what is left is stormed or overrun
  as before. A battery driving off is not a front: infantry does not halt before it or storm it.
  - In the staged fights a battery of eight that goes before one battalion keeps 7.8 guns; before
    a whole brigade it keeps 4.7; cut off, it loses all eight. The record: none to two of eight
    lost when it went in time, seven or eight when it did not.
  - *Guesses:* the minute to limber up, the trot at twice the walk, and the 500 m (the break-off
    step). No source gave a time to limber up or a rate of teams shot.
- **Guns on the move do not fire** (24 Dec 2026). A gun fires only when it has halted and
  unlimbered, so a unit's guns are silent and spend no shells while it moves, and fire again where
  it halts. A brigade's battery is silent while the brigade advances. *`research/guns-on-the-move-1866.md`.*
- **A battery that comes up fronts the enemy** (25 Dec 2026). Where a battery halts after a move it
  turns to the nearest enemy it can fire at, whichever way it drove there, and from then on it
  keeps that front as before. The gun line at Langenhof drove up from the east and "found the true
  target" in the infantry before it. *`research/the-prussian-second-corps-1866.md`.*
- **Only the escort standing with the guns counts for them.** The escort is formed infantry or
  cavalry halted within 150 m of the battery. In an assault on the battery the escort is weighed
  at its full weight behind its cover, and nothing else is: troops 300 m off, or marching up on
  their own initiative, fight their own fight when they arrive. A battery with enemy infantry
  within 150 m and no escort is overrun (it was "no formed friend within 300 m").
- **The Chlum gun line is five batteries.** IV Corps' 40 guns are the five batteries the staff
  history names (p. 221), each a counter of eight guns, and the test script takes each to its own
  place in or between works IV and III. The two spots between the works are guesses.
- **Not built:** a rule for grape against a skirmish line. The record gives no figure, and in
  the staged fights a battery's own fire costs a Prussian battalion or brigade coming at it in
  open order under 4% and does not stop it, which is what the record says.

## Disorder after a fight, and troops that have routed (built 14 Dec 2026)

Evidence is in `research/chlum-village-and-beaten-troops-1866.md` (19 cases). Checks are in
`tests/combat_checks.gd`, and a staged village fight is case 4 of `tests/chlum_episodes.gd`. Both
rules apply to every side.

- **Disorder from its own fight does not halve open-order infantry.** Every melee leaves both sides
  disordered. Infantry whose formation is marked open (Prussia in 1866) that got its disorder in a
  fight it won or drew is "intermixed": it keeps its full weight hand to hand. Thrown back, or
  pulled out with nothing behind it, it weighs half like anyone. Close-order infantry weighs half
  in either case, as before: no case was found either way. Disorder's other effects are unchanged
  (fire at half, no acting on its own initiative, easier to counter-charge). The battalions that
  took the guns at Chlum took the village at the first onset and went on to Rosberitz.
- **Troops that have routed stay shaken for the day.** They rally as before, hold and fire (at three
  quarters), but do not become steady again, so they do not assault or act on their own
  initiative. Troops that were only driven back recover after 12 quiet minutes as before.
  Brandenstein's brigade was still "shaken by its previous combats" four hours after it was
  beaten; the Austrian history counts eight battalions at noon on which "for the present little
  could be counted". *Guess:* that it lasts the whole day; no case shows such troops recovered
  before night.
- **Not built:** an hour before troops driven back attack again (two cases only); supports outside
  a village not counting for its garrison (one case).

## Hooks for later: logistics, fortifications and weather

These are not in v1, but the combat rules already carry the fields they will need, so adding them later means filling in values rather than rewriting rules.

### Logistics (campaign mode)

| Hook in v1 | What campaign mode adds |
| --- | --- |
| Ammunition state per unit and rounds per gun by type | Ammunition columns, resupply time by distance from the trains, consumption between battles |
| Fatigue state | March distances, forced marches (the Second Army's march to Königgrätz), rest, food and water |
| Losses split into killed and wounded, missing, prisoners | Wounded returning, stragglers rejoining, prisoner exchange, replacements from depots |
| Horses implied by cavalry and battery strength | Remounts and horse losses limiting cavalry and artillery mobility |
| Unit strength at start of battle | Railways and mobilisation deciding who arrives, and in what state |

### Fortifications

- **Field works (in the first Königgrätz scenario).** Gun emplacements and shelter trenches are a cover type: C 0.3 against small arms, works ×2 in mêlée, and batteries behind epaulements take half the gun losses in counter-battery fire. The Austrian gun line around Chlum and Lipa used such works (recalled; locations and extent to check before the scenario is built). Pre-built works are placed in the scenario; digging new ones takes a battalion about an hour \[GUESS\].
- **Permanent fortresses (later, 1870 sieges such as Metz, Strasbourg, Paris; Königgrätz fortress itself in 1866).** Need their own rules: wall and bastion strength points, siege guns, approaches, garrison supply and starvation. Hooks now: a terrain feature type "fortification" with a strength value, and siege artillery as a gun type in the workbook.

### Weather and ground

| Weather or ground | Effect hook |
| --- | --- |
| Rain, mist, heavy powder smoke | Visibility range cut (spotting and line of sight); small arms and artillery S ×0.75 |
| Mud and wet ground | Movement slowed, more Fatigue, percussion shells bury (A halved), cavalry gallop distance shortened |
| Heavy rain | Paper cartridges and percussion caps misfire more: fire die face ×0.25 also counts as a misfire for muzzle-loaders |
| Snow, frost (winter 1870 to 1871) | Movement, Fatigue, straggling |
| Wind direction | Smoke drifts across the line of fire |

The Königgrätz morning was wet and misty (recalled), so the first scenario should start with the visibility and mud values switched on.

## Decisions by Chris (8 Dec 2026)

| Question | Decision |
| --- | --- |
| Odds before an assault | Staff estimate only, dice hidden in play |
| Commanders hit in combat | Yes |
| Leadership attribute | Added as the eighth commander attribute (morale, rally, leading in person) |
| Combat timing | Resolve in pulses of 2 to 5 minutes |
| Artillery ammunition | Battery commander chooses unless ordered |
| Field works at Chlum and Lipa | Included in the first Königgrätz scenario |

## Sources and checks still to do

- Weapon and gun figures: unit stats workbook v0.3 (Small arms, Artillery, Formations and Game ratings tabs) and its source list.
- Reisswitz dice faces and casualty tables: from memory, to check against the English translation of the 1824 rules.
- Calibration of all formulas against Königgrätz unit losses: not yet done. Every multiplier marked \[GUESS\] or left unmarked in the tables is a starting value for playtesting.
