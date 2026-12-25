# Guns on the move do not fire

Written 24 December 2026. `how-much-harm-a-shell-did-1866.md` found that the game's batteries fire
too many rounds, those of the Austrian II Corps and the Saxons more than twice their record. This
note asks why.

Sources: ÖK = *Österreichs Kämpfe im Jahre 1866*, vol. III (archive.org 10047692bsb); Saxon = the
Saxon General Staff's account (archive.org derantheildeskn01genegoog); Hohenlohe = *Letters on
Artillery* (archive.org cu31924030759124).

## What the game did

Every battery's rounds, five minutes at a time, over four battles. **A battery on the march fired
as fast as one in action**, at half effect, for as long as an enemy was in reach. The reserve
artillery of II Corps, ordered back at 14:30, fired its last 58 rounds a gun while it drove four
kilometres towards the Elbe (one battle, seed 2).

| Rounds a gun, 4 battles | halted | on the march |
|---|---|---|
| Austrian II Corps | 57 | 39 |
| Saxons | 40 | 30 |
| Austrian III Corps | 114 | 17 |
| Austrian X Corps | 143 | 18 |
| Austrian I, VI, VIII Corps | 14, 28, 15 | 27, 32, 23 |

## What the record says

- **A gun fires only when it has halted and unlimbered.** Before 1866 the inspecting officer timed
  Prussian batteries "between the order to halt and unlimber and the first shot": about 20 seconds
  (Hohenlohe p. 170). That is short beside the game's three-minute pulse, so it is not modelled.
- **II Corps fired from two positions, not on the road.** Its reserve came into action after half
  past nine south-east of Horenowes (ÖK pp. 268, 275). Five batteries fronted north against the
  Second Army until they were driven off, and two stayed at Maslowed to cover the retreat. All were
  back at Nedelist soon after two, "for the most part already without ammunition" (ÖK p. 319).
- **A covering battery halts to fire.** Battery 5 of IV Corps covered the others' retreat by taking
  up "several positions" between Maslowed and Chlum (ÖK pp. 320-321).
- **The Saxons counted every battery's rounds** (Saxon p. 296). Four rifled batteries of six guns
  fired 205 and 74 shrapnel (Heydenreich), 150 (Leonhardi), 602 (Walther) and 200 (Richter): 51 a
  gun. The smooth-bore batteries fired 478 between them, about 14 a gun, for want of targets within
  their reach. All told 1,709 rounds, 29 a gun.

## Changed

One rule, for every army (`_guns_limbered` in `scripts/combat.gd`): a unit's guns do not fire and
spend no shells while it is moving, and fire again where it halts. That goes for artillery, horse
batteries and the battery of a brigade alike. Rifles are not affected.

## Result

32 battles, the same seeds. Rounds by corps are from four battles.

| | Record | Before | After |
|---|---|---|---|
| Austrian rounds a gun | 69 | 94 | **69** |
| II Corps | 44 | 96 | 56 |
| III Corps | 104 | 131 | 116 |
| X Corps | 154 | 161 | 144 |
| Saxon rounds a gun | 29 | 70 | 39 |
| Prussians hit by guns | about 1,400; at most 3,400 | 4,620 | 4,120 |
| Prussia, all losses | 9,172 | 9,759 | **9,229** |
| First Army | 5,260 | 4,375 | 4,320 |
| of which II Corps | 1,256 | 555 | 536 |
| of which 7th Division | 2,120 | 2,199 | 2,190 |
| of which 8th Division | 751 | 766 | 750 |
| Second Army | 2,265 | 3,212 | 2,796 |
| Elbe Army | 1,647 | 2,172 | 2,114 |
| Austria, all losses | 42,812 | 40,327 | **41,082** |
| Saxony, all losses | 1,501 | 3,205 | 3,297 |
| Austro-Saxon losses for each Prussian | 4.8 | 4.6 | 4.9 |

The fall in Prussia's loss (530, give or take 405) is more than chance; Austria's and Saxony's
rises are not. The rounds were not tuned: the rule has no number in it.

Full results: `tests/history/koniggratz_1866_guns_on_the_move.md`.

## Open

- **A brigade that attacks takes its battery along, silent.** In the record IV Corps' brigades left
  theirs in line with the corps' reserve guns when they attacked (ÖK pp. 294-295). The game has one counter for both.
- **II Corps still fires a quarter too much.** Its guns open at eight in the game and after nine in
  the record, and Württemberg's battery fires 161 rounds a gun, nearly all it has.
- **The guns still hit too many Prussians**, though they now fire the right number of rounds.
  What is left is where the hits fall (outside the centre) and the harm beyond 2,200 m, which the
  trial of 1871 puts at a ninth and the game leaves whole.
- **Not touched by this:** the Prussian II Corps still loses 536 against 1,256, and Saxony twice
  its record.
