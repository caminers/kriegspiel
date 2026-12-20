# Godot 4 implementation options for a hierarchical commander AI (as of 19 December 2026)

Notes on method, so the writer can weigh each line:

- **Current stable Godot is 4.8** (released 10 December 2026). The project's own `project.godot` already declares `config/features=PackedStringArray("4.8", "Forward Plus")`.
- Lines marked **[measured]** are my own timings, run for this research with the official `Godot_v4.8-stable_linux.x86_64` binary (`4.8.stable.official.6b1d9928d`), headless, on a 4-core Intel Xeon 2.3 GHz cloud container. They are one machine and one run; treat them as order-of-magnitude. The scripts are saved in `/home/user/research_notes/Opponent AI for Kriegspiel/godot_bench/` (`bench.gd`, `threads_a.gd`, `threads_b.gd`, `threads_c.gd`; run with `godot --headless --path <dir> --script res://bench.gd`).
- Lines marked **[repo]** are facts read from the project at `/home/user/kriegspiel`.
- Godot docs quotes are from the `4.8` branch of the docs source (`github.com/godotengine/godot-docs`), which is what docs.godotengine.org/en/stable renders.
- GitHub's API and commit pages were not reachable from this session, so **last-commit dates could not be read directly**. Where a date is given it comes from the Godot Asset Library record, a release page, or Docker Hub, and says so.

## 1. Godot AI add-ons and their state in 2026

### Takeaway
LimboAI is the only actively maintained, engine-current option (MIT, README already lists Godot 4.8), but it is a behaviour-tree and state-machine library aimed at per-character AI, and its GDExtension form means shipping native binaries per platform. For a four-level commander hierarchy issuing orders every few game minutes, a utility scorer plus a small plan/state structure in plain GDScript (a few hundred lines) fits the determinism, headless and zip-distribution constraints better than any add-on; none of the add-ons supplies the hard parts (terrain analysis, force assessment, order generation).

### Cited Findings

