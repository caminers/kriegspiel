# Opponent AI in shipped chain-of-command / order-delay wargames

Research date: 19 December 2026. Source labels used below: **[DEV]** = developer's own statement; **[MODDER]** = someone who has worked in the game's AI code or data but is not the studio; **[PLAYER]** = forum user; **[PRESS]** = journalist or reviewer; **[2ND-HAND]** = a statement relayed by someone else. Dates are the source's publication date.

Coverage warning for the report writer: primary material was found for Command Ops (one 2007 developer interview), Scourge of War (2010 developer interview, the open-sourced AI repository, a 2018 modder thread), General Staff (developer blog 2017, interview 2021), Ultimate General: Gettysburg (developer post 2014), Grand Tactician (developer blog), HistWar (developer interview), Combat Mission (developer forum post 2007) and Total War (press article citing a developer talk). Nothing was retrieved for Radio General, John Tiller/WDS, Field of Glory II, Unity of Command, Decisive Campaigns, Pike and Shot, Pub Battles digital or Contact Front, and almost nothing on Flashpoint Campaigns' AI. Those are listed under Gaps, not filled from memory.

## 1. Command Ops / Airborne Assault / Conquest of the Aegean (Panther Games): how does the hierarchical planning AI work?

### Takeaway
By the developers' own description it is a rule-based expert system sitting on one generic "command processing" loop (receive orders → assess situation → develop plan → issue orders to subordinates → reassess) that every unit runs, with the senior on-map HQ taking its tasks from scenario objectives; nothing is scripted per scenario. It is the design most often named as the state of the art for this genre, but the detailed internals (O'Connor's 2007 presentation, the manual's AI section) could not be retrieved in this session.

