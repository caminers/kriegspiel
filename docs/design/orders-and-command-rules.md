# Kriegspiel orders and command rules (v0.1)

Dec 8, 2026 · Chris

## Purpose and design pillars

The player is an army commander who wins by writing good orders, not by moving counters. Once orders leave headquarters, the simulation (standing in for the Kriegspiel umpire) carries them out through subordinates who see less, know less and sometimes disagree.

1. **Command, not control.** The player directly moves only their own headquarters and escort. Everything else acts on written orders.
2. **Orders take time.** Every order travels by courier, telegraph or signal, and arrives late, garbled or not at all.
3. **Subordinates have minds.** Each commander reads the order through their own traits, their nation's doctrine and what they can see.
4. **Freedom is a dial.** The player chooses how much latitude to give, from a bare objective to a step-by-step plan, and lives with the result.
5. **Information is partial.** The player sees only what their own staff and reports tell them, with delays.
6. **Rules live in the simulation.** Like Verdy du Vernois' free Kriegspiel, the game resolves outcomes from expert judgement encoded as tables and traits, hidden from the player but explainable after the battle.

**Player seats.** The player can take the army commander's seat (Moltke or Benedek at Königgrätz) or a corps commander's. A corps commander receives orders from an AI superior under the same rules: the orders arrive late, carry a freedom level, and the player chooses whether to comply, exceed, query or substitute, with the superior's trust reacting to the result. A later campaign mode lets the player start at lower levels of command and be promoted as the wars and battles progress, so every rule here must work at any echelon from brigade upward.

**Reading this draft.** Text marked **\[GUESS\]** is my proposal with no firm source behind it, usually a number to tune in playtesting. Marked **\[ASK\]** is a choice I need Chris to make. Everything else follows the historical sources or is a direct design consequence of them.

## Historical basis

The game takes its structure from Reisswitz and its judgement model from Verdy du Vernois, with Moltke's mission-type command as the thing being simulated.

| Source | What it gives the game |
| --- | --- |
| Georg von Reisswitz the younger, *Anleitung zur Darstellung militairischer Manöver mit dem Apparat des Kriegs-Spieles* (1824) | Topographic map at about 1:8,000, blocks to scale for frontage and depth, 2-minute game turns, written orders to an umpire, dice tables for fire and melee, hidden movement |
| Wilhelm von Tschischwitz and later editions (1860s) | Revised loss and movement tables used by the Prussian army in the 1866 era |
| Julius von Verdy du Vernois, *Beitrag zum Kriegsspiel* (1876) | Free Kriegspiel: an experienced umpire judges results instead of rolling dice; play focuses on orders, reports and decisions |
| Jacob Meckel, *Anleitung zum Kriegsspiel* (1875) | A middle path between rigid tables and pure umpire judgement |
| Moltke, *Verordnungen für die höheren Truppenführer* (1869) | Directive command: tell subordinates what to achieve and why, leave how to them, expect initiative |

The game follows the **rigid-to-free spectrum** as a design choice. Combat, movement and courier timing use Reisswitz-style tables the code can compute. Command behaviour uses a Verdy-style judgement model: weighted choices driven by traits and situation, not a single die roll. **\[GUESS\]** that this split is the right one; it keeps outcomes explainable while letting commanders feel human.

Sources are cited from memory for this first version and need checking before anything is quoted in game text. **\[ASK\]** Do you own or want me to find the English translation of Reisswitz (Bill Leeson, 1983) to tie tables to the original?

## Time, scale and the live move

The battle runs continuously in simulated time with limited pauses or none, so orders are written while the clock runs. Internally it advances in fixed ticks so results are deterministic and replayable.

