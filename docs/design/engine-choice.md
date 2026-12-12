# Kriegspiel engine and language choice

8 December 2026

## Recommendation

Use **Godot 4** (MIT licence, currently 4.7 stable with 4.8 close to release), written in **GDScript** for the map, interface and game flow, with the option of moving the heavy simulation code (pathfinding, line of sight, combat resolution for thousands of men) into **C++ through GDExtension** later if profiling shows it is needed.

The isometric view is built as a real 3D scene looked at through an orthographic camera, not as 2D tiles. That is the key decision: the same terrain mesh, height data and unit positions carry straight over when the counters are later replaced by 3D formations, so the early work is not thrown away.

## Why Godot

- Fully open source with no royalties or licence risk, and a large, active community.
- A complete editor, UI toolkit, 3D renderer, animation and audio out of the box, so effort goes into the wargame rather than into tooling.
- Runs on Windows, Linux and macOS from one project.
- Fast iteration: change a script, press F5.
- An escape hatch to C++ for performance without leaving the engine.

## Options compared

| Option | Strengths | Weaknesses for this game | Verdict |
| --- | --- | --- | --- |
| Godot 4 + GDScript, C++ where needed | Open source, full editor and UI, good 3D, quick to prototype | Rendering tens of thousands of animated soldiers needs custom work (instancing, baked vertex animation) | **Recommended** |
| C++ with open source libraries (SDL, bgfx or OGRE, Dear ImGui) | Maximum control and performance | You build the engine, editor and tools first. Months before anything is playable | Too slow to start |
| Bevy (Rust), now 0.20 | Modern data-driven design that suits mass simulation, fast | Still pre-1.0 with breaking changes each release and no mature editor | Revisit later, not now |
| Unreal Engine | Best route to Total War visuals | Not open source, royalties, heavy for a counter-and-map stage | Conflicts with the open source goal |
| Unity | Mature, huge asset ecosystem | Proprietary, licence terms have changed abruptly before | Conflicts with the open source goal |
| O3DE, Stride | Open source and capable 3D | Small communities, thin documentation, few wargame examples | Higher risk than Godot |

## Guesses and risks

- **Total War level graphics are a stretch for any open source engine.** My judgement is that Godot can reach a convincing version using instanced soldiers with shader-driven animation, but that part will be custom engineering. It is the main technical risk and worth a dedicated spike before committing art effort.
- **GDScript speed** is assumed to be adequate for a division and corps level simulation. If battalion level detail with full line-of-sight checks proves too slow, that code moves to C++.
- **GDScript rather than C#** is a judgement call: it has the least friction and works in every Godot build. C# is a reasonable alternative if you prefer it.

## Sources

- Godot releases: https://godotengine.org/releases/4.6/ and https://docs.godotengine.org/en/4.7/about/release\_policy.html
- Bevy 0.20: https://bevy.org/news/bevy-0-20/