**Godot version**
- Godot 4.8 stable was released on 10 December 2026 — [Phoronix](https://phoronix.com/news/Godot-4.8-Released); [LinuxCompatible](https://www.linuxcompatible.org/story/godot-48-stable-release-putting-all-the-pieces-together-lands-december-10-2026/). The official binary reports `4.8.stable.official.6b1d9928d` — [measured], downloaded from [godotengine/godot releases](https://github.com/godotengine/godot/releases/download/4.8-stable/Godot_v4.8-stable_linux.x86_64.zip).
- 4.8's listed GDScript changes are editor and robustness items (warning underlines, a warning for strings used as comments, safer shutdown); .NET moves to .NET 10. Nothing in the visible release notes changes GDScript speed, threading or pathfinding — [Godot 4.8 release page](https://godotengine.org/releases/4.8/) (page was truncated at 100k of 120k characters, so the last sixth was not read).

**LimboAI (behaviour trees + hierarchical state machines, C++)**
- Licence MIT — [LICENSE.md](https://github.com/limbonaut/limboai/blob/master/LICENSE.md); [Asset Library record](https://godotengine.org/asset-library/asset/4852).
- README on master states "Supported Godot Engine: 4.8" and a version table: 1.9.x → GDExtension "Godot 4.8 or higher", module Godot 4.8; 1.8.x → GDExtension Godot 4.6 or higher, module 4.7; 1.7.x → 4.6 — [README](https://raw.githubusercontent.com/limbonaut/limboai/master/README.md).
- Latest release seen on the releases page was v1.8.1 (20 Aug 2026; engine builds on Godot 4.7.2, a GDExtension zip for 4.6), preceded by v1.8.0 (19 Jun, adds 4.7) and v1.7.1 (4 Jun) — [releases](https://github.com/limbonaut/limboai/releases) (stored copy dated 21 Nov 2026; a 1.9.x release for 4.8 is implied by the README table but I did not see it on the releases page). Asset Library lists 1.8.1, updated 2026-08-21 — [Asset Library](https://godotengine.org/asset-library/asset/4852).
- "LimboAI can be used as either a C++ module or as a GDExtension shared library. GDExtension version is more convenient to use but somewhat limited in features." Tasks and states can be written in GDScript; it ships a behaviour tree editor and visual debugger — [README](https://raw.githubusercontent.com/limbonaut/limboai/master/README.md).

**Beehave (behaviour trees, pure GDScript)**
- Licence MIT; Asset Library lists v2.9.2 for Godot 4.5, updated 2026-02-09 — [Asset Library API](https://godotengine.org/asset-library/api/asset/1349).
- Releases page shows v2.9.3 (18 Aug, "supports Godot 4.7", fixes addon load/unload) after v2.9.2 (upgrade to Godot 4.5) — [releases](https://github.com/bitbrain/beehave/releases) (stored copy dated 24 Sep 2026).
- README version table: Godot 4.5+ → Beehave 2.10+; it offers an in-editor debug view and performance monitors — [README](https://raw.githubusercontent.com/bitbrain/beehave/godot-4.x/README.md). (The README table and the releases page disagree slightly on numbering: 2.10+ is named for 4.5+, while the newest release I saw is 2.9.3.)

**JarkkoPar "Utility AI GDExtension"**
- Licence MIT; "Works on Godot 4.1.2 or newer versions"; features are utility AI agents, behaviour trees with utility support, state trees with utility support, and a Node Query System with per-frame time budgeting; prebuilt binaries for 64-bit Windows and Linux, experimental web and unsigned macOS — [repo README](https://github.com/JarkkoPar/Utility_AI_GDExtension).
- **No HTN**: neither the repo page nor the Asset Library entry mentions hierarchical task networks — [repo](https://github.com/JarkkoPar/Utility_AI_GDExtension); [Asset Library](https://godotengine.org/asset-library/asset/2260).
- Asset Library record: version 1.6, Godot 4.1, last modified 2024-01-24 — [Asset Library API](https://godotengine.org/asset-library/api/asset/2260). That is nearly three years without an Asset Library update.

**Pennycook "Utility AI for Godot" (GDScript)**
- MIT; a set of scripts and resources: behaviours built from considerations, response curves, options combining behaviour + context + action, editable in the Inspector; "actions and contexts ... are game-specific" — [README](https://raw.githubusercontent.com/Pennycook/godot-utility-ai/main/README.md).

**GOAP**
- viniciusgerevini/godot-goap: MIT; main branch targets Godot 4; described by its author as "the GOAP example implemented for this video", "a personal experiment not tested in high load scenarios", "many edge cases are not being handled"; 19 commits — [repo](https://github.com/viniciusgerevini/godot-goap).

**HTN**
- "Fluid HTN (Godot 4.1 ~ 4.6)": a GDScript port ("copycats") of ptrefall's Fluid HTN, MIT, version 0.4.1, Asset Library modified 2026-03-07 — [README](https://raw.githubusercontent.com/fnaith/godot-fluid-hierarchical-task-network/main/README.md); [Asset Library API](https://godotengine.org/asset-library/api/asset/2944).

**State charts**
- derkork/godot-statecharts supports GDScript and C# — [README](https://raw.githubusercontent.com/derkork/godot-statecharts/main/README.md).

### Inferences
- **Worth the dependency versus ~500 lines of GDScript? No, for this project.** Reasons, each following from the findings above: (a) the two capable C++ options (LimboAI, JarkkoPar) need a native library per platform inside the zip, and the GDExtension build is tied to a minimum Godot minor version (LimboAI 1.8.x needed 4.6+, 1.9.x needs 4.8+), so every engine upgrade becomes a dependency upgrade; (b) JarkkoPar's library looks dormant (Asset Library untouched since January 2024); (c) the GOAP repo is a tutorial example by its author's own description; (d) behaviour trees tick per frame per agent, whereas this AI decides per commander on a clock of game minutes and must be a pure function of (state, seed) to stay reproducible — a tree's hidden running-state is extra state to snapshot for the forward model.
- If a library is wanted anyway, the low-risk picks are the **pure-GDScript** ones (Pennycook utility AI, Fluid HTN port, Beehave): they are MIT, copy into `addons/`, add no binaries, and run wherever GDScript runs. They are small enough to vendor and read. The ideas worth borrowing without the code: Pennycook's consideration + response-curve + option structure; Fluid HTN's domain/decomposition with a "plan still valid?" check; JarkkoPar's time-budgeted queries.
- LimboAI's real value is its editor and visual debugger. That is useful for hand-authored character behaviour, less so for an AI whose decisions are scored numerically and explained by log strings.
- Headless use: GDScript add-ons have no display dependency in principle; none of the READMEs states headless support explicitly (see Gaps).

### Gaps
- Last-commit dates for all repos: GitHub API and commit feeds returned 403 in this session. Dates above are Asset Library `modify_date` or release-page dates, which lag real commit activity.
- Whether LimboAI 1.9.0 is actually released (README table lists 1.9.x; the releases page copy I read predates Godot 4.8).
- Exactly which features the LimboAI GDExtension build lacks versus the module build (the README says "somewhat limited" and links to its docs; I could not extract the list).
- No add-on documents headless or `--script` operation explicitly; not tested here.
- Whether the Fluid HTN port runs on 4.7/4.8 (its title says 4.1 ~ 4.6).

## 2. Performance: GDScript grids, typed code, C++/C#, compute shaders, threads, time-slicing

### Takeaway
At 280×240 (100 m cells) typed GDScript on `PackedFloat32Array` is fast enough for everything except repeated whole-map Dijkstra: a full-grid pass costs about 9–12 ms, a weighted Dijkstra field about 200 ms. Typing roughly halves loop time. Threads work but have two traps I hit directly: `WorkerThreadPool` tasks are low-priority by default and ran on one thread until `high_priority=true` was passed, and containers must not be resized across threads. C++ GDExtension is only justified for Dijkstra/viewshed-heavy precomputation or a finer grid; compute shaders do not suit a headless, deterministic batch runner.

### Cited Findings

**Measured GDScript costs, 280×240 = 67,200 cells [measured]** — script: `godot_bench/bench.gd`
- Stamp 130 unit influence discs of radius 20 cells into a `PackedFloat32Array`: **12.0 ms typed, 22.9 ms untyped**.
- 3×3 blur over the whole grid: **8.7 ms typed, 16.8 ms untyped**. Separable box blur radius 5: **10.2 ms typed**.
- One weighted 8-connected Dijkstra distance field over the whole grid, binary heap in packed arrays, typed GDScript: **196 ms**.
- Viewshed from one observer to 5 km radius (Bresenham sampling of a height array, ~7,850 rays): **17.6 ms**. Line of sight for all 130×130 unit pairs: **51.8 ms**.
- `Image.resize` down-then-up on a float image as an engine-side (C++) smoothing kernel: **3.0 ms**.
- Deep-duplicating a state of 130 unit dictionaries (~45 fields each, nested arrays): **1.0 ms**; `var_to_bytes` + `bytes_to_var` round trip of the same state: 1.9 ms, 163 KB.

**Typed GDScript**
- "typed GDScript improves performance by using optimized opcodes when operand/argument types are known at compile time. More GDScript optimizations are planned in the future" — [Godot docs, Static typing in GDScript](https://docs.godotengine.org/en/stable/tutorials/scripting/gdscript/static_typing.html).
- My typed/untyped pairs above show about a 1.9× gain for numeric loops over packed arrays [measured].

**C++ versus GDScript**
- The only forum data found: a user's GDScript tree-search helpers were "only twice or 2.x times slower" than Godot's built-in C++ equivalents (Aug 2025, Godot 4.4.1 era); respondents advise writing in GDScript first and optimising only where measured — [Godot forum thread](https://forum.godotengine.org/t/performance-implications-of-using-native-code-instead-of-gdscript/120365). This is anecdotal and not about numeric loops.

**Compute shaders**
- "Compute shaders can only be used from RenderingDevice-based renderers (the Forward+ or Mobile renderer)"; the tutorial creates a local device with `RenderingServer.create_local_rendering_device()`; "Local RenderingDevices cannot be debugged using tools such as RenderDoc"; reading results back means synchronising with the GPU, where "you will want to wait at least 2 or 3 frames before synchronizing"; long dispatches can trip Windows driver timeouts — [Godot docs, Using compute shaders](https://docs.godotengine.org/en/stable/tutorials/shaders/compute_shaders.html).
- `--headless` is defined as `--display-driver headless --audio-driver Dummy` — [Godot docs, Command line tutorial](https://docs.godotengine.org/en/stable/tutorials/editor/command_line_tutorial.html).

**Threads: what the docs guarantee**
- "In GDScript, reading and writing elements from multiple threads is OK, but anything that changes the container size (resizing, adding, or removing elements) requires locking a mutex." — [Thread-safe APIs](https://docs.godotengine.org/en/stable/tutorials/performance/thread_safe_apis.html).
- "Interacting with the active scene tree is **not** thread-safe"; use `call_deferred` — [Thread-safe APIs](https://docs.godotengine.org/en/stable/tutorials/performance/thread_safe_apis.html).
- AStar2D, AStar3D and AStarGrid2D "are **not** thread-safe ... using two or more threads on the same AStar object causes corruption"; one dedicated thread per AStar object works — [Thread-safe APIs](https://docs.godotengine.org/en/stable/tutorials/performance/thread_safe_apis.html).
- `WorkerThreadPool.add_group_task(action, elements, tasks_needed = -1, high_priority = false)`: the callable is called once per element index; "Every task must be waited for completion using wait_for_task_completion() or wait_for_group_task_completion() at some point"; waiting from inside another task can return `ERR_BUSY` to avoid deadlock; "Using this singleton could affect performance negatively if the task being distributed between threads is not computationally expensive." — [WorkerThreadPool class reference](https://docs.godotengine.org/en/stable/classes/class_workerthreadpool.html).
- `threading/worker_pool/low_priority_thread_ratio` defaults to 0.3: that share of the pool's threads is what low-priority tasks get. `threading/worker_pool/max_threads = -1` means all logical cores — [ProjectSettings class reference](https://docs.godotengine.org/en/stable/classes/class_projectsettings.html).

**Threads: what I measured [measured]** — scripts: `godot_bench/threads_*.gd`
- 8 CPU-bound GDScript tasks, 4 cores. Serial: ~660 ms. `add_group_task(work, 8)` with defaults: **~650 ms, all 8 elements ran on one thread** (same with `tasks_needed` 4 or 8, same with 8 separate `add_task` calls, same whether waited on at once or polled). `add_group_task(work, 8, -1, true)` (high priority): **175 ms on 4 distinct threads**, a 3.8× speed-up.
- 8 plain `Thread` objects running a packed-array workload: 310–395 ms against 1,230 ms serial (3–4×).
- Results were bit-identical between serial and threaded runs when each task wrote only its own slot of a pre-sized array (hash compared).
- Splitting a 9 ms blur into 240 one-row group elements gave no gain (9.2 ms against 8.8 ms): per-element work was too small.

**Cost of the existing simulation [repo, measured]**
- One full Königgrätz battle through `tests/montecarlo.gd` (08:00–18:30, 630 game minutes, seed 1) took **58.5 s wall** on one core, i.e. about 93 ms per game minute or 0.28 s per 3-minute combat pulse. The run is single-threaded (user CPU 58.5 s ≈ wall 58.8 s).

### Inferences
- **Budget.** A 60 fps frame is 16.7 ms. A full influence refresh (stamp + two blurs, ~30 ms) does not fit in one frame but does not need to: the AI's clock is game minutes. Recompute one map layer per frame, or one per movement tick, and no single step exceeds ~12 ms. Coarser AI grids (200 m: 140×120) cut every cost by 4×.
- **Finer grids change the answer.** At 50 m (560×480) every figure above multiplies by 4 (Dijkstra ~0.8 s, blur ~35 ms); at 25 m by 16. That is where a C++ GDExtension kernel (or doing the heavy analysis once at load and caching it to disk) becomes necessary.
- **Where C++ would pay first:** Dijkstra/flow-field generation and viewsheds, which are branchy inner loops GDScript handles worst. Influence stamping and blurs are already cheap. A GDExtension adds a compiler toolchain and a per-platform binary to an otherwise script-only MIT project; with the owner on Linux and a zip build, that means at minimum a `linux.x86_64` `.so` in the zip and a second code path to keep bit-identical with the GDScript fallback. C# would force the .NET build of Godot (4.8 requires .NET 10 per the release notes) on every user and CI job — a poor trade for this project.
- **Compute shaders: not recommended.** They need a RenderingDevice (the headless display driver is the documented mode for the test runner, and whether a local RenderingDevice exists there is untested), GPU float results are not guaranteed identical across vendors, and readback costs frames. The grid is small enough that the CPU wins on simplicity.
- **Time-slicing pattern.** Give the AI a step function that does one bounded unit of work (one commander's decision, one map layer, one candidate plan evaluation) and returns; the game loop calls it until a per-frame microsecond budget (measured with `Time.get_ticks_usec()`) is spent, while the batch runner calls it to completion. The essential rule for determinism: **what** is computed must depend only on game time and state, never on how many frames it took. Concretely, tie each AI decision to a game-clock deadline ("corps staff decides at 10:42") and, if the work is not finished when the simulation reaches that minute, block and finish it rather than letting the result land a tick later. Headless and interactive runs then produce identical orders.
- **Threads and determinism.** Safe pattern, consistent with the docs and my test: fan out pure functions over read-only shared arrays, each writing only to its own pre-sized output slot; join before the simulation reads anything; merge results in fixed index order. Never let threaded code append to a shared array, touch the scene tree, share an AStar object, or draw from a stateful RNG. Use `high_priority=true` or the pool will give you one thread. Given the 58 s battle is single-threaded today, the cheapest large win for batch tests is **process-level parallelism** (several `godot --headless` processes, one seed range each), which needs no code changes and cannot break determinism.

### Gaps
- No trustworthy published benchmark of GDScript versus C++ GDExtension versus C# for numeric grid loops on Godot 4.6–4.8 was found; a University of Twente thesis on typed versus untyped GDScript exists ([essay.utwente.nl/essays/107857](https://essay.utwente.nl/essays/107857)) but its page would not load. The C++ speed-up for these kernels is therefore unmeasured here (commonly assumed 10–50× for tight loops; treat as an assumption).
- Why default-priority pool tasks used exactly one thread is my reading of the `low_priority_thread_ratio` setting (0.3 × 4 threads ≈ 1); I did not confirm it in engine source, and it may behave differently on machines with more cores.
- Whether `RenderingServer.create_local_rendering_device()` returns a usable device under `--headless` was not tested.
- Cross-boundary call overhead GDScript → GDExtension was not measured.

## 3. Pathfinding and terrain analysis for army-scale movement

### Takeaway
`AStarGrid2D` with per-cell weight scales handles 130 brigades on a 280×240 grid comfortably (about 1 ms per path), and all static terrain products (cost grid, distance fields to objectives, chokepoints, cover maps) can be built once at scenario load in a few seconds of GDScript or cached to a file. Use A* for individual routes and precomputed Dijkstra fields for "how far is everything from X" questions the AI asks repeatedly.

### Cited Findings
- `AStarGrid2D` is "an implementation of A* for finding the shortest path between two points on a partial 2D grid"; it offers `set_point_weight_scale(id, weight_scale)` ("multiplied by the result of `_compute_cost()` when determining the overall cost of traveling across a segment from a neighboring point to this point"; no `update()` needed afterwards), `fill_weight_scale_region`, `set_point_solid`, `fill_solid_region`, Euclidean/Manhattan/Octile/Chebyshev heuristics, diagonal modes, and overridable `_compute_cost` / `_estimate_cost` — [AStarGrid2D class reference](https://docs.godotengine.org/en/stable/classes/class_astargrid2d.html).
- `jumping_enabled`: "Currently, toggling it on disables the consideration of weight scaling in pathfinding." — [AStarGrid2D class reference](https://docs.godotengine.org/en/stable/classes/class_astargrid2d.html).
- `get_id_path(from, to, allow_partial_path)`: with partial paths allowed and a solid target, "the search may take an unusually long time to finish"; calling `update()` clears "all point data (solidity and weight scale)" — [AStarGrid2D class reference](https://docs.godotengine.org/en/stable/classes/class_astargrid2d.html).
- `AStar2D` (arbitrary graph) has the same weight-scale rule and notes "This method is not thread-safe; it can only be used from a single Thread at a given time" — [AStar2D class reference](https://docs.godotengine.org/en/stable/classes/class_astar2d.html).
- AStar objects must not be shared between threads — [Thread-safe APIs](https://docs.godotengine.org/en/stable/tutorials/performance/thread_safe_apis.html).
- [measured] Building an `AStarGrid2D` for 280×240 and setting a weight on every cell from GDScript: **6.2 ms**. 100 weighted paths between random unit positions (average 135 cells, i.e. ~13.5 km): **93 ms total, ~0.9 ms each**. One corner-to-corner path (284 cells): 2.6 ms.
- [measured] One whole-map weighted Dijkstra field in typed GDScript: ~196 ms; eight of them: 1.49 s serial (see section 2 for threads).
- [repo] The height field is already a `PackedFloat32Array` (`scripts/terrain.gd`: `heights`, `cols`, `rows`, `cell = 0.5` world units = 50 m between samples; `metres_at(x, z)` is bilinear). `terrain.gd` extends `MeshInstance3D`, so the height data lives on a scene node. `combat.gd` already models line of sight.
- Mindustry (open source) routes large numbers of ground units with per-team, per-cost-type flow fields: its `Pathfinder` keeps a list of `Flowfield` types and maps "team, cost, type to flow field", with per-tile cost functions returning `impassable` or `1 + ...` penalties — [Mindustry Pathfinder.java](https://raw.githubusercontent.com/Anuken/Mindustry/master/core/src/mindustry/ai/Pathfinder.java).
- 0 A.D.'s Petra uses a shared accessibility analysis giving two maps of connected tiles (land, water) where connected tiles share an index, used to decide whether a target is reachable — [Petra bot wiki](https://trac.wildfiregames.com/wiki/PetraBot?version=12).

### Inferences
- **Cost grid.** Encode roads, woods, slope and rivers as `weight_scale` (road < 1 is not allowed to break the heuristic's admissibility unless the heuristic is scaled by the minimum weight; simplest is to make road = 1.0 and everything else ≥ 1). Rivers are solid except bridge/ford cells. Slope cost is directional (uphill ≠ downhill); `weight_scale` is per destination cell only, so directional cost needs an overridden `_compute_cost` in GDScript, which puts a script call in the inner loop and will be markedly slower than the 0.9 ms measured — test before committing. A per-cell "roughness" approximation avoids that.
- **Do not enable jumping** (it ignores weights, per the docs).
- **Formation types need separate grids** (infantry, cavalry, artillery/trains restricted to roads and gentle slopes): three `AStarGrid2D` objects, ~6 ms each to build.
- **Distance fields over A\* for AI questions.** "Which brigades can reach Chlum within 40 minutes?" is one Dijkstra field from Chlum (≈0.2 s, cacheable for fixed objectives) rather than 130 path queries. Fields from fixed points (villages, bridges, heights, map-edge entry roads) can all be precomputed at load: 30 objectives × 3 movement classes ≈ 90 fields ≈ 18 s in GDScript on this machine, ~5 s on four threads, or zero if cached to `user://` keyed by a hash of the map data. A flow field (as in Mindustry) is the same Dijkstra result read as "step to the lowest neighbour".
- **Chokepoints.** Cheap approaches that fit this map: (a) bridges and fords are explicit map data, so mark them directly; (b) for defiles, compute the passable-width map (distance transform to the nearest impassable/slow cell) and take local minima along the road network; (c) route-concentration: run many shortest paths between opposite map regions and count cell visits — cells that most routes share are the chokepoints. All are load-time computations of the same cost class as a handful of Dijkstra fields.
- **Viewshed and covered approaches.** A 5 km viewshed is ~18 ms in GDScript [measured], so per-objective "seen from enemy gun line" masks are affordable on demand, and a "visible from any enemy unit" map for ~60 enemy units is ~1 s — compute it at the AI's planning cadence (every 10–15 game minutes), sliced across frames, not every tick. A covered approach is then a path search on a cost grid where exposed cells carry a penalty (cost = movement cost + k × exposure). The existing LOS rule in `combat.gd` should be the single source of truth so the AI's notion of "seen" matches the rules.
- Because `terrain.gd` is a `MeshInstance3D`, the AI and forward model should read heights through a plain data object (packed array + dimensions) that can be shared with threads and used headless without the mesh.

### Gaps
- Speed of `AStarGrid2D` with an overridden GDScript `_compute_cost` (needed for directional slope cost) was not measured.
- No Godot-specific published reference for chokepoint detection or viewshed computation was found; the approaches above are general techniques, not sourced Godot practice.
- Whether path results from `AStarGrid2D` are bit-identical across platforms/engine versions (tie-breaking) is undocumented; see section 4.

## 4. Deterministic simulation and a forward model

### Takeaway
The project's hash-dice design is the right basis and `combat.gd`, `command.gd` and `reactions.gd` are already scene-free `RefCounted` scripts, but three things stand between today's code and a forward model: a sequential RNG in `command.gd` whose state must be snapshotted (or replaced by hash dice), a large share of the game loop living in `main.gd` and duplicated in `tests/montecarlo.gd`, and cost — at ~93 ms per game minute a 30-minute lookahead costs about 3 s, so full-fidelity rollouts must be few, short, or replaced by a cheaper abstract resolver.

### Cited Findings

**Engine guarantees and caveats**
- `RandomNumberGenerator` "currently uses PCG32" and "The underlying algorithm is an implementation detail and should not be depended upon." A given seed gives "a reproducible sequence"; "The RNG does not have an avalanche effect, and can output similar random streams given similar seeds. Consider using a hash function to improve your seed quality"; `state` can be saved and restored but should only be set to values previously read from `state` — [RandomNumberGenerator class reference](https://docs.godotengine.org/en/stable/classes/class_randomnumbergenerator.html).
- "Dictionaries will preserve the insertion order when adding new entries"; "Do not erase entries while iterating over the dictionary"; "Dictionaries with the same entries but in a different order will not have the same hash"; `sort()` orders by key so that `keys()`/`values()`/`str()`/`JSON.stringify()` are consistent — [Dictionary class reference](https://docs.godotengine.org/en/stable/classes/class_dictionary.html).
- "Dictionaries are always passed by reference"; `duplicate(true)` copies nested arrays and dictionaries recursively but "Any Resource is still shared with the original dictionary"; `duplicate_deep()` adds control over sub-resources — [Dictionary class reference](https://docs.godotengine.org/en/stable/classes/class_dictionary.html).
- On cross-machine float determinism the Godot forum offers no authoritative answer: a 2025 thread's replies amount to "test it" on two devices, or avoid the issue with an authoritative host — [Godot forum, GDScript determinism](https://forum.godotengine.org/t/gdscript-determinism/108246).

**Project state [repo]**
- `combat.gd` dice: `posmod(hash([seed_value, pulse, u.uid, roll]), 6) + 1` and a d100 variant (lines 1078, 1086); the staff estimate also hashes a key array including strings (lines 2327–2329). So dice depend on the engine's `hash()` of an Array of ints/strings.
- `command.gd` holds `var rng := RandomNumberGenerator.new()` and draws from it sequentially (`rng.randi_range(1, 6) + rng.randi_range(1, 6)`, `rng.randf()`), and `main.gd` draws from `command.rng` in at least eight places (courier scatter, plan variation, staff delays).
- `combat.gd`, `command.gd`, `reactions.gd` and `history_script.gd` all `extends RefCounted` and contain no `get_node`, `get_tree`, `$Node` or `Engine.` references (grep count 0 in the first three). `main.gd` is 2,706 lines and holds courier, mission and order-execution logic. `history_script.gd` says it "mirrors `_issue`, `_march` and `_resume_orders` in tests/montecarlo.gd ... Keep the two in step" — i.e. the order-execution glue already exists twice.
- `terrain.gd` `extends MeshInstance3D`.

**Measured [measured]**
- Seed 42 → `randi()` 492690617, 1919685028; `hash([1866, 3, 17, 2])` = 857511066 on Godot 4.8 Linux x86_64. (Recorded so the same script can be run on another OS/CPU/engine version to check portability.)
- Deep copy of a 130-unit dictionary state: ~1 ms; hash of the copy equals hash of the original.
- Full battle: 58.5 s for 630 game minutes (section 2).

### Inferences
- **Hash dice are forward-model friendly.** A roll is a pure function of (seed, pulse, unit, roll index), so a cloned state replays the same dice as the real future would — which is a choice to make deliberately: for honest planning the AI's rollouts should use a **different seed stream** (e.g. hash in a "what-if" salt), otherwise the AI effectively foresees the real dice. Averaging 3–5 salted rollouts gives an expectation instead of clairvoyance.
- **The `command.gd` RNG is the main determinism hazard for an AI.** Any extra draw (an AI decision that rolls, or a forward model that shares the object) shifts every later command roll in the real battle. Options: snapshot/restore `rng.state` around rollouts (supported by the docs), give the forward model its own `Command` instance, or — cleaner — move command rolls to the same hash-dice scheme keyed on (seed, order id, check name), which removes ordering sensitivity entirely. Note this would change existing calibrated Monte Carlo results, so it needs a re-baseline.
- **Engine-version risk.** Both `RandomNumberGenerator` (explicitly "should not be depended upon") and `hash()` are engine implementation details. Reproducibility "for a given seed" therefore holds per engine version; pin the Godot version in CI and record it in every result line. To be independent of the engine, replace `hash([...])` with a small hand-written integer mixer (e.g. a splitmix/xorshift-style function on 64-bit ints in GDScript), which is exact integer arithmetic and identical everywhere.
- **Float determinism.** Same binary + same inputs + same order of operations gives the same floats on one machine, which is what the batch runner needs. Across OS/CPU/compiler, transcendental functions (`sin`, `cos`, `pow`, `exp`) and fused multiply-add can differ in the last bit, and a last-bit difference can flip a threshold test. This matters only if replays or seeds are exchanged between machines; mitigations are to compare against thresholds on integers (men, metres, hundredths) and to keep trig out of decision thresholds. No source confirms Godot's behaviour either way (Gap).
- **Iteration order.** Insertion order is guaranteed, so determinism holds as long as dictionaries are built in a deterministic order. Hazards: building a dictionary from threaded results in completion order; iterating a dictionary keyed by object instances whose insertion order depends on UI/event timing; using `hash(dictionary)` as a state checksum (order-sensitive — call `sort()` first, or hash a sorted key list). Prefer arrays indexed by a stable `uid` for units.
- **Making the simulation reusable as a forward model — engineering list:**
  1. Extract a headless `Game` core (one `RefCounted` or plain script) that owns clock, units, orders in transit, couriers and missions and exposes `step(minutes)` and `issue_order(order)`. `main.gd` (UI) and `tests/montecarlo.gd` both call it; this also removes the "keep the two in step" duplication.
  2. Make all mutable state plain data (dictionaries, arrays, packed arrays, ints, floats, Vector2) so `duplicate(true)` is a complete snapshot (~1 ms measured). Anything held as a Node or Resource reference is shared, not copied, per the docs — `counter.gd` objects need checking.
  3. Split immutable from mutable: terrain, cost grids, ratings tables and scenario constants are shared by reference between real and what-if states; only the mutable state is cloned.
  4. Route every random draw through one function taking an explicit stream/salt.
  5. Make statistics/tallies/logging (`fire_tally`, `watch`, traces) switchable off for rollouts.
  6. Add a `state_hash()` (sorted, integer-rounded) and a test asserting: same seed twice → same hash at every pulse; clone → step both → same hash; rollout does not change the parent's hash.
- **Cost reality.** At ~0.28 s per pulse, evaluating 5 candidate plans × 30 minutes × 3 salts ≈ 42 s of CPU — fine in the background over several real minutes at army level, too slow per brigade. Hence a two-tier design: a cheap abstract estimator (the existing "staff estimate" in `combat.gd` line ~2327 is already an odds/fire estimate) for most choices, and the real forward model reserved for a few army/corps decisions, run on a `Thread` against a cloned state, with the result applied at a fixed game-clock deadline. Profiling `combat.gd` for a rollout-only fast path (skip detail tallies, skip distant units) is likely the highest-value optimisation.

### Gaps
- No authoritative Godot statement on cross-platform determinism of floats, `hash()`, or `AStarGrid2D` tie-breaking was found. Needs an empirical test: run the same seed on Linux and Windows builds and diff the JSON lines.
- Whether `hash()` of Arrays/Strings is stable across Godot minor versions is undocumented; the values recorded above allow a check on the next engine upgrade.
- I did not read `main.gd`/`counter.gd` in full, so the amount of state held in Nodes (and thus the size of the extraction job) is not quantified.
- The 93 ms/game-minute figure was not profiled; the split between combat pulses, movement ticks and bookkeeping is unknown.

## 5. Headless automated testing and CI

### Takeaway
The project's existing pattern — a `SceneTree` script run with `godot --headless --path . --script ... -- args`, emitting JSON lines — is the right foundation and needs no test framework for AI-versus-AI batches. Add GUT or gdUnit4 only for unit-level assertions; both are maintained and tracked Godot 4.7, with 4.8 support still landing as of this week (GUT is MIT; gdUnit4's licence was not checked). CI is a Docker image (`barichello/godot-ci:4.8`, updated 14 Dec 2026) or a setup action plus a matrix over seed ranges.

### Cited Findings
- Command-line flags: `--headless` ("Enable headless mode (--display-driver headless --audio-driver Dummy). Useful for servers and with --script"), `-s/--script <script>` ("Run a script"), `--check-only` ("Only parse for errors and quit (use with --script)"), `--quit-after <int>`, `--fixed-fps <fps>` ("Force a fixed number of frames per second. This setting disables real-time synchronization"), `--disable-render-loop`, and `--` / `++` as "Separator for user-provided arguments" — [Godot docs, Command line tutorial](https://docs.godotengine.org/en/stable/tutorials/editor/command_line_tutorial.html).
- [repo] `tests/montecarlo.gd` `extends SceneTree`, is run as `godot --headless --path . --script res://tests/montecarlo.gd -- --seeds=1-50 --out=/tmp/mc.jsonl`, reads `OS.get_cmdline_user_args()`, and writes one JSON line per run; `tools/montecarlo_report.py` post-processes them. It ran unmodified on Godot 4.8 here in 58.5 s for one seed [measured].
- **GUT**: MIT; "GUT versions 9.x are for Godot 4.x"; version table: 9.7.1 for Godot 4.7.x (branch `godot_4_7`), 9.6.1 for 4.6.x (the Asset Library version), 9.5.0 for 4.5.x — [README](https://raw.githubusercontent.com/bitwes/Gut/main/README.md); Asset Library 9.6.1 modified 2026-07-09 — [Asset Library API](https://godotengine.org/asset-library/api/asset/1709). No 4.8 row yet.
- GUT command line: `godot -d -s --path "$PWD" addons/gut/gut_cmdln.gd` with `-gdir=res://test/unit`, `-gexit`, `-gjunit_xml_file`, `-gconfig` (default `res://.gutconfig.json`); exit code 0 if all pass, 1 if any fail — [GUT docs, Command Line](https://gut.readthedocs.io/en/latest/Command-Line.html).
- **gdUnit4**: compatibility table lists master (v7.0.0) for Godot 4.7, 4.7.1 and 4.8.dev7; v6.2.x for 4.5–4.7.1; the repo now lives under `godot-gdunit-labs` — [README](https://raw.githubusercontent.com/MikeSchulze/gdUnit4/master/README.md).
- gdUnit4 GitHub Action: `uses: godot-gdunit-labs/gdUnit4-action@v1` with a required `godot-version`, optional GdUnit4 `version`, JUnit-style report publishing/upload, and `headless` (default false; "Run the tests in headless mode without a virtual display, requires GdUnit4 v7 or newer (v6 needs `--ignoreHeadlessMode`)") — [gdUnit4-action README](https://raw.githubusercontent.com/godot-gdunit-labs/gdUnit4-action/master/README.md).
- **CI images/actions**: `barichello/godot-ci` Docker image has tags `4.8` and `mono-4.8`, last pushed 2026-12-14 — [Docker Hub tags API](https://hub.docker.com/v2/repositories/barichello/godot-ci/tags?page_size=5); described as a "Docker image to export Godot Engine games and deploy to GitLab/GitHub Pages and Itch.io using GitLab CI and GitHub Actions" — [godot-ci README](https://raw.githubusercontent.com/abarichello/godot-ci/master/README.md). `chickensoft-games/setup-godot@v2` installs Godot "with (or without) .NET on macOS, Windows, and Linux CI/CD runners" and takes a full semantic version — [setup-godot README](https://raw.githubusercontent.com/chickensoft-games/setup-godot/main/README.md).
- 0 A.D. documents the same batch pattern for its AI: start matches from the command line with map and player assignments, have the AI/GUI call an exit function at match end, and script repeated runs — [Petra bot wiki](https://trac.wildfiregames.com/wiki/PetraBot?version=12).

### Inferences
- **Keep the home-grown runner for batches; a framework adds nothing there.** What to add for the AI: (a) `--red=ai:<profile> --blue=history|ai:<profile>` style arguments so any pairing of AI, historical script and (later) AI versions can be run; (b) per-run metrics the AI work needs beyond losses: winner by the scenario's victory test, objective times, orders issued per level, orders refused/delayed, AI CPU milliseconds per game hour, peak decision time, and a final `state_hash`; (c) a determinism job that runs the same seed twice and fails on any differing line.
- **CI shape (GitHub Actions):** job container `barichello/godot-ci:4.8` (or `setup-godot` with `4.8.0`), one import step (`godot --headless --import` or a first throwaway run so the `.godot` cache exists), then a matrix of seed ranges (e.g. 8 shards × 4 seeds). At ~1 minute per battle per core, 32 battles is about 8 minutes on a 4-core runner if four processes run in parallel per job, or about 32 minutes serially; AI-versus-AI will be slower by whatever the AI costs. Upload the JSONL as an artifact and have `tools/montecarlo_report.py` fail the job on regression thresholds (win-rate bands, loss ratios versus history).
- **Framework choice if wanted:** GUT is the lighter fit for a GDScript-only project (plain `-s` script entry, JUnit XML, simple exit codes). gdUnit4 has the richer GitHub Action but its headless mode has caveats by version. Either way pin the framework version to the engine version; both lag new Godot minors by weeks (neither listed 4.8-stable support on the pages read).
- `--fixed-fps` and `--disable-render-loop` are irrelevant when the runner advances the simulation in its own loop (as `montecarlo.gd` does), which is the more robust design: game time is decoupled from frames.

### Gaps
- Whether GUT 9.7.x and gdUnit4 v7 run cleanly on 4.8-stable (released nine days ago) is not confirmed by their docs.
- GUT's docs page does not mention `--headless`; not tested here.
- GitHub-hosted runner core counts and time limits were not checked.

## 6. Local LLM inference inside Godot (facts on feasibility)

### Takeaway
It is feasible: NobodyWho is actively maintained (Asset Library update 15 Dec 2026), runs GGUF models through llama.cpp on CPU or Vulkan, and supports JSON-schema/regex/grammar-constrained output, greedy sampling and an explicit sampler seed. The costs are a copyleft-family licence (EUPL-1.2) on the plugin, native binaries per platform, model files of hundreds of MB to several GB, and CPU speeds of single-digit tokens per second for mid-size models — acceptable for an occasional army-level directive or order text, not for the decision loop, and bit-for-bit reproducibility across machines is not established.

### Cited Findings

**NobodyWho**
- Licence: "NobodyWho is licensed under the EUPL-1.2 ... You may use it in proprietary and commercial projects"; the README quotes the EU position that linking does not extend the licence to your own work — [README](https://raw.githubusercontent.com/nobodywho-ooo/nobodywho/main/README.md). The default build links espeak-ng (GPL-3.0-or-later) for text-to-speech, and the README gives a `--no-default-features` cargo build for the Godot plugin to avoid it — [README](https://raw.githubusercontent.com/nobodywho-ooo/nobodywho/main/README.md).
- Asset Library: version 9.4.0, listed for Godot 4.5, modified 2026-12-15 — [Asset Library API](https://godotengine.org/asset-library/api/asset/2886). The docs site says it requires "Godot 4.6 or newer" — [NobodyWho Godot docs](https://docs.nobodywho.ooo/godot/); the README says "In Godot 4.5+, open the AssetLib tab" — [README](https://raw.githubusercontent.com/nobodywho-ooo/nobodywho/main/README.md). (Sources disagree on 4.5 versus 4.6 as the minimum.)
- Architecture: a Rust core ("chat · decisions · templates · grammars · sampling · context shifting") over llama.cpp; Godot targets are desktop and Android; Windows ARM64 is not supported — [README](https://raw.githubusercontent.com/nobodywho-ooo/nobodywho/main/README.md).
- Hardware: GPU "optional (Vulkan)"; "Every feature works without a GPU, just slower"; minimum 4 CPU cores and 8 GB RAM; smaller models "around 0.5-1B parameters, quantized" run on those specs; example model Qwen3-0.6B as a `.gguf` — [NobodyWho Godot docs](https://docs.nobodywho.ooo/godot/). Memory rule: roughly 1.5–2× the model file in free RAM; "8 GB is a comfortable floor for models up to ~2 GB; 16 GB or more above that" — [README](https://raw.githubusercontent.com/nobodywho-ooo/nobodywho/main/README.md).
- Constrained output: sampler presets include `greedy()`, `json()`, `temperature(t)`, `constrain_with_json_schema(schema)`, `constrain_with_regex(pattern)`, `constrain_with_grammar(grammar)`; the JSON-schema example is commented "always valid JSON matching the schema"; `constrain_with_grammar` "accepts both Lark syntax and GBNF (llama.cpp format)" — [NobodyWho docs, Sampling](https://docs.nobodywho.ooo/godot/sampling/).
- Determinism controls: `greedy()` "always chooses the most probable token"; the sampler builder has `seed(s)` ("RNG seed for random samplers") and `temperature(t)` ("0 deterministic"); sampler configs serialise to JSON — [NobodyWho docs, Sampling](https://docs.nobodywho.ooo/godot/sampling/).
- API is asynchronous (`await NobodyWhoChat.create(...)`, `await chat.ask(...)`, `await stream.completed()`); "Always await the returned value immediately" — [NobodyWho Godot docs](https://docs.nobodywho.ooo/godot/).

**Other options**
- **Godot LLM (Adriankhl/godot-llm)**: nodes `GDLlama`, `GDEmbedding`, `GDLlava`, `LlmDB`; `generate_text_json(prompt, json)` enforces a JSON schema and `generate_text_grammar(prompt, grammar)` a GBNF grammar; an `N Thread` property; backends Windows (CPU, Vulkan), macOS (CPU, Metal), Linux (CPU, Vulkan), Android (CPU); separate "vulkan or cpu zip" downloads. Its roadmap still mentions "waiting for proper support in Godot 4.3" — [README](https://raw.githubusercontent.com/Adriankhl/godot-llm/main/README.md).
- **Godot Llama (mgrigajtis/godot_llama)**: MIT, v1.0.0, Asset Library modified 2026-02-22; llama.cpp as a GDExtension with sync and streaming generation, sampler controls including `seed`, context save/load; built against godot-cpp branch 4.4, "Godot 4.4+" — [Asset Library](https://godotengine.org/asset-library/asset/4810); [README](https://raw.githubusercontent.com/mgrigajtis/godot_llama/main/README.md).

**CPU speed (independent benchmark, not Godot-specific)**
- For a 14B-parameter model (DeepSeek R1 14b) CPU-only eval rates: Framework 13 with Ryzen AI 5 340, 5.83 tokens/s; Intel N150 mini PC, 2.13 tokens/s; Raspberry Pi 5, 1.20 tokens/s; the same model on an RTX 3060 runs at 29.77 tokens/s — [geerlingguy/ai-benchmarks](https://raw.githubusercontent.com/geerlingguy/ai-benchmarks/master/README.md).

### Inferences
- **Latency arithmetic.** A structured army-level directive of ~150 output tokens plus a ~1,500-token situation prompt: on CPU with a mid-size (≈14B) model at 2–6 tokens/s that is 25–75 s of generation plus prompt processing. Smaller models (1–4B) are several times faster but the cited source gives no figures for them, and their tactical judgement is a separate, open question. This is compatible with a commander who "thinks" for some game minutes on a background thread, not with per-tick use.
- **Determinism.** Greedy sampling or a fixed seed makes output repeatable for the same binary, model file, thread count and backend on one machine. Across CPUs, thread counts or CPU-versus-Vulkan, floating-point differences in the forward pass can change a near-tie token and therefore the whole output; nothing in the sources promises cross-machine identity. For reproducible battles the safe design is to treat LLM output as an **input that is recorded**: cache (prompt hash → response) in the replay/scenario so re-runs and CI replay the stored text and never call the model.
- **Headless/batch.** Monte Carlo batches should not depend on an LLM at all (time, nondeterminism, CI runners without the model). Any LLM layer must be optional with a scripted fallback producing the same order schema.
- **Packaging.** A zip build grows by the plugin's native libraries for each platform plus the model: sub-1 GB for 0.5–1B models, ~2 GB and up for anything stronger, by the README's own sizing. That dwarfs the rest of the game; a "download model on first use" or "bring your own GGUF" option is the practical route.
- **Licence fit.** The game is MIT; NobodyWho is EUPL-1.2 (distributed as a separate, dynamically loaded library, which its README argues does not affect the host project's licence), while Godot Llama and llama.cpp are MIT. If licence uniformity matters, Godot Llama (MIT) is the alternative, at the price of a much smaller project (v1.0.0, built against godot-cpp 4.4) and no built-in schema-constrained helper listed in its Asset Library description. Model weights carry their own licences.
- The existing `order_parser.gd` (offline free-text order parser) means an LLM could emit orders as constrained text or JSON and still pass through the same pipeline as the player — the integration point already exists.

### Gaps
- Licence and maintenance status of Adriankhl/godot-llm could not be read (GitHub API blocked); its README hints at staleness (Godot 4.3-era roadmap) but that is not proof.
- No CPU tokens/s figures for 1–4B models from a reliable source were retrieved (one candidate page failed to load).
- NobodyWho binary size, and whether it loads under `--headless`, were not measured.
- No source establishes cross-machine bit-identical LLM output; treated as not guaranteed.
- Quality of small local models at producing sound operational orders is outside this note and unverified.

## 7. Debugging and explainability patterns; architectures of open-source strategy AIs

### Takeaway
The open-source strategy AIs that are documented all use the same two ideas the project can copy cheaply: a layered set of managers/modules with separate responsibilities, and numeric scoring of candidate actions with the scores exposed for debugging. None publishes a Godot-specific toolset, so overlays, decision logs and replay should be written in-house; the project's seeded determinism makes replay nearly free.

### Cited Findings
- **Battle for Wesnoth, RCA AI** (candidate-action scoring): each candidate action (CA) is evaluated, "The CA with the highest evaluation score is executed and the process is repeated, until no more valid moves are found." Default CAs carry fixed score bands that fix their priority, e.g. Goto 200,000; Recruitment 180,000; Move leader to keep 120,000; Combat 100,000; Healing 80,000; Villages 60,000; Move to targets 20,000. Behaviour is tuned through **aspects** (parameters such as aggression, default 0.4) and **goals** (move-to targets with values such as `leader_value` 3, `village_value` 1). CAs are declared in config (`[candidate_action]` with `id`, `engine`, `name`, `max_score`, `score`), some implemented in C++ and some in Lua — [Wesnoth wiki, RCA AI](https://wiki.wesnoth.org/RCA_AI).
- **0 A.D., Petra** (manager hierarchy, JavaScript): a Headquarters module "steers its sub-modules"; a QueueManager is the only component that actually spends resources, other modules add plans to prioritised queues; an AttackManager chooses attack type and creates attack plans with targets; BaseManagers per civic centre; a DefenseManager groups nearby threats into armies and assigns counters; plus diplomacy, garrison, naval, research, trade and game-type managers. Modules update only on "played turns" (every n = 8 turns) for performance, with each AI player offset so they do not all update on the same turn, and events from skipped turns are saved and delivered together. Personality is three 0–1 traits (aggressive, cooperative, defensive). Debugging: `this.debug` in the config, level 0 (none, release default) to 3 (very detailed), level 2 adding "decision and queue details" — [Petra bot wiki](https://trac.wildfiregames.com/wiki/PetraBot?version=12).
- **OpenRA** (modular bot configured in data): the Red Alert mod defines `ModularBot@RushAI`, `@NormalAI`, `@TurtleAI`, `@NavalAI`, each assembled from bot modules declared in YAML — `ResourceMapBotModule`, `SupportPowerBotModule`, `HarvesterBotModule`, `BaseBuilderBotModule`, `PowerDownBotModule`, `BuildingRepairBotModule`, `SquadManagerBotModule`, `McvManagerBotModule`, `McvExpansionManagerBotModule`, `UnitBuilderBotModule`, `MinelayerBotModule` — with per-personality variants of the same module (e.g. `SquadManagerBotModule@rush` / `@normal` / `@turtle`) — [OpenRA mods/ra/rules/ai.yaml](https://raw.githubusercontent.com/OpenRA/OpenRA/bleed/mods/ra/rules/ai.yaml).
- **Freeciv** (advisors and "want"): the AI code is split between `ai/` and server "advisors"; choices carry a numeric `want` with defined ranges (no want / normal / critical, with a cap); future benefits are discounted with `amortize(benefit, delay) = benefit × (1 − 1/MORT)^delay`, MORT = 24; military operations are valued as `Want = Operation_Profit × Amortization_Factor`, where `Battle_Profit = Shields_Lost_enemy × P(win) − Shields_Lost_us × P(lose)` — [Freeciv21 docs, Artificial Intelligence](https://longturn.readthedocs.io/en/latest/Coding/ai.html).
- **Unciv** (procedural per-turn automation, Kotlin): `NextTurnAutomation.automateCivMoves` runs a fixed sequence of functions — respond to alerts, choose tech, adopt policy, `automateUnits` (ordered by `getUnitPriority`), `automateCityConquer`, `automateCityBombardment`, `automateCities`, settler escorting, diplomacy requests — [Unciv NextTurnAutomation.kt](https://raw.githubusercontent.com/yairm210/Unciv/master/core/src/com/unciv/logic/automation/civilization/NextTurnAutomation.kt).
- **Widelands**: "The behaviour of defaultAI is controlled via DefaultAI::think() and all functions called by DefaultAI::think()" — a single periodic think loop (GPL-2.0-or-later) — [Widelands defaultai.h](https://raw.githubusercontent.com/widelands/widelands/master/src/ai/defaultai.h).
- **Mindustry**: unit movement by shared flow fields keyed by team, cost type and field type — [Mindustry Pathfinder.java](https://raw.githubusercontent.com/Anuken/Mindustry/master/core/src/mindustry/ai/Pathfinder.java).
- Godot-side tools that exist for behaviour-tree users: LimboAI has a "visual debugger" — [LimboAI Asset Library entry](https://godotengine.org/asset-library/asset/4852); Beehave has "a dedicated debug view inside the Godot editor" and custom performance monitors — [Beehave README](https://raw.githubusercontent.com/bitbrain/beehave/godot-4.x/README.md).
- [repo] The game already produces per-run JSON with `events`, `timeline`, `cause`, `watch` and a `_trace(seed)` function in `tests/montecarlo.gd`, and battles are reproducible from (seed, orders).

### Inferences
- **Architecture mapping.** The army > corps > division > brigade chain maps naturally onto Petra's shape: an army "headquarters" that sets intent and allocates corps to tasks; corps/division planners that turn tasks into orders; and the existing `reactions.gd` as the brigade-level reflex layer (already built, already run for both sides). Inside each planner, Wesnoth's pattern — a short list of candidate actions, each with an evaluate function returning a score, highest wins — is the simplest thing that is both tunable and explainable. Personalities then fall out as data (Wesnoth aspects, Petra traits, OpenRA's `@rush/@turtle` variants): the project's commander traits in `command.gd` (skill, initiative, aggression, caution, loyalty, energy, staff, leadership) can feed directly into score weights. Freeciv's formula is a useful template for scoring an attack: expected gain × probability minus expected loss, discounted by how long it takes.
- **Cadence.** Petra's "played turns with per-player offsets" is the same idea as section 2's game-clock deadlines: army thinks every ~15–30 game minutes, corps every ~10, division every ~5, staggered so their work never lands on the same tick.
- **Single choke-point for action.** Petra's rule that only the QueueManager spends resources has an analogue here: only one function may submit orders, and it goes through the player's order pipeline (courier, understanding, response, tempo). That one function is also where every decision gets logged.
- **Explainability kit to build (all small, all in-house):**
  1. **Decision log**: every order the AI issues carries a record — game time, commander, chosen candidate, its score, the two or three runner-up candidates with scores, the top contributing factors as a short "why" string ("attack Chlum: local odds 1.8, enemy flank open, reserve available; rejected hold: 0.6"), and the inputs' state hash. Written as JSON lines next to the Monte Carlo output; shown in-game in a debug panel. Verbosity levels as in Petra (0 off … 3 everything).
  2. **Map overlays**: draw any AI grid (influence, threat, visibility, cost-to-objective, chokepoints) as a translucent texture over the terrain, switchable by hotkey; a 280×240 float array can be wrapped as an `Image` (`Image.create_from_data` with `FORMAT_RF`) and shown through an `ImageTexture`; the conversion cost was not timed separately, but a full down-and-up resample of that image took 3 ms [measured], so live-updating overlays are affordable. Add vector overlays for each commander's current objective, intended route and assigned boundary.
  3. **Replay and what-if**: because a battle is determined by (seed, orders), storing the AI's decision log *is* a replay. A debug command "re-run from 11:30 with this decision forced to candidate B" follows from the snapshot work in section 4.
  4. **Batch dashboards**: per-run AI metrics (section 5) aggregated by `tools/montecarlo_report.py` — orders per hour by level, share of orders refused or delayed, time corps spent idle, objective timings versus history — to catch passivity or thrashing that single games hide.
  5. **Invariant tests**: same seed twice → identical decision logs; AI never issues orders outside the player pipeline; AI decision time per call under a budget.

### Gaps
- Spring/Recoil engine AIs (e.g. BARb/CircuitAI): no usable architecture source was retrieved; omitted.
- OpenRA, Unciv, Widelands and Mindustry: only source files were read (module/function names); no design documents or debugging tools were found for them, so nothing is claimed about their debug facilities.
- Wesnoth's debugging aids were not on the page read (the RCA page lists none); Wesnoth's Lua AI / Micro AI pages were not fetched.
- No other Godot strategy project with a documented commander AI or influence-map debugger was found in the searches run.
- The web-fetch budget for the session ran out late in the research, so several secondary pages (NobodyWho structured-output page, CPU-LLM benchmark articles, Unciv/Freeciv design write-ups) were not read.