| Item | Proposal |
| --- | --- |
| Internal tick | 1 minute of battle time **\[GUESS\]** (Reisswitz used 2 minutes) |
| Speeds | Limited or no pause, 1x (1 battle minute per real second), 4x, 16x **\[GUESS\]** |
| Map scale | 1 hex or grid cell = 100 m for Kriegspiel feel; Königgrätz field about 20 by 15 km **\[GUESS\]** |
| Smallest manoeuvre unit | Battalion (infantry), squadron pair or regiment (cavalry), battery (artillery) |
| Smallest commanded unit | Brigade, with battalions following brigade orders automatically |
| Counter shape | Elastic rectangle: frontage and depth drawn to scale from formation and strength |

**The live move loop**

1. **Plan.** The player writes orders to commanders directly below them (corps or division at Königgrätz).
2. **Transmit.** Each order becomes a courier, telegraph message or signal with a computed travel time and a chance of delay, loss or capture.
3. **Receive and interpret.** On arrival the commander reads the order against what they can see, their traits and their freedom level, and forms an intent.
4. **Cascade.** That commander issues their own orders downwards, which also take time.
5. **Execute.** Units move, deploy and fight using table-based resolution each tick.
6. **Report.** Commanders send reports upward on events (contact, losses, objective taken, need help), which also travel by courier.
7. **Repeat.** The player sees only reports that have arrived plus what HQ can see directly, and adjusts.

**\[ASK\]** Should the player be able to see the true battlefield at all (a “god view” toggle for learning), or strictly only reported information as in the real Kriegspiel?

**Views.** The player has two views: the reported picture, built only from what HQ sees and what reports have arrived, and a true view of the battlefield. **\[GUESS\]** that the true view should be a scenario setting that both sides agree on in player-versus-player games, since it removes the fog of war. **Modes.** Player against player with the computer as umpire, and player against AI, are both supported.

## Orders

An order is a structured message built from a small set of parts, so the simulation can interpret it and the player can write it quickly.

**Writing orders.** The first build tries free-text orders: the player types an order in plain language, as in the original Kriegspiel, and the game parses it into the parts below and shows its reading back before the courier leaves. If free text proves unreliable in testing, the fallback is a structured form with menus and map clicks that fills the same parts. With limited or no pause, order entry has to be fast either way. **\[GUESS\]** that the parser should show its reading for confirmation rather than send silently.