### Cited Findings
- [DEV, 21 Feb 2007] The AI is "essentially an expert system based on a set of rules", built on "a core command processing system which models the orders/planning/reaction and reassessment process". — [PlayDome interview with Panther Games](https://www.playdome.hu/cikk/26977/panther_games_interview)
- [DEV, 21 Feb 2007] Each unit "can receive orders, assess its situation, develop plans, issue orders to subordinates" and then reassess; each unit is "aware of its situation (terrain, friendly units and enemy units around it...)". — [PlayDome interview](https://www.playdome.hu/cikk/26977/panther_games_interview)
- [DEV, 21 Feb 2007] The senior unit on the map (the "onMapBoss") gets its orders from scenario objectives / side tasks and has special code to "assess and cull the side objectives"; otherwise "any unit can become the onMapBoss". — [PlayDome interview](https://www.playdome.hu/cikk/26977/panther_games_interview)
- [DEV, 21 Feb 2007] Asked how scenarios are scripted: "We don't. All our AI is generic" (works regardless of scenario, map or forces). — [PlayDome interview](https://www.playdome.hu/cikk/26977/panther_games_interview)
- [DEV, 21 Feb 2007] Design began in 1995; a small time step was chosen deliberately because "Only with a small time interval could you simulate the effects of the Boyd cycle" (OODA loop); there were "a number of false starts before we developed a satisfactory command system". — [PlayDome interview](https://www.playdome.hu/cikk/26977/panther_games_interview)
- [DEV, 21 Feb 2007] Planned additions at that time: player task options (ignore depot/artillery basing, ambush hold-fire, ignore stragglers) and letting subordinate commanders attack and bypass. The AI rules drew on both outside advisers and the designers' own experience. — [PlayDome interview](https://www.playdome.hu/cikk/26977/panther_games_interview)
- [Encyclopedia summary] The engine runs planning, movement and engagement in continuous time without hexes; the same AI manages subordinates on the player's behalf and can assemble and move troops by national doctrine; features include timing controls for coordinated tasks and order delays; per-task settings for aggression, rate of fire, loss tolerance, frontage/depth and eight formations. David O'Connor and Miquel Ramirez are credited as AI programmers. — [Wikipedia: Command Ops: Battles from the Bulge](https://en.wikipedia.org/wiki/Command_Ops:_Battles_from_the_Bulge); [Wikipedia: Panther Games](https://en.wikipedia.org/wiki/Panther_Games)
- [PRESS/peer opinion, 8 Mar 2010] AI developer William van der Sterren called the Airborne Assault planner the most advanced he knew of: it sets up and executes division and corps manoeuvres with "unit counts and complexity exceeding most academic problems", and he pointed to an O'Connor presentation from Canberra AIE 2007 that shows part of the implementation. — [GameDev.net thread](https://gamedev.net/forums/topic/563929-whats-the-absolute-state-of-the-art-for-planning-in-games/4615576)
- [PRESS] Defense News review by Michael Peck, August 2010, headlined "Battle smarts: Top-notch AI puts command sim ahead of the pack"; Armchair General (Jim Cobb, 27 Sep 2010) scored it 97%. Wikipedia gives the Peck date as 10 August 2010, though the cited URL embeds 24 August 2010. — [Wikipedia: Command Ops: Battles from the Bulge](https://en.wikipedia.org/wiki/Command_Ops:_Battles_from_the_Bulge)
- [Encyclopedia summary] Panther also sold the AI professionally: partner in an Australian defence simulation centre project (2007) and a 2010 scoping study for a course-of-action analyser for the Australian Defence Simulation Office. — [Wikipedia: Panther Games](https://en.wikipedia.org/wiki/Panther_Games)
- [PLAYER, Apr–May 2017] How the hierarchy behaves in play: ordering a division HQ makes the AI pass plans down the chain; brigade orders route through the division HQ; if the division HQ is lost a brigade HQ becomes boss by seniority and is overstrained; bypassing HQs to micromanage overloads the on-map boss's staff capacity and lengthens delays; with order delay switched off, staff capacity has no effect and micromanagement becomes the better play. — [Steam: "High level HQ's"](https://steamcommunity.com/app/521800/discussions/0/1318836262663681605/)
- [PLAYER, 10 Jul 2017] Reported reaction times: about 20 minutes for an individual unit, "at least 45 minutes" when orders go through higher tiers; stopping is fast but restarting movement "takes long"; order delay therefore favours the side that attacks first, because the defender's reactions "suffer from order-delay". — [Steam: "Share your tactical insights!"](https://steamcommunity.com/app/521800/discussions/0/1456202492168938757/)
- [PLAYER criticism, 2017] One player never delegates to HQs, finding it costly in lives, and says the AI handles terrain and elevation poorly; another reports mediocre results from AI-run brigade assaults; another notes a top-level "defend" order ignores high-ground and river benefits. — [Steam: "High level HQ's"](https://steamcommunity.com/app/521800/discussions/0/1318836262663681605/)

### Inferences
- The key architectural idea is that there is **one** planning loop reused at every echelon, for both sides, and for the player's own subordinates. The enemy AI is then just "an on-map boss with scenario objectives as its orders". For our game this maps directly onto "the AI army commander issues orders through the same pipeline".
- Because the enemy pays the same order delay, the system has a built-in, non-cheating difficulty lever (delay setting) and a built-in weakness (slow reaction to surprise). The player reports above suggest the delay must stay on for the hierarchy to matter at all.
- The developer's "assess and cull the side objectives" implies the top-level AI's first job is choosing which objectives to pursue with the force available, not finding a path to all of them.

### Gaps
- The Command Ops 2 manual's AI section, O'Connor's Canberra AIE 2007 presentation, and his Matrix forum posts as "Arjuna" were not retrieved (panthergames.com was unreachable; searches returned no forum posts). So there is no sourced detail here on attack-plan structure (forming-up point, assault/reserve/fire-support groups), reassessment triggers, replanning cost, or how enemy intel ageing feeds the planner.
- No developer statement was found on whether the enemy AI reads only reported/aged contacts. The 2007 interview does not mention fog of war or cheating.
- No published critical review of the enemy AI was retrieved; the criticisms above are a handful of player posts.

## 2. Scourge of War: Gettysburg / Waterloo and Take Command: 2nd Manassas (NorbSoftDev): how do AI commanders decide?

### Takeaway
It is a reactive, layered system: each level sets stances and destinations for the level below (army → corps → division → brigade → battalion), divisions pick from a playbook of about 60 "schemas", and per-officer personality from the order-of-battle file shifts choices with a lot of randomness. There is no persistent plan, which is the main criticism from people who have read the code. The Waterloo AI source is now public under MIT licence.

### Cited Findings
- [DEV, 30 Nov 2010] Jim Weaver: "the A.I. was really designed to react to some extent unpredictably"; it is computationally heavy because it keeps "thinking about things and checking things and looking around". — [PCWorld interview](https://www.pcworld.com/article/499065/gettysburg_unplugged_norbsoftdev_on_how_scourge_of_war_gettysburg_thinks.html)
- [DEV, 30 Nov 2010] Personality traits for each general come from the OOB files; the historical temperament is a baseline with random variation around it; an aggressive general ordered to defend will probably still leave his position and attack. — [PCWorld interview](https://www.pcworld.com/article/499065/gettysburg_unplugged_norbsoftdev_on_how_scourge_of_war_gettysburg_thinks.html)
- [DEV, 30 Nov 2010] Bad AI moves are defended as historical: "You can find historical examples of real generals doing some remarkably boneheaded things." Historical scenarios add scripting on top of the AI. — [PCWorld interview](https://www.pcworld.com/article/499065/gettysburg_unplugged_norbsoftdev_on_how_scourge_of_war_gettysburg_thinks.html)
- [DEV, 30 Nov 2010] Courier-only "grognard" play (view and command tied to your commander) is "the hardest mode to play in"; it began as a player mod for Take Command: Second Manassas and the interface was not originally designed for it. — [PCWorld interview](https://www.pcworld.com/article/499065/gettysburg_unplugged_norbsoftdev_on_how_scourge_of_war_gettysburg_thinks.html)
- [DEV repository] NorbSoftDev has published the Waterloo AI as source: `SowAiInf` (battle AI: officer orders, infantry/cavalry/artillery behaviour) and `SowCampAI` (campaign AI), MIT licence, loaded as DLLs so modders can replace them. From engine 1.022 the orders, stances and division strategies live in data files (`orders.csv`, `stance.csv`, `playbook.csv`); there are timers for division courier orders, help requests and brigade wheels. — [GitHub: NorbSoftDev/AI-Waterloo](https://github.com/NorbSoftDev/AI-Waterloo)
- [MODDER, 20 Apr 2018] "Uncle Billy" (author of the KS mod, who says he rewrote most of the AI code) on the levels: battalions have no strategy and only react to threats; the brigade AI needs a stance, which governs facing flank attacks, engagement distance, formation, skirmishers and reserves, and gives battalions destinations; the division AI gives brigades stances, decides reserves and when to use them, and gives general destinations when attacking; the corps AI gives divisions stance and destination and sends reserves to units requesting help, and is "fairly simplistic". — [Kriegsspiel News forum: "Deciphering the AI system"](https://kriegsspiel.forumotion.net/t2043-deciphering-the-ai-system)
- [MODDER, Apr–May 2018] Division strategy selection is "very much random", weighted only slightly by the division commander's personality; the plan is fixed once the enemy is seen; in the stock game stances mostly change reaction distance. — [Kriegsspiel News forum](https://kriegsspiel.forumotion.net/t2043-deciphering-the-ai-system)
- [MODDER, 23 Apr 2018] Stock stance-table values: skirmisher companies 0 (Hold / Hold at all costs), 2 (Defend), 4 (Probe), 6 (Attack / All-out attack); engagement-distance multipliers moving/stationary from 1/1 (Hold) through 1.1/1.5 (Defend), 2.3/4.1 (Probe), 2.6/4.8 (Attack) to 2.6/5.3 (All-out attack). — [Kriegsspiel News forum](https://kriegsspiel.forumotion.net/t2043-deciphering-the-ai-system)
- [2ND-HAND, Apr 2018] "Mitra" (role not confirmed) relayed by a player: there are 60 tactical schemas selected by stance and commander "style"; base reaction distance about 150 yd infantry, 300 yd cavalry, 1,500–1,800 yd artillery, scaled by stance. Uncle Billy disputes Mitra on one point: division commanders do override player-set brigade stances, "It happens frequently." — [Kriegsspiel News forum](https://kriegsspiel.forumotion.net/t2043-deciphering-the-ai-system)
- [MODDER, 20 Apr 2018] Chain-of-command rule: a corps commander will not change orders already given to a division's brigades; a brigade commander may modify his orders if he sees a bigger threat or is heavily engaged; orders that bypass the chain can be overridden by the intermediate commander. — [Kriegsspiel News forum](https://kriegsspiel.forumotion.net/t2043-deciphering-the-ai-system)
- [Outside expert, 2018] Ezra Sidran, having looked at the code, called it "reactive" and said it reminded him of his own 1986 UMS code. — [Kriegsspiel News forum](https://kriegsspiel.forumotion.net/t2043-deciphering-the-ai-system)
- [PLAYER, 15 Apr 2018] Stance behaviour as players describe it: All-out attack fights until routed with little regard for integrity (a command can "fight itself to destruction") and gets distracted by nearby enemies; Attack commits what the AI judges necessary; Probe avoids committing the whole force; Hold pulls back before being destroyed; Hold to the last does not. A subordinate's stance is not always inherited (division on attack, some brigades on defend or reserve). — [Steam: "Corps and Army Command"](https://steamcommunity.com/app/369390/discussions/0/3288067088096039670/)
- [PLAYER criticism, 2018] An AI corps (D'Erlon) could not be made to advance; the "None" stance let a commander choose All-out attack and destroy a brigade; short reaction ranges leave infantry no time to form square; the manual does not explain the stances. — [Steam: "Corps and Army Command"](https://steamcommunity.com/app/369390/discussions/0/3288067088096039670/); [Kriegsspiel News forum](https://kriegsspiel.forumotion.net/t2043-deciphering-the-ai-system)

### Inferences
- The SoW structure (stance + destination passed down, schema playbook at division, help requests upward, reserves released by the parent) is the closest shipped analogue to our army > corps > division > brigade tree, and its source is readable under MIT. It is worth reading for the data layout (`stance.csv`, `playbook.csv`) even though its decision logic is criticised.
- The recurring failures (random schema choice, no memory of a plan, stalls, self-destruction on the most aggressive stance) all trace to the absence of a plan object that persists and is reassessed. That is the gap Command Ops fills.
- Stances work well as the *vocabulary* between echelons (a small ordered set from all-out attack to hold-to-the-last, each mapping to concrete thresholds). They work badly when they are the *whole* of the AI.

### Gaps
- No NorbSoftDev statement was found on how the army-level AI picks objectives, or on whether AI-to-AI orders travel by courier with delay (the repository mentions a division courier-order timer, which suggests they do at that level, but this was not confirmed).
- The repository page shows no dates beyond a 2026 footer; I did not read the source files themselves.
- Nothing specific to Take Command: 2nd Manassas was retrieved beyond the courier mod's origin.

## 3. General Staff: Black Powder (Ezra Sidran / Riverview AI): the MATE / TIGER tactical AI

### Takeaway
Sidran splits tactical AI into "reading the battlefield" and building a course of action: unit positions are turned into lines with a minimum spanning tree, combined with 3D line of sight and weapon range-of-influence, then tested for attributes such as anchored or open flanks, and an open flank triggers a turning or envelopment plan. The published detail is strongest on perception; the course-of-action algorithms are mostly in slide images, and whether the shipped game delivers them was not verified.

### Cited Findings
- [DEV, 27 Oct 2017] Tactical AI is divided into "analyzing – or reading – the battlefield and acting on that information" by constructing a course of action (COA). — [General Staff blog, Computational Military Reasoning Part 1](https://www.general-staff.com/computational-military-reasoning-tactical-artificial-intelligence-part-1/)
- [DEV, 27 Oct 2017] Perception pipeline: "3D Line of Sight with Range of Influence" (weapon range and accuracy at distance) plus a minimum spanning tree (Kruskal's algorithm) over unit positions to derive lines and frontages. — [Part 1](https://www.general-staff.com/computational-military-reasoning-tactical-artificial-intelligence-part-1/)
- [DEV, 27 Oct 2017] "Once TIGER / MATE has detected an 'open' or unanchored flank it will then plot a Course of Action (COA)" for a turning or an envelopment manoeuvre. The anchored-flank attribute was validated with double-blind surveys of subject-matter experts on Antietam and Chancellorsville; "some battlefields exhibit this attribute and others don't". — [Part 1](https://www.general-staff.com/computational-military-reasoning-tactical-artificial-intelligence-part-1/)
- [DEV, 27 Oct 2017] TIGER is "an unsupervised machine learning program" that classifies battlefield snapshots by attributes; its classifications were "statistically indistinguishable" from the experts' (one-sided Wald test, p = 0.0001). The work was DARPA-funded and the thesis, "TIGER: An Unsupervised Machine Learning Tactical Inference Generator", is linked from the post. — [Part 1](https://www.general-staff.com/computational-military-reasoning-tactical-artificial-intelligence-part-1/)
- [DEV, 9 Nov 2017] Part 3 covers frontage analysis and the penetration and infiltration manoeuvres; grouping algorithms can "calculate the optimum part of OPFOR's frontage to set as the Schwerpunkt". The five canonical offensive manoeuvres are taken from a U.S. Army field manual. — [Part 3, via the course-of-action tag page](https://www.general-staff.com/tag/course-of-action/)
- [DEV, 12 Feb 2021] On scripting: "You can't write 'set piece' AI for situations that haven't been created yet"; because users build scenarios, the AI has to be general-purpose. — [Tally-Ho Corner interview](https://tallyhocorner.com/2021/02/interview-ezra-sidran/)
- [DEV, 12 Feb 2021] "Offense is harder." Defence is described as simple: get between the enemy and their objective, take high ground, protect your flanks. All five offensive manoeuvres are said to be implementable as algorithms. — [Tally-Ho Corner interview](https://tallyhocorner.com/2021/02/interview-ezra-sidran/)
- [DEV, 12 Feb 2021] Stated intentions, not shipped facts: the AI would "learn from every time it 'plays' a simulation" using TIGER's unsupervised learning. Asked whether it would react to cavalry nearing a battery or wagon, he answered "I certainly hope so." — [Tally-Ho Corner interview](https://tallyhocorner.com/2021/02/interview-ezra-sidran/)
- [DEV, 12 Feb 2021] Orders go by courier with delay; in simulation mode the sender's leadership value affects relay speed and the receiver's leadership affects how and when it responds. Full fog of war limits the player to what the commander could see. He said he would be "willing to license the AI or work with other wargame developers". — [Tally-Ho Corner interview](https://tallyhocorner.com/2021/02/interview-ezra-sidran/)

### Inferences
- The reusable part for us is the perception layer, which is cheap and deterministic: build the enemy's line from reported contacts with a spanning tree, find its two ends, test each end for an anchor (impassable terrain or a friendly unit within its range of influence), and score the gap. This runs fine on reported (fog-of-war) contacts, since it only needs positions.
- The unsupervised-learning classifier is not needed to get the flank-detection benefit; the attribute tests stand alone.
- Sidran's "defence is easy, offence is hard" matches the failure pattern in every other game surveyed: static defence is acceptable everywhere, attacks are where AIs break.

### Gaps
- Interior lines, restricted avenues of attack and retreat, slope, and the exact anchored-flank algorithm are named on the blog but their content was not retrieved (Part 2 and the DARPA slides were not read; the slides are images). The thesis itself was not read.
- I found no independent review of how the released General Staff: Black Powder AI actually plays, so the design claims above are unverified against the shipped game.
- The two 2017 posts and the 2021 interview pre-date release; treat capability statements as intent.

## 4. Other games covered briefly

### Takeaway
Three patterns recur: designer-authored plans executed by a reactive unit AI (Combat Mission), a generic real-time evaluator with personality thresholds (Ultimate General, Total War's GOAP), and a three-tier commander/group/unit split with stances (Grand Tactician, HistWar). Each has a characteristic failure that players report.

### Cited Findings
**Ultimate General: Gettysburg (Game-Labs, Nick Thomadis)**
- [DEV, post dated 19 Feb 2014 on ModDB, crediting an original blog post of "6/1/2014"] Nine AI commanders in three tiers: Cautious / Opportunist / Risky; Defensive / Balanced / Offensive; Cunning / Dynamic / Determined. Cautious prefers artillery fire to taking ground; Risky is "an all-out attacker" exploitable for not keeping reserves; the top tier has "virtually no major weaknesses". — [ModDB: Game Features: AI](https://www.moddb.com/games/ultimate-general-gettysburg/features/game-features-ai)
- [DEV, 2014] Difficulty comes from personalities with different decision thresholds, not stat bonuses: "Because AI does not use cheats it also uses the same LoS that player has." The AI is "not scripted", uses goal-oriented action planning with real-time re-evaluation, forms continuous firing lines, looks for weak spots, and keeps reserve lines in larger battles; flanking emerges from building a wider line than the player can match. — [ModDB: Game Features: AI](https://www.moddb.com/games/ultimate-general-gettysburg/features/game-features-ai)

**Grand Tactician: The Civil War**
- [DEV, blog post dated 18 Oct, year not shown] Three levels: the army commander sets strategy from relative size, combat efficiency and reinforcements and, depending on his attributes, will assault, outmanoeuvre, defend or withdraw, reacting to events "though with a delay"; "AI groups" (usually corps or divisions) each fight as one line of battle along a line of operation and can merge; a "micro-AI" runs brigades. On offence it tries to turn unanchored flanks and assaults if it cannot; on defence it refuses threatened flanks. Stances are screen / defend / attack / assault. Commander feuds cause delayed or disobeyed orders. — [Grand Tactician blog: Battle AI](http://www.grandtactician.com/thecivilwar/blog/articles/battle-ai)
- [PLAYER, Oct 2021] Complaint: AI columns march "right into the teeth" of a deployed defence and lose 2–3 thousand men before reforming; worse on Very Hard than Hard. A reply speaking for the team said "AI units running into player's defense lines is in focus for improvement in 1.02", and noted that making AI groups smaller to stop the player flanking them caused engagements "in too small groups". Players disagree on whether the AI pays full order delay. — [Steam: "Order Delay Issues with AI?"](https://steamcommunity.com/app/654890/discussions/4/3112542578523575702/)

**HistWar: Les Grognards (Jean-Michel Mathé)**
- [DEV, interview at a URL dated 13 Nov 2006] Three AI levels: Grand Tactical (solo play only) which "works out the tactics, builds its own army organization" and periodically re-evaluates; Corps AI which "manages the corps organization according to the orders it has received" (front-line deployment, replacing broken units from reserve) and "must strictly observe player's orders"; Regimental AI following doctrine. Division and brigade levels were added later at players' request. A corps "will be informed of the failure of its order only by the absence of its execution." — [Flash of Steel interview](https://flashofsteel.com/index.php/2006/11/13/developer-interview-jean-michel-mathe/)

**Combat Mission (Battlefront)**
- [DEV, 13 Feb 2007] The scenario designer writes up to five AI plans per side; "one Plan is chosen semi-randomly and used". Plans assign groups to routes and behaviours; "The actual tactical moves and decisions the unit makes are left up to the TacAI." Battlefront says "This is not a script in the traditional FPS/RTS sense", and that the gain over the earlier engine is that "you can actually instruct specific units to go in a certain way through a certain place". — [Battlefront forum: "Major bone: AI planning tools"](https://community.battlefront.com/topic/75346-major-bone-ai-planning-tools/)
- [PLAYER, May–Jun 2020] Static defence plans work; attack and active-defence plans often fail; the AI operates "blindly or by clockwork"; "Unless I am mistaken the AI makes no threat assessment"; "Map size is the enemy of making coherent AI orders". Players ask for more trigger types (casualties, unit spotted, ammunition). — [Battlefront forum: "AI plans and a more responsive AI"](https://community.battlefront.com/topic/137031-ai-plans-and-a-more-responsive-ai/)

**Total War (Creative Assembly)**
- [PRESS, 12 Feb 2018, citing a Creative Assembly conference talk] Empire moved battle AI to goal-oriented action planning; "The GOAP implementation within Total War was ambitious but struggled on launch with Empire, requiring patching and updating". Rome II's campaign AI used Monte Carlo tree search but "is only capable of looking one turn ahead before starting random playouts" and at launch took minutes per turn. — [Game Developer: The AI of Total War, Part 3](https://www.gamedeveloper.com/design/revolutionary-warfare-the-ai-of-total-war-part-3-)

**Graviteam Tactics: Mius-Front**
- [PLAYER only, 2022–2025] Accusations that the AI cheats (artillery finding hidden units) are answered by other players: "Player and AI have the same abilities"; AI artillery is aimed at objectives and known positions with unobserved fire and is "overall far inferior" to a skilled player's. No developer post was on the page. — [Steam: "Cheating AI, omnipotent artillery"](https://steamcommunity.com/app/312980/discussions/0/3463858197673218639/)

**Flashpoint Campaigns**
- [DEV, 17 Oct 2025] Robert Crandall said an earlier design was dropped partly because "getting the computer player to play the Arab forces realistically led to, well, unexciting outcomes during playtests", and lists "far more advanced computer player skills" among Cold War's improvements. — [Tally-Ho Corner interview](https://tallyhocorner.com/2025/10/flashpoint-campaigner-robert-crandall-interviewed/)
- [PRESS, 16 Oct 2025] The game models each side's command cycle separately: "the turn lengths for each player can vary independently of each other." — [Strategy and Wargaming interview](https://strategyandwargaming.com/2025/10/16/11-questions-for-robert-crandall-from-flashpoint-campaigns-cold-war-developer-interview/)

### Inferences
- Grand Tactician's "AI group = one line of battle on a line of operation" is a useful intermediate object between the army plan and brigades for a black-powder battle: it is the unit the army AI reasons about, and it can be a corps, a division, or a merged body.
- The Grand Tactician thread documents a concrete trade-off: fewer, larger groups are easy to outflank; many small groups attack piecemeal. Group size should follow the frontage the enemy presents, not be fixed.
- HistWar's "the corps only learns an order failed by its non-execution" is the honest fog-of-war treatment for the AI's own side, and is what a courier pipeline produces anyway. The AI commander needs timeouts on expected reports.
- Crandall's remark is a reminder that a historically faithful passive opponent can be dull; personality should be tunable per scenario.

### Gaps
- Not researched, no sources: Radio General, John Tiller / WDS, Field of Glory II, Pike and Shot, Unity of Command, Decisive Campaigns, Pub Battles digital, Contact Front, digital Kriegsspiel umpire programs. Search results surfaced a Steam thread titled "How's the AI?" for [Unity of Command](https://steamcommunity.com/app/218090/discussions/0/648812916848847840/) and a Battlefront thread titled "Passive attacking AI" for [Combat Mission](https://community.battlefront.com/topic/138176-passive-attacking-ai/page/2/); neither was read.
- Graviteam: no developer description of the operational or tactical AI was found.
- Flashpoint Campaigns: no description of how the computer player plans or whether it pays the command-cycle delay.
- The Grand Tactician blog post's year is not shown on the page. The Ultimate General source dates conflict (ModDB posting 19 Feb 2014; "6/1/2014" for the original, which reads as 6 January 2014 in day/month order, my interpretation).
- Total War: the battle-AI detail (how GOAP goals map to unit groups) is in Parts 1–2 of the cited series, which were not read.

## 5. Which designs are praised as the best non-cheating wargame AI, and which are considered failures?

### Takeaway
Command Ops is the one design that both a professional AI developer and the defence press singled out, for generic hierarchical planning at division and corps scale. The documented failures elsewhere are consistent: no persistent plan (Scourge of War), clockwork plans with no threat assessment (Combat Mission), piecemeal or column-into-the-guns attacks (Grand Tactician), and ambitious planners that shipped broken (Empire: Total War).

### Cited Findings
- Praise, Command Ops: an AI developer in 2010 called its planner the most advanced he knew of, handling "unit counts and complexity exceeding most academic problems". — [GameDev.net thread](https://gamedev.net/forums/topic/563929-whats-the-absolute-state-of-the-art-for-planning-in-games/4615576)
- Praise, Command Ops: Defense News headline "Top-notch AI puts command sim ahead of the pack" (Aug 2010); the engine and its AI are cited by Peter Perla (Center for Naval Analyses, 2009) and Philip Sabin (King's College London, 2010). — [Wikipedia: Panther Games](https://en.wikipedia.org/wiki/Panther_Games)
- Praise (self-reported), Ultimate General: Gettysburg: personalities instead of bonuses, same line of sight as the player. — [ModDB](https://www.moddb.com/games/ultimate-general-gettysburg/features/game-features-ai)
- Failure, reactive-only: Scourge of War strategy selection "very much random"; corps AI "fairly simplistic"; code called "reactive" by Sidran. — [Kriegsspiel News forum](https://kriegsspiel.forumotion.net/t2043-deciphering-the-ai-system)
- Failure, suicidal attack: SoW All-out attack lets a command "fight itself to destruction". — [Steam: SoW Waterloo](https://steamcommunity.com/app/369390/discussions/0/3288067088096039670/). Grand Tactician vanguards lose 2–3 thousand marching into a deployed line. — [Steam: Grand Tactician](https://steamcommunity.com/app/654890/discussions/4/3112542578523575702/)
- Failure, passivity: an AI corps in SoW Waterloo that would not advance. — [Steam: SoW Waterloo](https://steamcommunity.com/app/369390/discussions/0/3288067088096039670/). Flashpoint's realistic-but-"unexciting" computer player. — [Tally-Ho Corner, 2025](https://tallyhocorner.com/2025/10/flashpoint-campaigner-robert-crandall-interviewed/)
- Failure, no threat assessment: Combat Mission AI "blindly or by clockwork". — [Battlefront forum, 2020](https://community.battlefront.com/topic/137031-ai-plans-and-a-more-responsive-ai/)
- Failure, over-ambitious planner at launch: Empire: Total War GOAP "struggled on launch". — [Game Developer, 2018](https://www.gamedeveloper.com/design/revolutionary-warfare-the-ai-of-total-war-part-3-)
- Even the praised design has detractors: some Command Ops players prefer to micromanage because delegated HQ attacks cost more and the AI uses terrain poorly. — [Steam: "High level HQ's"](https://steamcommunity.com/app/521800/discussions/0/1318836262663681605/)

### Inferences
- Ranking by evidence found: (1) Command Ops for architecture; (2) General Staff / MATE for battlefield reading; (3) Grand Tactician and Ultimate General for black-powder line-of-battle behaviour and personalities; (4) Scourge of War for the stance/playbook data model and courier plumbing, with its decision layer as the cautionary example.
- A sensible synthesis for our game: Command Ops' single plan/assess/order/reassess loop at every HQ; MATE-style flank and frontage analysis feeding the army and corps "assess" step; SoW-style stances as the order vocabulary; Ultimate General-style personality thresholds mapped onto our existing commander traits.

### Gaps
- "Best non-cheating AI" rests on two endorsements from 2010 and Wikipedia's summary of the press; I found no recent comparative review, and no head-to-head assessment of these games' AIs.
- No source was found reporting poor reserve use or missing flank awareness as a named failure of a specific game beyond the items above.

## 6. How do these games handle scripted vs dynamic planning, fog of war, difficulty without cheating, personalities, reserves, coordinated attacks, and retreat?

### Takeaway
The games with user-made or many scenarios go fully generic (Command Ops, General Staff, Ultimate General); Combat Mission stays designer-planned and pays for it in responsiveness. Personalities are implemented as thresholds or weights on a common decision process, and reserves are owned and released by the parent formation. Sourced detail on AI fog of war, coordinated attack timing and retreat rules is thin.

### Cited Findings
**Scripted vs dynamic**
- Fully generic: "We don't. All our AI is generic." — [Panther Games, 2007](https://www.playdome.hu/cikk/26977/panther_games_interview). "You can't write 'set piece' AI for situations that haven't been created yet." — [Sidran, 2021](https://tallyhocorner.com/2021/02/interview-ezra-sidran/). "Not scripted" — [Ultimate General, 2014](https://www.moddb.com/games/ultimate-general-gettysburg/features/game-features-ai)
- Hybrid: Scourge of War adds scenario scripting for historical authenticity over a reactive AI. — [PCWorld, 2010](https://www.pcworld.com/article/499065/gettysburg_unplugged_norbsoftdev_on_how_scourge_of_war_gettysburg_thinks.html). Combat Mission: up to five designer plans, one picked semi-randomly, unit-level AI executes. — [Battlefront, 2007](https://community.battlefront.com/topic/75346-major-bone-ai-planning-tools/)

**Fog of war and not cheating**
- Ultimate General claims the AI "uses the same LoS that player has". — [ModDB, 2014](https://www.moddb.com/games/ultimate-general-gettysburg/features/game-features-ai)
- HistWar's corps AI learns of a failed order "only by the absence of its execution". — [Flash of Steel](https://flashofsteel.com/index.php/2006/11/13/developer-interview-jean-michel-mathe/)
- Order delay for the AI: one Grand Tactician player says "The AI has order delays same as player" and sees enemy couriers; another says it gets slightly better delay when engaged; unconfirmed by the developer. — [Steam: Grand Tactician, 2021](https://steamcommunity.com/app/654890/discussions/4/3112542578523575702/)
- Difficulty by handicap can backfire: a Grand Tactician player saw fewer suicidal vanguards after dropping from Very Hard to Hard. — [Steam: Grand Tactician, 2021](https://steamcommunity.com/app/654890/discussions/4/3112542578523575702/)

**Personalities**
- Thresholds on a shared evaluator, nine named commanders in three skill tiers. — [Ultimate General, 2014](https://www.moddb.com/games/ultimate-general-gettysburg/features/game-features-ai)
- Per-general traits from the OOB file as a baseline with random variation; aggressive generals may attack when told to defend. — [PCWorld, 2010](https://www.pcworld.com/article/499065/gettysburg_unplugged_norbsoftdev_on_how_scourge_of_war_gettysburg_thinks.html)
- Army commander's attributes select assault / outmanoeuvre / defend / withdraw; feuds between commanders delay or override orders. — [Grand Tactician blog](http://www.grandtactician.com/thecivilwar/blog/articles/battle-ai)
- In SoW the personality weighting on strategy choice is reported as slight compared with the dice. — [Kriegsspiel News forum, 2018](https://kriegsspiel.forumotion.net/t2043-deciphering-the-ai-system)

**Reserves**
- SoW: the division decides its reserve and when to use it; the corps keeps reserves and sends them to units that request help (there is a help-request timer in the AI source). — [Kriegsspiel News forum](https://kriegsspiel.forumotion.net/t2043-deciphering-the-ai-system); [GitHub: AI-Waterloo](https://github.com/NorbSoftDev/AI-Waterloo)
- HistWar: the corps AI replaces fleeing front-line units from reserve and relocates rallied units. — [Flash of Steel](https://flashofsteel.com/index.php/2006/11/13/developer-interview-jean-michel-mathe/)
- Ultimate General: reserve lines in battles of more than about 30 units a side; the "Cunning" personality holds back on day one to hit tired troops later; "Risky" is beatable because it keeps too few reserves. — [ModDB, 2014](https://www.moddb.com/games/ultimate-general-gettysburg/features/game-features-ai)

**Coordinated multi-formation attacks**
- Command Ops exposes timing controls for coordinated tasks and plans division and corps manoeuvres. — [Wikipedia: Command Ops](https://en.wikipedia.org/wiki/Command_Ops:_Battles_from_the_Bulge); [GameDev.net, 2010](https://gamedev.net/forums/topic/563929-whats-the-absolute-state-of-the-art-for-planning-in-games/4615576)
- Grand Tactician: groups arriving from different directions merge into one body; smaller groups led to piecemeal engagement. — [Grand Tactician blog](http://www.grandtactician.com/thecivilwar/blog/articles/battle-ai); [Steam, 2021](https://steamcommunity.com/app/654890/discussions/4/3112542578523575702/)
- MATE: choose the manoeuvre (envelopment, turning, penetration, infiltration, frontal) from the enemy's frontage and flank state, and compute the Schwerpunkt. — [General Staff blog, 2017](https://www.general-staff.com/tag/course-of-action/)

**When to retreat**
- Grand Tactician: the army commander may "withdraw from the field" based on relative size, efficiency and reinforcements. — [Grand Tactician blog](http://www.grandtactician.com/thecivilwar/blog/articles/battle-ai)
- SoW: retreat is encoded per stance (Hold pulls back before destruction; Hold to the last and All-out attack do not), with a fallback morale threshold in the stance table. — [Steam: SoW Waterloo](https://steamcommunity.com/app/369390/discussions/0/3288067088096039670/); [Kriegsspiel News forum](https://kriegsspiel.forumotion.net/t2043-deciphering-the-ai-system)
- Command Ops: loss tolerance is a per-task setting. — [Wikipedia: Command Ops](https://en.wikipedia.org/wiki/Command_Ops:_Battles_from_the_Bulge)

### Inferences
- Our game lets users write free-text orders and will have many battles, so the generic route is the right one; a designer "opening plan" per scenario (as in Combat Mission and SoW's historical scripting) is still worth supporting as the army AI's initial intent, to be reassessed by the generic loop.
- Non-cheating difficulty levers that the sources support: order-delay length, staff capacity, personality thresholds (commitment and withdrawal), reassessment interval, and quality of battlefield reading. None requires extra information or combat bonuses.
- Retreat is best expressed twice: a loss-tolerance on each order (Command Ops, SoW stance) and an army-level withdrawal test (Grand Tactician).
- Reserves should be a named role in the parent's plan with explicit release conditions (help request from a subordinate, flank threat, exploitation), since every game that handles reserves at all does it at the parent level.

### Gaps
- No developer source in this session states plainly that its AI plans only from reported, aged contacts. The Ultimate General line-of-sight sentence is the nearest. This matters for our "no cheating" requirement and needs further digging (Command Ops manual, Panther forum posts).
- No sourced numbers for reassessment intervals, replanning penalties, or reserve-release thresholds in any game.
- Coordinated attack timing (how H-hour is set across formations with different courier delays) is not described in any source retrieved.
