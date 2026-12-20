# Military/academic work on automated commander decision-making (CGF, COA generation, terrain analysis, LLM commanders)

Research date: 19 Dec 2026. Reading conventions used below:
- **[read]** = I fetched the page this session and the claim comes from it. **[listed]** = the URL came up in search and its title supports the claim, but I did not read the body.
- "Demonstrated" = a built system with reported experiments. "Proposal" = architecture/position paper.
- Fetch failures: CMU `hpsaa.pdf` (Glinton et al.), the AAMAS-2025 human-like agents PDF, the NPS Atlatl thesis PDF, `bytez.com` copy of arXiv 2408.13333, `github.com/MhrnMhrn/godot-local-llm` and Sidran's riverviewai.com blog (site down, DB error) could not be read. Nothing below relies on them except where marked [listed].

---

## 1. The military decision-making process as an algorithm, and how it has been automated

### Takeaway
The only pieces of the staff process that have been automated *and evaluated against human officers* are (a) expanding a commander's sketched COA into a detailed, synchronised plan with action-reaction-counteraction (CADET), (b) searching a parameterised COA space with a coarse wargamer as fitness function (FOX-GA), (c) predicting enemy moves with approximate game-tree search (RAID), and (d) classifying a tactical situation from computed features such as flanks and interior lines (TIGER). All of them rely on a cheap abstract combat model plus a terrain graph; none needs learning, and all are small enough for a hobby project.

### Cited Findings