**Parts of an order** (Verdy's five-paragraph style, simplified)

| Part | Example | Required? |
| --- | --- | --- |
| Situation | “The enemy holds the Swiepwald and Maslowed in strength.” | Optional, but raises understanding |
| Intent (why) | “Hold the Austrian centre until the Crown Prince arrives on their flank.” | Required at freedom level 3 and above |
| Task (what) | Hold, Attack, Advance to, Screen, Reconnoitre, Withdraw to, Support, Reserve | Always |
| Objective | A map point, area, line or enemy unit | Always |
| Constraints | Route, timing (“not before 10:00”), boundaries, forbidden actions | Optional |
| Steps | An ordered list of waypoints and sub-tasks | Only at freedom level 1 and 2 |
| Report back | When to report: on contact, hourly, on completion | Optional |

**Chain of command.** Orders normally go one level down. The player may skip a level (army to division) but the skipped commander is not informed unless copied, and loses some cohesion and goodwill **\[GUESS\]**.

**Transmission**

| Method | Speed | Risks | Availability |
| --- | --- | --- | --- |
| Mounted orderly | About 12 km/h over open ground, slower through woods and crowds **\[GUESS\]** | Lost, killed, captured, wrong unit found | Always |
| Staff officer | Same speed, but can explain the order on arrival | Raises understanding; HQ has a limited number | Limited by staff size |
| Field telegraph | Near-instant between fixed stations | Only between connected HQs; wire cut | Prussia 1866 had little at tactical level **\[GUESS\]** |
| Bugle, drum, flag | Instant within sight or earshot | Misheard in noise | Brigade and below only |

**Fog of war.** An order is written against the situation as the player believes it to be. If the ground has changed by the time it arrives (objective already lost, enemy moved), the receiving commander must decide what the order now means. That gap is where most of the drama comes from.

## Freedom levels

Every order carries one of five freedom levels, chosen by the player, that sets how much the subordinate may decide for themselves.

| Level | Name | Player specifies | Commander may | Best with | Risk |
| --- | --- | --- | --- | --- | --- |
| 1 | Detailed steps (*Befehl*) | Routes, timings, formations, each sub-task | Nothing beyond self-defence | Weak or unreliable commanders; tightly timed plans | Stalls the moment reality differs from the plan; heavy courier load |
| 2 | Directed task | Task, objective, route or timing | Choose formation and tactics | Average commanders | Slow to react to flank threats |
| 3 | Mission (*Auftrag*) | Task, objective and intent | Choose route, timing and method | Capable commanders | May reach the goal in a way that upsets neighbours |
| 4 | Directive (*Direktive*) | Intent and a general area or axis | Choose their own objectives within intent | Strong corps commanders operating at distance | May pick a fight the player did not want |
| 5 | Free hand | Intent only | Act entirely on own judgement | Detached wings out of contact | Effectively an independent ally |

**How the level interacts with the commander**

- Each commander has a **comfort band** of freedom levels set by nation and personal traits. Prussian corps commanders in 1866 sit around 3 to 4; Austrian around 1 to 2 **\[GUESS\]**.
- An order **below** the band frustrates an able commander: they obey, but initiative drops and they stop reporting opportunities.
- An order **above** the band overloads a cautious commander: decision delay rises and they fall back on the safest reading.
- The player can always send a level 1 order to anyone. It is the most predictable and the slowest.
- A commander with no current order, or whose order has become impossible, acts on their **standing instruction**: a default set per army before battle (for example “march to the sound of the guns” or “hold and await orders”).

## Order styles: mission orders versus step-by-step orders

The two styles are different bets about where knowledge sits. A step-by-step order bets that the commander writing it knows best and that the situation will hold still. A mission order bets that the man on the spot will know more by the time it matters. The five freedom levels are points along this one line, and choosing between them for each subordinate is the central skill the game teaches.

**What each style is made of**

|  | Step-by-step (*Befehlstaktik*, levels 1 and 2) | Mission (*Auftragstaktik*, levels 3 to 5) |
| --- | --- | --- |
| Core content | What to do, in what order, by which route, at what time | What to achieve and why |
| The “why” | Optional and often left out | Essential: the intent is the order |
| Length | Long: one line per step | Short: two or three sentences |
| Valid for | Until the first step fails | Until the intent itself is out of date |
| When reality differs | Commander halts and asks, or carries on into trouble | Commander adapts and reports |
| Courier traffic | Heavy: every change needs a new order | Light: reports flow up, few orders flow down |
| Coordination between units | Precise: timed, simultaneous attacks are possible | Loose: units arrive when they arrive |
| Predictability for the player | High | Low |
| Who carries the blame | The writer | Shared with the subordinate |
| Speed of reaction at the front | Slow: round trip to HQ | Fast: decided on the spot |

**What the game does with each**

| Rule | Step-by-step | Mission |
| --- | --- | --- |
| Understanding check | Penalty per step beyond three **\[GUESS\]**; each step can be misread separately | Bonus for a clear intent; one thing to misread, but a misread intent sends the whole formation wrong |
| Response check | Comply, Query, Delay or Partial only | All responses allowed, including Exceed and Substitute |
| Blocked step (bridge down, enemy on the route) | Unit stops at the last completed step and sends a query; waits for the round trip | Commander picks another way without asking |
| Unforeseen opportunity | Ignored unless a step covers it | Taken if it serves the intent, weighted by Initiative and Aggression |
| Unforeseen threat | Reacts only in self-defence | May turn to face it, hold back a reserve, or call a neighbour |
| Timing | Steps can carry clock times and units keep to them; “on signal” triggers come in a later version | Only a deadline or “as soon as possible”; start time drifts with Energy |
| Stale order (objective already lost or taken) | Carries on with the written steps | Recognises it and acts on the intent |
| Commander quality | Result barely depends on Skill | Result scales strongly with Skill, for better and for worse |
| Decision delay | Short for the receiver (nothing to decide), long for the writer | Longer for the receiver while they plan |

**Mixed styles.** Real orders were rarely pure, and the mixes are where good play lives. Conditional orders and timed plans are for a later version; the other four are in version 1.

| Style | What it is | Example | Use it when |
| --- | --- | --- | --- |
| Mission with limits | Level 3 or 4 plus one or two constraints | “Hold the Bistritz crossings. Do not cross to the east bank before noon.” | A capable subordinate needs one firm boundary |
| Steps with intent | Level 1 or 2 with the “why” stated | “March by Benatek to the wood's north edge and hold it, so that the enemy right stays fixed.” | A weaker commander should at least recognise when the plan has failed |
| Conditional order | An “if, then” branch written in advance | “If the Crown Prince's guns are heard to the north, attack Lipa at once.” | The trigger is predictable but the time is not |
| Timed plan | Several level 1 orders sharing a clock time or signal | Three brigades assault at 14:00 on the signal gun | A set-piece attack needs mass at one moment |
| Standing instruction | A default for when no order applies | “March to the sound of the guns.” | Before battle, for the whole army |
| Directive with a meeting point | Level 4 or 5 plus a place and time to converge | “Be on the enemy right flank near Chlum by early afternoon.” | A distant wing must arrive without supervision |

**The same order written both ways.** First Army, 06:00 on 3 July, to the 7th Division. Both texts are invented for illustration and are not the historical order, which sent the division over the Bistritz to concentrate at Cerekwitz.

*Step-by-step (level 1):* “7th Division will (1) cross the Bistritz at Sowetitz at 07:00; (2) occupy Benatek with one brigade by 07:45; (3) deploy its artillery north of Benatek; (4) advance one brigade to the north edge of the Swiepwald and halt there; (5) report and await orders.”

*Mission (level 3):* “The army attacks across the Bistritz at Sadowa. 7th Division covers the army's left and holds the enemy's right wing in place until Second Army arrives from the north. The Swiepwald is the key ground.”

Under the first order a By-the-book commander is at the wood's edge on time and stops there while the Austrians mass. Under the second, a commander like Fransecky goes into the wood and pulls two Austrian corps onto himself, which is what the army needed and nearly costs it the division. A cautious commander given the second order might stay behind the Bistritz and call that covering the left.

**Choosing a style.** Questions for the player to ask before sending an order, and for the after-battle review to ask of them:

1. How good is this commander, and what band is he comfortable in?
2. How long will the order take to arrive, and will the situation have changed by then?
3. Can I see what he will see? If not, he needs room to decide.
4. Does this action have to happen at the same time as another? If so, it needs times and steps.
5. If he does something unexpected, who else is exposed?
6. Can I afford the couriers and the staff time a detailed plan will cost for the rest of the day?

**National habits.** Prussian commanders expect mission orders and work best with them; given step lists they obey, lose initiative and report less. Austrian commanders in 1866 expect detailed dispositions from headquarters; given a bare mission, most wait or query, and the enterprising few act in ways headquarters did not want. This makes the two sides play differently from the same rules: the Prussian player manages too much initiative, the Austrian player too little and in the wrong places.

**Why this is the teaching core.** The game aims to be fun while teaching military history and how to think: managing people, leading, reasoning, planning and predicting. Each order is a prediction about the future and a judgement of a person, and the after-battle review shows both against what happened.

## Obedience and deviation

A commander never simply executes an order. On receipt, and again whenever the situation changes sharply, they pass through three checks: do I understand it, do I agree with it, and how fast do I act.

**Check 1: Understanding.** The chance the order is read as intended.

- Raised by: Staff quality, a stated intent, a staff officer delivering it, shared language and doctrine, a short simple order.
- Lowered by: long step lists, orders that contradict the visible situation, fatigue, being under fire, a garbled or late message.
- Failure gives a **misreading**: wrong objective of similar name or position, wrong time, or a task one step off (Attack read as Advance).

**Check 2: Response.** The commander compares the order with their own picture of the battle and picks one response. Weights come from traits; the freedom level caps which responses are allowed.

| Response | What the player sees | More likely when |
| --- | --- | --- |
| Comply | Order carried out as written | High Loyalty, order matches what they see, level 1 or 2 |
| Comply with judgement | Goal pursued by a different route, time or method | Level 3 and up, high Skill |
| Exceed | Goes beyond the objective to exploit an opening | High Aggression and Initiative, enemy visibly wavering |
| Query | Halts or continues the old task and sends a courier asking for confirmation | Low Initiative, order contradicts the situation, Austrian doctrine |
| Delay | Complies slowly: late start, long deployment | Low Energy, high Caution, poor relations with the sender |
| Partial | Commits part of the force and holds the rest | High Caution, threatened flank |
| Substitute | Abandons the order for an action they judge better, and reports it | High Initiative with low Loyalty, or the order has become impossible |
| Ignore | Carries on as before and reports nothing | Very low Loyalty, personal rivalry; rare |

**Check 3: Tempo.** Decision delay in minutes before the cascade of sub-orders starts: a base by echelon (corps 20, division 10, brigade 5 **\[GUESS\]**), scaled by Energy, Staff, freedom-level comfort and whether the HQ is under fire.

**Initiative without orders.** Each tick, an idle or unengaged commander may act on a trigger: sound of guns within earshot, a neighbour in trouble, an enemy flank exposed, own position turned. The chance uses Initiative and national doctrine. This is how Prussian divisions join a fight unasked and how an Austrian corps counter-attacks out of its assigned position.

**Relationship and trust.** Each commander tracks trust in the player. It rises when orders prove sound and falls after orders that got troops killed for nothing, skipped links in the chain, or repeated countermanding. Low trust shifts weights toward Query, Delay and Substitute. **\[GUESS\]** on including this at all in version 1; it can be switched off.

**Scope decisions.** Trust and relationships are left for a later version; version 1 uses traits and situation only. Commanders cannot be relieved or swapped during a battle. Random outcomes use Reisswitz-style dice tables.

**Explainability.** Every decision is logged with its inputs, so the after-battle review can say “Fransecky exceeded his order at 08:40 because Aggression 8, enemy seen withdrawing from Benatek, freedom level 3.” This plays the role of the umpire's debrief in Verdy's method.

## Commander attributes and individual traits

Each commander has eight attributes rated 1 to 10 and up to three named traits. Attributes drive the checks above; traits are exceptions that make a commander memorable.

| Attribute | Drives |
| --- | --- |
| Skill | Quality of the method chosen at freedom level 3 and above; tactical bonuses |
| Initiative | Acting without orders; Exceed and Substitute responses |
| Aggression | Preference for attack over hold; willingness to accept losses |
| Caution | Delay and Partial responses; reaction to flank threats (not simply the inverse of Aggression) |
| Loyalty | Comply versus Substitute and Ignore; reporting honestly |
| Energy | Decision delay, march tempo, recovery after a repulse |
| Staff | Understanding of orders, speed of the cascade, quality of reports and staff estimates |
| Leadership | Morale and rally of the troops under command, brigade break tests, bonus when leading in person (with a risk of being hit); see the combat rules doc |

**Example traits** **\[GUESS\]** on names and effects

| Trait | Effect |
| --- | --- |
| Marches to the guns | Large bonus to initiative when battle is audible |
| Lion (Steinmetz type) | Attacks on contact regardless of odds; ignores Query |
| By the book | Never exceeds; freedom comfort band capped at 2 |
| Courtier | Loyalty to the sovereign above the army commander; resents skipped chain |
| Rival of (name) | Delay and poor cooperation with that commander |
| Beloved by the troops | Morale bonus; units rally faster in his presence |
| Shaken | After a defeat earlier in the campaign: Caution up, Energy down |
| Engineer's eye | Better defensive positions and use of ground |
| Royal blood | Cannot easily be relieved; subordinates defer |

**Ratings for Königgrätz, 3 July 1866.** Names and commands follow the [Königgrätz order of battle](https://en.wikipedia.org/wiki/Battle_of_K%C3%B6niggr%C3%A4tz_order_of_battle). The evidence column records what each commander did, from the [History of War account](https://www.historyofwar.org/articles/battles_koniggratz.html) and the [Battle of Königgrätz article](https://en.wikipedia.org/wiki/Battle_of_K%C3%B6niggr%C3%A4tz). The numbers are my reading of that conduct and stay **\[GUESS\]** until playtested. Sk = Skill, In = Initiative, Ag = Aggression, Ca = Caution, Lo = Loyalty, En = Energy, St = Staff.

| Commander | Command | Sk | In | Ag | Ca | Lo | En | St | Le | Traits | Evidence from the day |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| **Prussia** |  |  |  |  |  |  |  |  |  |  |  |
| Helmuth von Moltke | Chief of the General Staff under King Wilhelm I (player seat) | 9 | 8 | 7 | 5 | 9 | 7 | 10 | 6 | Directive style | Refused to delay the attack to 4 July; sent the Crown Prince's orders overnight by mounted officers |
| Prince Friedrich Karl (staff: Voigts-Rhetz) | First Army | 7 | 8 | 7 | 5 | 6 | 7 | 7 | 7 | Royal blood | Issued his own attack orders and wrote to the Crown Prince before reporting to Moltke |
| Crown Prince Friedrich Wilhelm (staff: Blumenthal) | Second Army | 7 | 7 | 6 | 5 | 7 | 7 | 9 | 8 | Royal blood | Moved I Corps over the Elbe against Moltke's order on 1 July; on 3 July orders received about 04:00 went out by 05:00 |
| Herwarth von Bittenfeld | Elbe Army | 5 | 3 | 4 | 8 | 8 | 3 | 5 | 5 | By the book | Expected between 07:00 and 09:00; pulled his advance guard back about 10:00; attacked only from about 13:00 to 14:00 |
| Eduard von Fransecky | 7th Division | 8 | 8 | 8 | 4 | 8 | 9 | 7 | 9 | Lion, Beloved by the troops | Entered the Swiepwald about 08:30 and held it against two corps |
| Wilhelm Hiller von Gärtringen | 1st Guard Division | 7 | 9 | 8 | 3 | 7 | 8 | 6 | 8 | Marches to the guns | Led the Guard attack on Chlum after 13:00; village taken by 14:45; killed by a shell near Chlum later that afternoon (recalled, to check) |
| Adolf von Bonin | I Corps | 4 | 2 | 3 | 8 | 8 | 3 | 5 | 4 | By the book | Warned by Moltke's messenger but would not move without orders from Second Army; started 09:30 and arrived late |
| Karl von Steinmetz | V Corps | 7 | 9 | 10 | 2 | 5 | 9 | 6 | 8 | Lion | Marched two hours behind VI Corps as ordered and saw no fighting; rating rests on Nachod and Skalitz, not yet sourced |
| Louis von Mutius | VI Corps | 6 | 6 | 6 | 5 | 8 | 6 | 6 | 6 | None yet | Led the left column of Second Army; little recorded |
| **Austria and Saxony** |  |  |  |  |  |  |  |  |  |  |  |
| Ludwig von Benedek (staff: Henikstein) | North Army (player seat) | 5 | 4 | 5 | 8 | 9 | 5 | 4 | 7 | Beloved by the troops, Shaken | Asked the Emperor for peace on 1 July; weighed a counter-attack several times and never ordered it; led a regiment's counter-attack at Chlum in person |
| Tassilo Festetics | IV Corps | 5 | 7 | 6 | 4 | 5 | 6 | 5 | 7 | Substitutes own judgement | Judged his assigned position too weak and moved part of the corps into the Swiepwald; wounded in the morning |
| Anton Mollinary | IV Corps after Festetics | 6 | 8 | 8 | 3 | 5 | 8 | 5 | 7 | Substitutes own judgement | Ordered the counter-attack that retook much of the wood by 11:00 |
| Karl von Thun und Hohenstein | II Corps | 4 | 5 | 6 | 4 | 6 | 5 | 4 | 5 | Follows a neighbour | Fed a brigade into the Swiepwald fight; pulled back on Benedek's order about noon |
| Ludwig von Gablenz | X Corps | 8 | 7 | 7 | 5 | 8 | 8 | 6 | 8 | None yet | Held south of Sadowa, then fell back to the heights by Lipa and Chlum |
| Wilhelm von Ramming | VI Corps (reserve) | 7 | 6 | 7 | 5 | 8 | 7 | 6 | 7 | None yet | Sent against Chlum after 14:30; cleared Rosberitz and got no further |
| Archduke Ernst | III Corps | 4 | 3 | 4 | 7 | 8 | 4 | 4 | 4 | Royal blood, By the book | Held Lipa and Chlum; Chlum fell to the Guard by 14:45 |
| Leopold Gondrecourt | I Corps (reserve) | 5 | 5 | 6 | 5 | 7 | 6 | 4 | 6 | None yet | Took over after Clam-Gallas was beaten at Gitschin; little recorded |
| Crown Prince Albert of Saxony | Saxon Corps | 8 | 7 | 6 | 6 | 7 | 7 | 7 | 8 | Royal blood | Counter-attacked about 14:00, then withdrew from Problus in good order |

Le (Leadership) was added on 8 December 2026 as the eighth attribute. The scores are judgement from the same evidence as the other columns: high for commanders who steadied troops in person (Fransecky in the Swiepwald, Benedek at Chlum, Hiller with the Guard), low for those who stayed passive (Bonin, Archduke Ernst). Moltke scores only 6 because he led through staff work, not in front of troops. None are separately sourced yet.

Not yet rated for lack of evidence in the pages read: the Prussian 5th, 6th, 8th and 14th to 16th Division commanders, Prince August of Württemberg (Guard Corps), the cavalry commanders on both sides, and Austrian VIII Corps under Weber. Bonin and Herwarth show that Prussian doctrine did not make every Prussian commander enterprising, and Festetics and Mollinary show the reverse for Austria, so individual ratings must be able to override national traits.

## National traits

National traits are modifiers applied to every commander and staff of an army on top of individual ratings. They model doctrine, staff training and command culture, not national character. All values are **\[GUESS\]** for tuning.

| Trait | Prussia 1866 | Austria 1866 | Saxony 1866 | France 1870 | Bavaria and south German states |
| --- | --- | --- | --- | --- | --- |
| Freedom comfort band | 3 to 4 | 1 to 2 | 2 to 3 | 1 to 2 | 2 to 3 |
| Staff modifier | +2 (General Staff officers at every corps and division) | −1 (staff chosen by rank and favour; multilingual army) | 0 | −1 (improvised staffs, poor maps of own country) | 0 in 1866, +1 in 1870 under Prussian reform |
| Initiative without orders | High: “march to the guns” is expected | Low: wait for orders; deviation punished | Medium | Low at corps level, high at regiment level | Medium |
| Decision delay | ×0.8 | ×1.3 | ×1.0 | ×1.3 | ×1.1 |
| Order understanding | Bonus from shared doctrine | Penalty across languages (German, Hungarian, Czech, Italian and more) | Normal | Normal | Normal |
| Tactical doctrine | Fire and dispersal with the needle gun; company columns | Shock: closed battalion columns with the bayonet (*Stoßtaktik*) | Close to Austrian, steadier | Defensive fire from good positions with the Chassepot | Mixed; Podewils rifle in 1866 |
| Signature strength | Subordinates rescue a plan that has gone wrong | Excellent rifled artillery and brave infantry | Reliable, well led | Infantry rifle outranges the Prussians | Solid when well directed |
| Signature weakness | Subordinates start battles the commander did not want | Initiative shows up as disobedience at the worst moment | Tied to a slower ally | High command passive; corps do not support each other | Reluctant ally in 1866 |

**Notes for later wars.** Denmark 1864 and the minor German states of 1866 (Hanover, Hesse, Württemberg, Baden) fall just outside or at the edge of the 1865 to 1871 frame and get traits when their battles are built. In 1870 the German states fight under Prussian command and move toward Prussian values. French 1870 values split between the Imperial phase and the Republican armies after Sedan, which have high energy and poor staffs.

**\[ASK\]** National traits could be fixed per war or drift during a campaign as armies learn (Austria adopting dispersed tactics late in 1866). Fixed is simpler for the first battle.

## Worked example: the Swiepwald at Königgrätz

The fight for the Swiepwald shows every rule in this draft at work on both sides, which is why Königgrätz makes a good first battle. Times are approximate.

| Time | What happened historically | How the rules produce it |
| --- | --- | --- |
| Night of 2 to 3 July | With no telegraph link, Moltke sends mounted officers about 32 km overnight to the Crown Prince; they arrive about 04:00 and Second Army marches about 07:00 | Level 4 directive, carried by a staff officer (high understanding), hours of courier time across the map |
| About 08:30 | Fransecky's 7th Division pushes into the Swiepwald, further than a holding role needs | Level 3 order; Aggression 8 and Initiative 8 give an **Exceed** response |
| Morning | Festetics judges his assigned position too weak and moves part of IV Corps into the wood; after he is wounded Mollinary orders a full counter-attack, and a brigade of II Corps joins | Level 1 or 2 orders, but the Initiative and low Caution of Festetics and Mollinary trigger **Substitute**; Thun follows the neighbour in trouble trigger |
| Late morning | Dozens of Austrian battalions are drawn into the wood; the 7th Division is nearly destroyed but holds | Table-based combat; Fransecky's Beloved by the troops trait keeps units rallying |
| Around noon | Benedek orders both corps back to their original positions | New order travels by orderly; decision delay ×1.3; units must disengage under fire |
| Early afternoon | The Prussian Guard reaches Chlum through the gap before the Austrian right is re-formed | Hiller's Marches to the guns; Second Army arrives because the directive needed no further orders |

**What the player experiences.** As Moltke, the player sent one directive overnight and then spends the morning watching First Army bleed with no word from the Crown Prince. As Benedek, the player sees a strong position unravel because two corps commanders did what seemed right in front of them, and the recall order arrives too late.

## Guesses to confirm and open questions

These are the decisions that shape everything else; the rest of the **\[GUESS\]** marks are numbers for playtesting.

- [ ] **Player seat.** Decided: army commander or corps commander. A later campaign mode adds lower commands and promotion.
- [ ] **Information.** Decided: a true view of the battlefield is available alongside the reported picture.
- [ ] **Pause.** Decided: limited pauses or none.
- [ ] **Order writing.** Decided: try free-text orders first; fall back to the structured form if text does not work well.
- [ ] **Smallest commanded unit.** Decided: brigade.
- [ ] **Trust and relationships.** Decided: later, not in version 1.
- [ ] **Relieving commanders.** Decided: not during a battle.
- [ ] **Randomness.** Decided: Reisswitz-style dice.
- [ ] **Commander ratings.** Decided: yes, research them and replace the guessed numbers.
- [ ] **Multiplayer.** Decided: yes, player against player with the computer as umpire, and also player against AI.

## Sources

Opened and used for the commander ratings and the worked example: the three pages linked above the ratings table. Cited from memory and not yet opened or checked: Reisswitz (1824), Tschischwitz (1862 and later), Meckel (1875), Verdy du Vernois (1876), Moltke's *Verordnungen* (1869), and standard histories of 1866 such as Geoffrey Wawro, *The Austro-Prussian War* (1996) and Gordon Craig, *The Battle of Königgrätz* (1964).