**CADET (Kott et al.) — demonstrated, human-compared**
- CADET takes a high-level COA from the user and expands it by *interleaving* incremental planning, scheduling, routing, attrition/consumption estimation and adversary-reaction estimation, with **no backtracking**. [read] — [Kott et al., "Decision Aids for Adversarial Planning in Military Operations: Algorithms, Tools, and Turing-test-like Experimental Validation", arXiv 1601.06108](https://arxiv.org/pdf/1601.06108)
- Its adversarial component is Action-Reaction-Counteraction (ARC) expansion **capped at depth 3**; routing is Dijkstra; attrition is a modified Dupuy model. [read] — [arXiv 1601.06108](https://arxiv.org/pdf/1601.06108)
- The authors deliberately did **not** use game-theoretic search or Stilman's Linguistic Geometry (both cited), because those do not fit the requirement to follow a strategy the user has already defined. [read] — [arXiv 1601.06108](https://arxiv.org/pdf/1601.06108)
- Evaluation: 5 brigade-level scenarios, 9 judges (mostly serving Colonels/Lt Cols), blind grading 1–10. CADET products averaged 4.2 vs 4.4 for human staff products (SD ≈ 2.0, not statistically significant). Time: ≈0.4 person-hours per CADET product vs ≈16 person-hours for humans. A second experiment at Fort Leavenworth (two 8-officer teams) found comparable quality with the CADET team much faster. [read] — [arXiv 1601.06108](https://arxiv.org/pdf/1601.06108)
- Background/overview of CADET (Course of Action Display and Evaluation Tool). [listed] — [Wikipedia](https://en.wikipedia.org/wiki/Course_of_Action_Display_and_Evaluation_Tool)

**FOX-GA (Hayes & Schlabach) — demonstrated, only informally evaluated**
- A COA is a **36-bit chromosome encoding ten variables** (formation of subordinates, allocation of subordinates, priority of effort, …), giving ≈45 billion valid COAs. [read] — [Hayes & Schlabach, AAAI WS-98-02, 1998](https://cdn.aaai.org/Workshops/1998/WS-98-02/WS98-02-004.pdf)
- Fitness = average outcome of fighting each candidate against **six fixed scripted enemy COAs** in a coarse, force-ratio-based agent wargamer; user can pick enemy-oriented or terrain-oriented fitness. [read] — [same](https://cdn.aaai.org/Workshops/1998/WS-98-02/WS98-02-004.pdf)
- "Fixed niching" (variant of deterministic crowding): niches defined a priori by formation, so the final population contains *qualitatively different* COAs rather than near-duplicates. [read] — [same](https://cdn.aaai.org/Workshops/1998/WS-98-02/WS98-02-004.pdf)
- Speed on a 1998 Sun Ultra 1: 50 COAs (300 battles) per second; good COAs after ≈50 generations, best at 200–300. [read] — [same](https://cdn.aaai.org/Workshops/1998/WS-98-02/WS98-02-004.pdf)
- Limits: one scenario (mech brigade attacking mech battalion), enemy COAs fixed not generated, user evaluation only informal ("very promising"), detailed study still pending in 1998. [read] — [same](https://cdn.aaai.org/Workshops/1998/WS-98-02/WS98-02-004.pdf)
- Journal version exists (IEEE; U. Minnesota conservancy copy). [listed] — [conservancy.umn.edu](https://conservancy.umn.edu/items/e2066ce4-34e5-4f67-a578-860326a062c4)

**DARPA RAID — demonstrated (Phase I), with caveats**
- RAID (DARPA IXO) predicted enemy goals, deceptions, movements and positions in real time for battalion-and-below urban fights. Components: an Adversarial Reasoning Module (approximate game-theoretic methods, a Bayesian belief net from observed actions to goals/emotional state, "ghost agent" roll-outs), **Linguistic Geometry** search for movement prediction, and a Deception Reasoning Module. [read] — [Ownby & Kott, "Predicting Enemy's Actions Improves Commander Decision-Making", CCRTS 2006, arXiv 1607.06759](https://arxiv.org/pdf/1607.06759)
- Experiment: OneSAF Testbed, human Blue commander aided by either RAID or a 4-person expert staff, against a 5-person Red cell blind to which they faced. Nine paired runs: RAID 75.5 vs staff 72.3 (SD ≈ 10, "81% significance"). Human movement-prediction distance error ≈ 2× RAID's. Solution time max 300 s, average 120 s, 30-minute look-ahead. [read] — [arXiv 1607.06759](https://arxiv.org/pdf/1607.06759)
- Caveats stated in the paper: Phase I gave **both sides full information** (no fog of war); single 1 km × 1 km area; small sample; feint detection 4/9 vs 3/9 not significant. The paper is internally inconsistent (intro says 11 of 18 paired runs won; results section reports nine pairs). [read] — [arXiv 1607.06759](https://arxiv.org/pdf/1607.06759)
- The authors attribute RAID's edge largely to bookkeeping: it "did not forget" and tracked every fireteam. [read] — [arXiv 1607.06759](https://arxiv.org/pdf/1607.06759)

**DARPA Deep Green — programme concept; outcome not documented in sources read**
- Components: *Commander's Associate* (Sketch-to-Plan: commander draws a plan the system interprets; Sketch-to-Decide: shows options), *Blitzkrieg* (fast battlefield model projecting outcomes of the human's plan — does no planning itself), *Crystal Ball* (ranks projected futures by likelihood/utility/flexibility and updates from field reports). BAA-08-09 dates the solicitation to 2008. [read] — [Wikipedia "Deep Green"](https://en.wikipedia.org/wiki/Deep_Green)

**TIGER (Sidran) — demonstrated, validated against SMEs**
- PhD thesis, University of Iowa, 2009 (151 pp.). TIGER computes, from unit positions and terrain: **interior lines, restricted avenues of approach, restricted avenues of attack, slope of attack, weighted force relationships, anchored/unanchored flanks**. Building blocks: range of influence, optimal FindPath, ComputeGroupsByThreshold, ComputeGroupsByNumber. Situations are then classified with CLASSIT (Gennari, Fisher & Langley) unsupervised clustering. [read] — [Sidran, "TIGER: an unsupervised machine learning tactical inference generator", Iowa Research Online](https://iro.uiowa.edu/esploro/outputs/doctoral/TIGER-an-unsupervised-machine-learning-tactical/9983777242802771)
- Validation: three SME surveys; SMEs agree tactical situations have features allowing similar ones to be grouped; TIGER classified 20 historical + 5 hypothetical situations and matched SME choice in 4 of 5 tests (one-sided Wald, p = 0.0001). [read] — [same](https://iro.uiowa.edu/esploro/outputs/doctoral/TIGER-an-unsupervised-machine-learning-tactical/9983777242802771)
- Sidran's later MATE work and its use in the commercial black-powder game *General Staff* exist (blog tags "MATE", "COA"; Steam page; interviews). [listed — blog was down] — [riverviewai.com tag=mate](https://www.riverviewai.com/wordpress/?tag=mate); [Steam app 1128490](https://store.steampowered.com/app/1128490); [GrogHeads interview](https://grogheads.com/interviews/10699)

**Automated terrain analysis (IPB)**
- Forbus, Mahoney & Dill: carve the map into *qualitative regions* rather than uniform cells. Recipe: classify trafficability (impassable / restricted / unrestricted); compute a **Voronoi diagram of free space**; grow open regions from Voronoi junctions; remaining edges become **corridors** ("tubes"). Reported ≈6 s per map, computed once. Gives mobility corridors, avenues of approach, and recognisable ambush "funnels"; pathfinding then runs on the tube/open-area graph with soft costs for trafficability, visibility and fields of fire. [read] — [Forbus, Mahoney & Dill, "How qualitative spatial reasoning can improve strategy game AIs", AAAI SS-01-02 (2001; file name indicates a 2002 IEEE version)](https://www.qrg.northwestern.edu/papers/Files/QRG_Dist_Files/QRG_2002/ForbusMahoneyDill_IEEE2002.pdf)
- nuWar (Dunham, Forbus & Usher, AIIDE 2005): prototype sketch-based two-player wargame on nuSketch Battlespace. Players *only* act by sketching orders (assault, ambush…) with intent dialogs and timelines; each unit has a bot subordinate commander executing one of **19 task types** written in a modified SADL language, composed of a few primitives (move, follow path, occupy position, attack) with conditional branching on sensor data. Proof of concept in alpha; primitives hard-coded. [read] — [nuWar AIIDE-05](https://www.qrg.northwestern.edu/papers/Files/QRG_Dist_Files/QRG_2005/nuwar-AIIDE05.pdf)
- Grindle, Glinton, Giampapa, Owens & Sycara (CMU, HFES 2004): algorithms/tools automating IPB terrain analysis (key terrain, observation points, avenues of approach, cover/concealment, choke points), **compared against experienced intelligence analysts**. Abstract only read; algorithmic detail not available on the page. [read, abstract] — [CMU RI publication page](https://www.ri.cmu.edu/?p=9033)
- Burgess & Darken (NPS, ~2004): find avenues of approach by a simplified gas-diffusion simulation over Go / Slow-Go / No-Go cells with the enemy edge as source and the objective as sink; particles follow the gradient. Routes ≈13% longer than A* by travel time but more "human-looking"; took hours on the full NTC dataset; no human-subject validation. [read] — [Burgess & Darken, "Realistic Human Path Planning using Fluid Simulation"](https://faculty.nps.edu/cjdarken/pubs/Burgess_Darken_BRIMS04-v2.pdf)

**Recent (2026) state of automated COA planning**
- Park, Shim & Kim (Mar 2026) review public doctrine, map AI techniques to each stage of COA planning, and *propose* an architecture; they note that security restrictions make the real maturity of national systems impossible to judge. Proposal, not a tested system. [read, abstract] — [arXiv 2604.20862](https://arxiv.org/abs/2604.20862)

### Inferences
- A practical "MDMP as code" pipeline that the evidence supports for this game: (1) **one-off terrain pre-computation** per map — trafficability classes → Voronoi/medial-axis skeleton → corridor graph with widths (how many brigades abreast), chokepoints (river crossings at Königgrätz: Bistritz, Elbe bridges), and open regions (Forbus); (2) **situation features** on that graph each decision cycle — TIGER's list (anchored/unanchored flanks, interior lines, restricted avenues, slope of attack, weighted force ratio) is directly usable at brigade/corps scale and was validated on historical black-powder-era battles; (3) **COA as a small parameter vector** à la FOX-GA (formation/template, allocation of corps to main effort/supporting effort/reserve, axis per corps, timing); (4) **evaluate** each against a handful of enemy COAs with a coarse force-ratio model; (5) **expand** the winner CADET-style into per-subordinate tasks with timings, routes and one level of reaction/counteraction, which become the decision points/branches.
- CADET's design choice is important for us: the opponent commander should *commit to a strategy and elaborate it* rather than re-optimise every tick. That is cheaper and also looks more human.
- RAID's result suggests much of an AI staff's value is plain bookkeeping (never losing track of a contact), which under courier delay and fog of war must be *deliberately degraded* for a fair, believable opponent.
- nuWar's architecture (commander issues task + intent; subordinate bots execute from a small task vocabulary with conditionals) maps one-to-one onto "army AI writes orders, subordinate commander AI executes" and shows ~20 task types suffice for a prototype.

### Gaps
- I did not fetch a doctrinal source (FM 5-0 / ATP 2-01.3) this session, so the standard MDMP/IPB vocabulary in the task (OAKOC, decisive point, synchronisation matrix, decision support template) is not separately cited; the systems above implement subsets of it. No system I read automates the synchronisation matrix/DST explicitly beyond CADET's scheduled, synchronised plan output.
- Glinton et al.'s specific algorithms (the CMU `hpsaa.pdf` paper) could not be fetched; only the HFES abstract is confirmed. Whether they used Voronoi/medial-axis methods is **unverified** here (the confirmed Voronoi source is Forbus et al.).
- CoRaven, ModSAF/OneSAF behaviour libraries, and Stilman's own Linguistic Geometry publications: no source read this session beyond LG's role inside RAID. A DTIC report came up but was not read: [ADA460912](https://apps.dtic.mil/sti/pdfs/ADA460912.pdf).
- Deep Green's fate (I recall it was scaled back and partly transitioned c. 2010–2013, but found no source this session).
- Sidran's blog (MATE algorithms for flank detection etc., and how *General Staff* uses them) was offline; the thesis is the citable source. Worth retrying — it is the single most on-topic prior art (black-powder brigade-level AI).
- Automated key-terrain and engagement-area identification algorithms: nothing specific read.

---

## 2. Simulation-based COA evaluation; adversarial COA selection

### Takeaway
Every demonstrated system evaluates COAs by running a *much coarser and faster* model than the real simulation (force-ratio/Dupuy/Lanchester-class), against a small fixed set of enemy COAs or a shallow action-reaction-counteraction tree. Full game-theoretic treatment was tried (RAID) but only with perfect information and minutes of compute.

### Cited Findings
- FOX-GA: each candidate fights six scripted enemy COAs in a force-ratio wargamer; fitness = average. 300 abstract battles/second on 1998 hardware. Authors accept the accuracy-for-speed trade. [read] — [Hayes & Schlabach 1998](https://cdn.aaai.org/Workshops/1998/WS-98-02/WS98-02-004.pdf)
- CADET: attrition by modified Dupuy model inside the planner; adversary handled by ARC to depth 3, not by search over enemy plans. [read] — [arXiv 1601.06108](https://arxiv.org/pdf/1601.06108)
- RAID: approximate game-theoretic search with roll-outs; 120 s average / 300 s max per solution with a 30-minute look-ahead on a 1 km² problem, perfect information in Phase I. [read] — [arXiv 1607.06759](https://arxiv.org/pdf/1607.06759)
- Deep Green's "Blitzkrieg" = fast forward model projecting the commander's plan; "Crystal Ball" = compare incoming reports against projected futures to see which branch reality is on. [read] — [Wikipedia "Deep Green"](https://en.wikipedia.org/wiki/Deep_Green)
- Goodman, Risi & Lucas: a **fast, copyable forward model** lets statistical forward planning (MCTS, Rolling Horizon Evolution) work "out of the box" with no training; stochasticity inflates the branching factor and is a key reason minimax-style search suits wargames less than chess, with Monte-Carlo rollouts the usual workaround; under fog of war exact POMDP methods only work on toy problems, so practical systems **sample plausible hidden states**. Scripted tactics as the action space ("which script to use") cut search sharply. [read] — [Goodman, Risi & Lucas, "AI and Wargaming", arXiv 2009.08922 (2020)](https://ar5iv.labs.arxiv.org/html/2009.08922)
- RAND has used Colonel-Blotto-type games for force-allocation questions. [listed] — [RAND RR4397, "Findings on Mosaic Warfare from a Colonel Blotto Game"](https://www.rand.org/pubs/research_reports/RR4397.html)
- COA-GPT (2024) also evaluates LLM-written COAs by running them in a simulator (StarCraft II map), 10 sims per COA. [read] — [arXiv 2402.01786](https://arxiv.org/html/2402.01786v2)

### Inferences
- For ~130 brigades in continuous time, the realistic design is a **two-tier forward model**: a corps-level aggregate (strength, fatigue, position on the corridor graph, Lanchester/force-ratio attrition with terrain and weapon modifiers — e.g. needle-gun vs Lorenz) used for COA scoring, and the real engine only for execution. FOX-GA's numbers imply thousands of abstract evaluations per second are trivial today.
- FOX-GA's "average over six enemy COAs" is the weakest link: averaging rewards COAs that are fine on average but collapse against one enemy option. With an own-COA × enemy-COA payoff matrix (say 6×6 from the abstract model) one can cheaply compute maximin or a mixed-strategy equilibrium; sampling from the mixed strategy also gives replay variety. (This is my design inference; none of the sources read did it at this scale.)
- Under fog of war, follow Goodman et al.: evaluate against *sampled* enemy dispositions consistent with courier-delayed reports, not the true state. This also prevents the AI from "cheating".
- CADET's depth-3 ARC is a cheap source of **decision points/branches**: for each planned action, record the most damaging enemy reaction and the pre-planned counteraction with its trigger.

### Gaps
- No source read on formal game-theoretic COA selection (zero-sum matrix over COAs, mixed strategies) in an Army planning tool; the classical doctrine-based treatment (e.g. Haywood 1954 on military decision and game theory) was not retrieved.
- No published calibration of Lanchester/Dupuy-type quick estimates against a detailed sim at brigade scale was read.

---

## 3. RL and game-theoretic AI in wargames, 2018–2026, and why it is hard

### Takeaway
The survey literature is consistent: search/planning with a forward model and scripted action abstractions is robust across scenarios; deep RL has not been shown to generalise to unseen scenarios and needs enormous training budgets. For a one-developer, multi-scenario, offline game, RL for the commander is not practical.

### Cited Findings
- Features that make wargames hard for AI: action space, branching factor, number of decisions, state space, partial observability, information flow, stochasticity, win conditions, reward sparsity, adversarial opponents, **scenario and objective variability**, player asymmetry. [read] — [Goodman, Risi & Lucas 2020](https://ar5iv.labs.arxiv.org/html/2009.08922)
- "There is little work showing good performance with Deep RL on unseen environments"; substantive scenario changes would need retraining. Planning methods are "more robust in the case of scenario variability"; winning MicroRTS and GVGAI entries used search/planning with little direct RL. Recommendations headline "high-performance statistical forward planning". Explainability is "desirable rather than essential". [read] — [same](https://ar5iv.labs.arxiv.org/html/2009.08922)
- Cost datapoint: the autocurriculum-RL baseline in the COA-GPT study needed **112k battles (~70M timesteps, 35 workers)** for *one* small StarCraft II scenario, and the zero-shot LLM planner still beat it on mean reward. [read] — [arXiv 2402.01786](https://arxiv.org/html/2402.01786v2)
- RAND (Geist, Frank & Menthe, Jan 2024): AI is most attractive for repeated, zero-sum, force-on-force modelling with heavy computational adjudication and lots of digital data; least for one-off, innovation or seminar-style games. [read, summary page] — [RAND RR-A1722-4](https://rand.org/pubs/research_reports/RRA1722-4.html)
- RAND commentary (Worman & Rooney, Apr 2025): AI is reasonable for running many variations of a familiar game and for brainstorming/material generation; they argue against using AI to impersonate an adversary decision-maker in *analytic* wargames ("dangerous mirage of knowledge"). [read] — [RAND commentary](https://www.rand.org/pubs/commentary/2025/04/should-i-use-ai-in-my-wargame.html)
- DARPA Gamebreaker (Strategic Technology Office; complete): used AI on existing open-world video games to model game balance and find the parameters/tactics that most destabilise it. The official page gives no years, performers or results. [read] — [DARPA Gamebreaker](https://www.darpa.mil/research/programs/gamebreaker)
- NATO/Bundeswehr 2024 lessons paper: for the opposing force "reinforcement learning may suit adversary modelling better" than LLMs — an opinion, not a result. [read] — [STO-MP-SAS-192-14](https://publications.sto.nato.int/publications/STO%20Meeting%20Proceedings/STO-MP-SAS-192/MP-SAS-192-14.pdf)
- Existence of RL-on-hex-wargame work (bodies not read): Atlatl, a simple hex wargame for research at NPS — [github.com/brianwade1/atlatl-public](https://github.com/brianwade1/atlatl-public); hierarchical RL in Atlatl, "Mastering the Digital Art of War" (arXiv 2408.13333) — [ResearchGate](https://www.researchgate.net/publication/383428455_Mastering_the_Digital_Art_of_War_Developing_Intelligent_Combat_Simulation_Agents_for_Wargaming_Using_Hierarchical_Reinforcement_Learning); NPS thesis — [calhoun.nps.edu](https://calhoun.nps.edu/server/api/core/bitstreams/d617681f-1bdd-4c72-9479-e3a00cffdf5b/content); RL in Command: Modern Operations — [IEEE 10540085](https://ieeexplore.ieee.org/document/10540085/). [listed]

### Inferences
- RL's specific blockers for this project: every new battle (Königgrätz, then 1864/1870 scenarios) is a new distribution; the action interface is free-text orders with courier delay (very long credit-assignment horizon); and training would need a headless engine running many times faster than real time for millions of episodes. The analytic-wargame RAND caveats do not apply to an entertainment opponent, but the cost/generalisation ones do.
- The transferable idea from this literature is **action abstraction**: choose among scripted manoeuvre templates (frontal fix + flank, envelopment, defend line, delay, concentrate reserve) and search over template + parameters with rollouts in the abstract model.

### Gaps
- Could not read the Atlatl/HRL papers (fetch errors), so I cannot report whether RL agents beat scripted agents there or at what map size they stopped scaling. Flashpoint Campaigns RL work: nothing found.
- Gamebreaker performers/results: not on the official page; not searched further.
- No 2025–2026 result found showing RL commanding ~100+ units in an operational-level land wargame with fog of war on consumer hardware.

---

## 4. LLM commander agents, 2023–2026: results, failure modes, cost

### Takeaway
Demonstrated successes are narrow: an LLM given the full scenario as JSON can produce a sensible *initial* task allocation for a small force in seconds (COA-GPT), and LLMs are useful for generating content and narration. As autonomous opponents they are documented to be simplistic and over-aggressive, insensitive to persona instructions, prompt-sensitive, weak at spatial self-localisation, and slow. As of mid-2026 the open-ended (free-text, Kriegsspiel-like) setting is acknowledged to be barely studied.

### Cited Findings

**COA generation**
- COA-GPT (Goecks & Waytowich, DEVCOM ARL; NATO ICMCIS, Apr 2024). GPT-4-Turbo / GPT-4-Vision. Input: mission and terrain as text, **force list as JSON (unit id, type, side, position)**, optional COP image, doctrine excerpts in the system prompt. Output: JSON with several COAs, each a name, overview and a per-unit task allocation restricted to **two commands** (`attack_move_unit`, `engage_target_unit`). Run on a StarCraft II "Operation TigerClaw" map via PySC2. [read] — [arXiv 2402.01786](https://arxiv.org/html/2402.01786v2)
- Results: zero-shot COA-GPT beat the RL baselines on mean reward; best variant's mean was 3.4% below an expert human; **friendly casualties were higher** than baselines; COAs produced "within seconds". Two rounds of human text feedback raised reward and cut variance. [read] — [same](https://arxiv.org/html/2402.01786v2)
- Limits stated: a single command at episode start with **no mid-battle adjustment**; scripted, non-adaptive enemy; one scenario; near-deterministic sim. [read] — [same](https://arxiv.org/html/2402.01786v2)
- Command-Agent (Zhang et al., *Defence Technology* 56, online Sep 2025 / Feb 2026): OODA loop, DeepSeek-R1 as decision agent + a QLoRA-fine-tuned **Qwen2.5-7B** ("MCTool") that turns plans into tool calls, plus a vector knowledge base against hallucination; Unity digital twin with 2–8 UAVs. Reported: multi-model setup +41.8% integrated score over the single-agent system; knowledge base +16.8%; fine-tuned 7B model +5% execution efficiency over stock. Tiny scenario, authors' own metrics. [read, abstract-level] — [ScienceDirect](https://www.sciencedirect.com/science/article/pii/S2214914725002776)
- Other 2025–2026 items (not read): tactical wargame LLM agents (China, *J. System Simulation*) — [china-simulation.com](https://www.china-simulation.com/EN/10.16182/j.issn1004731x.joss.25-0298); AI-assisted generation of military training scenarios (I/ITSEC) — [arXiv 2511.07690](https://arxiv.org/pdf/2511.07690). [listed]

**LLMs as wargame players vs humans**
- Lamparth et al. (2024; AIES 2024 per later citations): 214 national-security experts in 48 teams vs GPT-3.5/GPT-4/GPT-4o in a two-move US–China Taiwan crisis game. High-level overlap but systematic deviations; LLM choice frequencies were statistically indistinguishable from humans for only about half of 21 actions. [read] — [arXiv 2403.03407](https://ar5iv.labs.arxiv.org/html/2403.03407)
- **Persona instructions had no significant effect**: describing simulated players as "strict pacifists" or "aggressive sociopaths", or changing backgrounds, did not change any model's choices. Simulated team discussion showed "farcical harmony" (short statements, little disagreement). Removing one briefing line changed GPT-3.5's choices materially (prompt sensitivity). [read] — [same](https://ar5iv.labs.arxiv.org/html/2403.03407)
- Rivera et al. (2024): eight LLM nation-agents (GPT-3.5, GPT-4, GPT-4-Base, Claude 2, Llama-2-70B-Chat), 27 actions; **all models escalated in hard-to-predict ways**, sometimes to nuclear use; the most escalatory/unpredictable was the one model without RLHF. [read, policy brief] — [Stanford HAI brief](https://hai.stanford.edu/policy/policy-brief-escalation-risks-llms-military-and-diplomatic-contexts)
- Bundeswehr Office for Defence Planning (Weller, Meltschack & Schwindling, NATO SAS-192, 2024): LLM as opposing force "stayed simplistic and disproportionately favoured military and aggressive actions"; outputs sometimes broke the required structure or answered conversationally; **response times slowed play**; GPT-3.5-Turbo was preferred over GPT-4 for consistency. What worked: generating game cards (with SME review) and an LLM "journalist" writing round-by-round articles that describe the opponent's moves indirectly. Advice: start with small, well-defined LLM use cases, not game-determining roles. [read] — [STO-MP-SAS-192-14](https://publications.sto.nato.int/publications/STO%20Meeting%20Proceedings/STO-MP-SAS-192/MP-SAS-192-14.pdf)

**State of the field, 2026**
- Matlin, … Riedl (Georgia Tech; v3 dated 31 Jul 2026; searches to 1 May 2026): scoping review of **223 studies**. Only ~20 (9%) have both creative players and creative adjudication ("Q-IV", the free-text Kriegsspiel-like case); of 63 military-wargame papers only 4 are Q-IV. 68% use fully autonomous agents, 8.5% keep a human in the loop. Failure modes catalogued: escalatory tendencies, unfaithful reasoning, prompt sensitivity, sycophancy, implicit world-state preferences, **long-context incoherence** — worse when one model both proposes actions and adjudicates. Named open-ended works: Hogan & Brennen 2024 ("Open-Ended Wargames with Large Language Models", i.e. IQT's Snow Globe), Griffin & Zhu 2024 (matrix gaming, Connections UK), Chen & Chu 2024, Hua et al. 2024 (WarAgent), Elbaum & Panter 2025, Payne 2026. [read] — [arXiv 2509.17192v3](https://arxiv.org/html/2509.17192v3)
- Riedl & Matlin position paper (2026): "AI Is Not Ready for Strategic Conflicts" — no new experiments; cites benchmark evidence (BALROG, GameBench, SPIN-bench, ZeroSumEval) that LMs do well on prescriptive tasks but worse on **open-ended planning where exploration matters**, and Yi et al. 2025 that LMs often fail to role-play villains convincingly; names "role collapse" and "failure of strategic imagination" among failure modes. [read] — [arXiv 2609.16189](https://arxiv.org/html/2609.16189)

**Spatial reasoning and latency with small local models**
- Jiwatode et al. (2026; Leibniz Univ. Hannover / SDU): Qwen3 at 0.6B/1.7B/4B/8B on 6×6–10×10 grid games rendered as text. Self-localisation was poor (smallest model failed entirely; accuracy rose with size); win rates ≈40% on the easiest levels falling to ≈12% on the hardest; agents often walked straight at the goal ignoring prerequisite sub-goals. "Thinking" mode raised mean win rate 0.08→0.43 but cost **≈86 s per step vs ≈0.5 s** without. Unparseable outputs occurred and were re-prompted. [read] — [arXiv 2607.22732](https://arxiv.org/pdf/2607.22732)
- Related benchmarks exist (not read): CivRealm — [arXiv 2401.10568](https://arxiv.org/html/2401.10568v1); DSGBench — [arXiv 2503.06047](https://arxiv.org/html/2503.06047v2); SC2Arena/StarEvolve — [arXiv 2508.10428](https://arxiv.org/pdf/2508.10428); "Stuck in the Matrix: Probing Spatial Reasoning in LLMs" — [arXiv 2510.20198](https://arxiv.org/html/2510.20198); SpatialText — [arXiv 2603.03002](https://arxiv.org/html/2603.03002v1). [listed]

### Inferences
- What worked in COA-GPT is exactly the regime where the LLM does *not* have to do geometry: units and objectives pre-digested to a JSON list, an action vocabulary of two verbs, one decision at t=0, a passive enemy. Our problem (130 counters, continuous re-planning under delayed, partial reports, an adaptive human) is outside anything demonstrated.
- The failures most damaging for our use: (1) **persona insensitivity** (Lamparth) — our commander-trait system (cautious Benedek vs aggressive Steinmetz) would not reliably show through an LLM's decisions, whereas it is trivial to express as weights in a symbolic planner; (2) **aggression bias/simplistic play** (Bundeswehr, Rivera); (3) **spatial self-localisation errors** even on 10×10 grids for ≤8B local models, with the fix (reasoning mode) costing over a minute per decision; (4) malformed output; (5) long-context incoherence over a multi-hour battle.
- Therefore, if an LLM is used at all, feed it *symbolic, pre-computed* situation facts (TIGER-style features and corridor-graph names), never raw coordinates, and let it choose only among validated options or write prose.
- The documented LLM *successes* in wargaming are all "soft" content: cards, scenario text, in-world news reports of enemy activity. The Bundeswehr "journalist" is the direct analogue of our courier reports/dispatches.

### Gaps
- Not read this session (rate limits/budget): Cicero (Diplomacy), TextStarCraft II, CivRealm, WarAgent, Snow Globe primary papers — so their specific numbers are not reported here. I found **no** 2025–2026 paper demonstrating an LLM writing operation orders that are then executed against a human in a Kriegsspiel-style umpired or computer-adjudicated land wargame with quantitative results; the 2026 scoping review's count (4 military Q-IV papers) is consistent with that being a real gap, not just a search miss.
- "Hallucinated units" specifically: no quantified result read; Command-Agent's knowledge base is motivated by hallucination but I did not see measured rates.
- API cost per game for cloud LLM commanders: no figures found in sources read.

---

## 5. Feasibility of a local/offline small LLM inside the game (late 2026), and the hybrid pattern

### Takeaway
Embedding a local model in a Godot 4 game is now routine engineering (maintained llama.cpp GDExtensions, grammar/JSON-schema-constrained output, CPU and Vulkan builds), but small models are only trustworthy for bounded text tasks. The supportable design is "symbolic planner decides; an *optional* LLM only rewrites the already-decided order/report into period prose", with templated text as the default so the game never depends on the model.

### Cited Findings
- **NobodyWho** (Godot asset): runs local LLMs in-game; licence **EUPL 1.2**; minimum Godot 4.5; v13.0.0 dated 29 Oct 2026; plugin download 362 MB (models extra). Vendor guidance: models of "a few hundred megabytes" manage dialogue, "a few gigabytes" for a fairly smart model. One user review (Aug 2026): reasonable speed with Gemma on a 2018 ThinkPad, but **GBNF grammar support "broken recently"**. [read] — [Godot Asset Store: NobodyWho](https://store.godotengine.org/asset/nobodywho/nobodywho/)
- **Chorus-LLM**: llama.cpp runtime as GDExtension; **MIT**; Godot 4.4+; Linux, Windows, macOS (Apple silicon); CPU, Vulkan, Metal; output constrainable by **JSON Schema or GBNF**; one model shared by many scheduled agents. Benchmark on RTX 4070 12 GB with gemma-4-E4B, 64 output tokens: ≈114 tok/s single request, ≈1,421 tok/s aggregate at 40 concurrent. No tagged releases (532 commits). Model weights not bundled and carry their own licences. [read] — [github.com/xarillian/chorus-llm](https://github.com/xarillian/chorus-llm)
- **llama.cpp**: `--seed` fixes the RNG for reproducible output with the same input and settings; `--temp 0` = greedy (always the most likely token); `--grammar`/`--grammar-file` (GBNF) and `--json-schema`/`--json-schema-file` constrain output. Documented caveat: restoring a cached prompt does not guarantee the same token sequence even with a fixed seed. The docs say nothing about determinism across hardware/backends/thread counts. [read] — [llama.cpp completion README](https://github.com/ggml-org/llama.cpp/blob/master/tools/completion/README.md)
- Small-model capability/latency: Qwen3 0.6–8B on tiny grid tasks — ≈0.5 s/step without reasoning, ≈76–86 s/step with reasoning; planning quality poor without it. [read] — [arXiv 2607.22732](https://arxiv.org/pdf/2607.22732)
- A 7B model fine-tuned with QLoRA for function calling was used as the *executor* (plan → tool calls) in Command-Agent, with the larger model doing the reasoning. [read] — [ScienceDirect](https://www.sciencedirect.com/science/article/pii/S2214914725002776)
- "Deterministic-first" pattern stated explicitly by a (very early, unproven) open-source NPC engine: all game logic by fixed rules and seedable; LLM only voices dialogue; anything the LLM proposes must be validated and applied by game code; NPCs not in focus are simulated by rules alone. Performance figures are targets only. [read] — [github.com/Siragudin/GameAI](https://github.com/Siragudin/GameAI)
- Other Godot llama.cpp bindings exist: [godot-local-llm](https://github.com/MhrnMhrn/godot-local-llm), [godot-llm](https://github.com/Adriankhl/godot-llm). [listed]

### Inferences
- **Determinism**: fixed seed + temp 0 gives run-to-run repeatability on *one* machine/build, but the docs give no cross-hardware guarantee (and floating-point differences between CPU/Vulkan/thread counts can plausibly flip a token). So for replays, multiplayer or regression tests, LLM output must **never feed back into simulation state**. If the LLM only decorates text whose semantic content is a structured order already produced by the planner, the sim stays bit-deterministic and the text can simply be stored in the save/replay.
- Round-trip risk: if AI orders are free text re-parsed by the built-in parser, LLM prose could be mis-parsed. Safer: the planner emits the structured order; the subordinate AI consumes the structure; text is display-only (or LLM text is accepted only if the offline parser parses it back to the identical structure, otherwise fall back to the template).
- Cost to players: +0.4–5 GB download, a few GB RAM, and on CPU-only laptops multi-second generation per dispatch — tolerable for courier messages (which are delayed anyway) but not for decision-making, where reasoning-mode latencies of a minute or more per decision are disqualifying.
- Licence: Chorus (MIT) is easier to combine with most open-source game licences than NobodyWho (EUPL 1.2, copyleft); model weights have separate terms and should be a user-side optional download rather than redistributed in the repo. (Licence compatibility with the project's own licence was not analysed.)
- This fits the owner's earlier "no online AI service, revisit later" position: ship v1 with zero LLM dependence; keep a narrow interface (`structured order/report → prose`) behind which a local model can be dropped in later.

### Gaps
- No published measurement of cross-platform token-level determinism for llama.cpp was found; the claim that it is not guaranteed is my inference from the docs' silence plus general floating-point behaviour.
- No benchmark read for late-2026 small models (Gemma 4, Qwen3, Phi, etc.) on CPU-only consumer hardware in tokens/s; the only figures are one RTX 4070 benchmark and one anecdotal 2018 laptop review.
- No source read evaluating small local models at *writing 19th-century-style military dispatches* or at faithful data-to-text (risk: the model adds or drops facts). Would need a quick in-house test.
- Specific model licence terms (Gemma terms of use, Apache-2.0 for Qwen, etc.) not verified this session.

---

## 6. What makes an artificial opponent feel like a believable human commander rather than an optimiser

### Takeaway
The directly relevant evidence points to structure rather than intelligence: commit to a recognisable plan built from human tactical concepts, elaborate it with limited look-ahead, act on imperfect/remembered information, and move along human-plausible routes. LLM role-play is *not* a demonstrated route to personality — persona prompts did not change decisions in the one large human-comparison study.

### Cited Findings
- CADET passed a "Turing-test-like" blind grading by serving colonels (4.2 vs 4.4) while using **no optimisation over strategies**: it elaborates a human-style COA with ARC depth 3 and no backtracking. Judges graded against "typical Army practice". [read] — [arXiv 1601.06108](https://arxiv.org/pdf/1601.06108)
- TIGER: human experts group tactical situations by a small set of features (flanks, interior lines, restricted avenues, slope, force ratio), and a classifier on those features matched expert judgement in 4/5 tests on historical battles. [read] — [Sidran 2009](https://iro.uiowa.edu/esploro/outputs/doctoral/TIGER-an-unsupervised-machine-learning-tactical/9983777242802771)
- FOX-GA's niching exists specifically so that the options offered look like *different plans* to a human, not parameter tweaks. [read] — [Hayes & Schlabach 1998](https://cdn.aaai.org/Workshops/1998/WS-98-02/WS98-02-004.pdf)
- RAID's advantage over human staff was partly that it "did not forget" and tracked everything — i.e. perfect bookkeeping is an identifiably non-human trait. [read] — [arXiv 1607.06759](https://arxiv.org/pdf/1607.06759)
- Burgess & Darken: shortest-time A* routes ignore real costs (turns, stops); diffusion-derived avenues are ≈13% slower but look like routes people choose (authors note this is not validated with human subjects). [read] — [Burgess & Darken](https://faculty.nps.edu/cjdarken/pubs/Burgess_Darken_BRIMS04-v2.pdf)
- Forbus et al.: reasoning over named qualitative regions (corridors, funnels) lets AI and player **communicate intent** in the same terms and avoids machine-like artefacts such as units funnelling into a tube. [read] — [Forbus, Mahoney & Dill](https://www.qrg.northwestern.edu/papers/Files/QRG_Dist_Files/QRG_2002/ForbusMahoneyDill_IEEE2002.pdf)
- LLM personas: "strict pacifist" vs "aggressive sociopath" descriptions produced no statistically significant behavioural difference; humans were less path-dependent than LLMs (P(aggressive in move 2 | de-escalatory in move 1) 0.65 for humans vs 0.73–0.86 for LLMs). [read] — [Lamparth et al., arXiv 2403.03407](https://ar5iv.labs.arxiv.org/html/2403.03407)
- LLM opponents in a real defence-planning game were judged simplistic and over-aggressive. [read] — [STO-MP-SAS-192-14](https://publications.sto.nato.int/publications/STO%20Meeting%20Proceedings/STO-MP-SAS-192/MP-SAS-192-14.pdf)
- LMs often fail to role-play antagonists convincingly (Yi et al. 2025, as cited). [read, secondary] — [arXiv 2609.16189](https://arxiv.org/html/2609.16189)
- Relevant literature exists but was not readable: "The Many Challenges of Human-Like Agents in Virtual Game Environments" (AAMAS 2025) — [ifaamas.org](https://www.ifaamas.org/Proceedings/aamas2025/pdfs/p1996.pdf); "Human-like AI in Strategy Games: Guided by Playstyle Profiling and Player Perception" (TU Delft thesis) — [repository.tudelft.nl](https://repository.tudelft.nl/record/uuid:6b85728c-e986-4f41-97a6-58f7e647818d). [listed]

### Inferences
- Design levers for believability that follow from the above (inference, not experimentally proven for this genre):
  1. **Plan commitment and inertia** — pick a COA, elaborate it, and change it only at pre-identified decision points or on a clear trigger; courier delay enforces this naturally.
  2. **Human vocabulary of plans** — a finite set of named templates (fix-and-flank, double envelopment, defence on a river line, concentric advance à la Moltke) so the player can *read* the AI's intent afterwards.
  3. **Bounded, lagged knowledge** — the AI plans on its own courier-delayed belief map with decaying confidence; no omniscient contact tracking.
  4. **Personality as planner parameters** — risk tolerance (maximin vs expected value over the COA matrix), reserve fraction, replan threshold, obedience/initiative of subordinates, reaction delay. This gives reliable, testable trait effects, which LLM persona prompts did not.
  5. **Plausible sub-optimality** — sample from the mixed strategy or a softmax over COA scores rather than argmax; use "natural" corridor routes rather than exact shortest paths.
  6. **Legible communication** — orders and reports in period prose that state intent (this is where an optional LLM or good templates contribute to the *feeling* of a human opponent).
- For 1866 specifically, historical friction (Benedek's passivity, Prussian corps commanders acting on own initiative, the Second Army arriving late) is better modelled as subordinate-AI traits interpreting orders than as army-level optimisation.

### Gaps
- No controlled player-perception study found for *operational-level wargame* opponents (what players actually perceive as human-like); the two most relevant documents (AAMAS 2025, TU Delft) could not be read.
- No source read on modelling specific historical commander personalities in CGF, or on deliberate error injection calibrated to human error rates in wargames.

---

## 7. Honest overall assessment: what is practical for a hobby-scale deterministic wargame

### Takeaway
The 1998–2009 symbolic systems are a better fit to this project than anything from the 2018–2026 RL or LLM waves: they are deterministic, cheap, scenario-general given a terrain pre-pass, and are the only approaches blind-validated against officers. LLM commanders remain a research topic with documented decision-quality and personality failures; an LLM is defensible here only as an optional prose layer.

### Cited Findings
- Validated-against-officers results exist for CADET (plan elaboration) and TIGER (situation classification); RAID (enemy prediction) only under perfect information. — [arXiv 1601.06108](https://arxiv.org/pdf/1601.06108); [Sidran 2009](https://iro.uiowa.edu/esploro/outputs/doctoral/TIGER-an-unsupervised-machine-learning-tactical/9983777242802771); [arXiv 1607.06759](https://arxiv.org/pdf/1607.06759)
- Search/planning with a forward model is more robust to scenario change than RL. — [Goodman, Risi & Lucas 2020](https://ar5iv.labs.arxiv.org/html/2009.08922)
- Best published LLM COA result is a one-shot plan for a small force vs a scripted enemy, with higher own casualties. — [arXiv 2402.01786](https://arxiv.org/html/2402.01786v2)
- Free-text, both-sides-creative LLM wargaming is <10% of a 223-paper literature as of mid-2026, and its failure modes are an active safety concern. — [arXiv 2509.17192v3](https://arxiv.org/html/2509.17192v3)
- Practitioners who tried LLMs as opposing force recommend confining them to small, well-defined supporting roles. — [STO-MP-SAS-192-14](https://publications.sto.nato.int/publications/STO%20Meeting%20Proceedings/STO-MP-SAS-192/MP-SAS-192-14.pdf)

### Inferences
- Recommended stack (synthesis): Voronoi corridor graph (Forbus) → TIGER feature extraction on the AI's fogged belief state → template-based COA enumeration with FOX-GA-style parameters and niching → abstract force-ratio forward model over an own×enemy COA matrix, personality-weighted selection → CADET-style expansion into per-corps orders with timings and ARC-derived branches → structured orders rendered to text by templates (optional local LLM paraphrase, display-only).
- Everything in that stack is integer/fixed-seed friendly and can be unit-tested; none of it needs training data.
- Sensible staging: (1) terrain graph + features with debug overlay; (2) corps-level subordinate AI executing ~15–20 task types (nuWar's number); (3) army-level COA selection; (4) branches/decision points; (5) prose.

### Gaps
- No source describes this full pipeline implemented end-to-end in a shipped commercial/open-source wargame; Sidran's *General Staff* is the closest known instance but its documentation was unreachable today.
- Adjacent areas presumably covered by other researchers and not examined here: commercial game-AI techniques (utility AI, HTN, GOAP, influence maps), and existing open-source wargame AIs.
