# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

A Qt5/Qt6 + OpenGL desktop editor for authoring **metaroom** maps for the *Creatures*
game series (Creatures 1/2/3, distinguished by background formats: `.spr`, `.s16`,
`.blk`). A metaroom is a mesh of quad "faces" (rooms) sharing edges, plus per-room
properties (music track, room type, gravity, directional/ambient shade, depth, audio)
and per-edge-pair "door" permeability values. The editor renders the map with custom
GLSL shaders and edits it through a modal tool system with full undo/redo.

## Build & run

This is a **qmake** project (`MapEditor.pro`), not CMake. Qt Creator builds in-tree at
`build/Desktop_Qt_6_7_0-Debug`; a command-line build can live anywhere:

```
# Active out-of-source build dir (Qt 6.7.0 is the current default):
cd ~/Developer/Build/MapEditor/Qt6-Debug

~/Qt/6.7.0/gcc_64/bin/qmake /mnt/Passport/Kreatures-Engine/Tooling/MapEditor/MapEditor.pro \
    -spec linux-g++ CONFIG+=debug

make -j$(nproc)          # build (clean: 0 errors, 0 warnings)
./MapEditor              # run (writes logs to ./Log/status.log and ./Log/error.log)
```

The `.pro` also still builds under **Qt 5.12.0** (`~/Qt/5.12.0/gcc_64/bin/qmake`; older
build dir `~/Developer/Build/MapEditor/Debug`); it supports both via
`QT += opengl openglwidgets` on Qt6. Uses **C++20** (`CONFIG += c++2a`). When adding Qt
signal/slot `connect`s, use direct member-function pointers (or `qOverload<>`) — the
old pointer-to-member disambiguation casts are Qt5-only and break under Qt6.

Unit tests (gtest, system `libgtest`) compile into **debug** builds and run through the
app binary, which exits without creating a window or GL context:

```
./MapEditor --gtest                                   # full suite, exit code = result
./MapEditor --gtest --gtest_filter='MetaroomTest.*'   # filtered
```

An empty `GTEST_FILTER=` is rejected (it would run zero tests and exit 0). Tests live
in `tests/*_gtest.cpp` and are listed in the `CONFIG(debug, ...)` block of
`MapEditor.pro`. `metaroom_gtest.cpp` drives `Metaroom` with a null `Document` (no
window, no GL); build rooms through `Insert()`, since `Metaroom::AddFace` is unused
and crashes on a metaroom that has never moved (`_prev` is unallocated).
`TestTreeSymmetry` / `TestDoorSymmetry` double as in-app checks on the Debug menu.

`metaroom_file_gtest.cpp` round-trips the maps in `tests/data/` through
`Document::LoadFile`/`SaveFile`, with and without `desert.lf_bck` loaded. It needs a
real `MainWindow` (the track list lives in its music combo), never shown and never
destroyed — its GL child widgets' destructors assume they were initialized. The
background upload uses a hidden `QOffscreenSurface` context instead. `*.lf_bck` is
git-ignored (158 MB; copy it from `Lifaundi/Development/DesertOasis/Metaroom`), and
those tests `SKIP` when it is missing or there is no display (Qt's offscreen platform
has no GL here).

### External dependencies (superproject siblings, not vendored)

This repo is the `Tooling/MapEditor` submodule of the Kreatures-Engine superproject;
`MapEditor.pro` resolves everything relative to `$$PWD/../..`:
- `Spehleon/lib/` — `qt-gl/` (`gl_viewwidget`, `initialize_gl`, `viewparentinterface`)
  and `Support/` (`shared_array`, `counted_ptr`, `compressedshadersource`), compiled
  directly into this target.
- `ThirdParty/loguru` — logging (`loguru.cpp` compiled in).
- `ThirdParty/lz4/build/cmake` — `liblz4.a` for `.blk` background compression.
- System libs: GLEW, GL, GLU, drm, z. GLM is the math library (`glm::ivec2` everywhere).

`SimpleShaderBase` is MapEditor's own (`src/Shaders/simpleshaderbase.*`); Spehleon
deleted its copy as unused, so don't look for it there.

## Architecture

### Ownership graph

`MainWindow` (Qt widget, `mainwindow.{h,cpp,ui}`) is the root. It owns:
- `ControllerFSM toolbox` — the modal editing state machine (always present).
- `std::unique_ptr<Document> document` — the currently-open map (swapped on new/open).

`Document` (`src/document.{h,cpp}`) is the model root and the API surface the UI calls
(Undo, Copy, SetRoomMusic, SetGravity, etc.). It owns:
- `Metaroom m_metaroom` — the room mesh + all room/door data.
- `std::unique_ptr<BackgroundImage> m_background` — the loaded game background image.
- `std::vector<unique_ptr<CommandInterface>> m_history` + `m_command` cursor — undo stack.

### Metaroom data model (the core)

`Metaroom` (`src/metaroom.h`) inherits `MetaroomMemory` (`src/metaroom_memory.h`) and
composes several concern-specific mixins/members, each in its own file:
- `MetaroomMemory` — **the actual storage**. Rooms are stored SoA in parallel
  `shared_array`s: `_verts` (`array<ivec2,4>` per face), plus per-room `_gravity`,
  `_music`, `_roomType`, `_color`, `_directionalShade`, `_ambientShade`, `_audio`,
  `_depth`, and a `map<uint64_t,float> _permeabilities` keyed by door pairs.
- `EntitySystem` (`src/entitysystem.{h,cpp}`) — allocates/frees face IDs and drives
  reallocation of all the parallel arrays via a callback (`MetaroomMemory::Realloc`).
  Iterate live faces via `range()`; iterate live edges via `edgeRange()`.
- `MetaroomSelection`, `MetaroomDoors`, `MetaroomGL gl`, `QuadTree _tree` — selection
  state, door/link topology, GPU upload, and spatial index respectively.

**Edge/vertex indexing convention** (pervasive, memorize this): a face has 4 vertices;
an edge/vertex global id `i` maps to face `i>>2` and local corner `i&3`. Helpers:
`NextInEdge(id)`, `PrevInEdge(id)`, `GetOppositeEdge(id) = id^2`. Doors are keyed by
`GetDoorKey(a,b)` = the two face ids packed low<<high into a `uint64_t`.

### Editing: ControllerFSM

`ControllerFSM` (`src/controllerfsm.{h,cpp}`) turns mouse/keyboard events
(`OnLeftDown/Up`, `OnMouseMove`, `OnDoubleClick`, `SetTool`) into geometry operations.
`Tool` and `State` enums live in `src/enums.hpp`. Tools: Create, Duplicate, Select,
Translate, Rotate, Scale, Slice, Extrude, Order, Face, plus gravity-specific tools.
Keyboard shortcuts for tools are `QShortcut` members on `MainWindow`. Moves are
staged (`BeginMove`/`CommitMove`/`CancelMove`) using `_scratch`/`_prev` vertex arrays
before being committed.

### Undo/redo

Every mutation goes through `Document::PushCommand`, which stores a
`CommandInterface` (`src/commandlist.h`) implementing `RollForward()`/`RollBack()`
(`TransformCommand`, `DeleteCommand`, `SettingCommand`, `DifferentialSetCommmand`,
etc.). `Undo`/`Redo` move the `m_command` cursor over `m_history`.

### Rendering

`GLViewWidget` (`src/glviewwidget.{h,cpp}`) is the `QOpenGLWidget` (GL 4.5 core). It
owns a `Shaders` bundle (`src/Shaders/shaders.h`) — a struct aggregating every shader
object (`ArrowShader`, `DoorShader`, `RoomOutlineShader`, `SelectedRoomShader`,
`TransparencyShader`, `UniformColorShader`, `MouseShader`, `BlitShader`,
`ComputeHistogram`) plus `DefaultTextures`/`DefaultVAOs`. Shaders derive from
Spehleon's `SimpleShaderBase`. Many render paths take `Shaders *` as their first
argument (`Document::RenderBackground`, `ControllerFSM::Render`, `Metaroom::gl`).

### File format

`Metaroom::Read`/`Write` (`src/metaroom.cpp`) is a hand-rolled binary format with a
4-byte magic, a `uint16` version (`VERSION = 6`; older versions gated by the
`VERSION_ADDED_*` enum in `metaroom.h`), face count, then the SoA arrays. When adding
a persisted room property, bump `VERSION`, add a `VERSION_ADDED_*` constant, and gate
the new field's read on `version >= ...` to stay backward-compatible.

## Conventions & gotchas

- **Coordinates are integer** (`glm::ivec2`/`i16vec2`) for room geometry; only
  rendering/zoom uses floats. Vertices are `i16` on disk.
- Errors surface through **loguru → Qt message boxes** (see `main.cpp` `LogHandler`):
  `LOG_F(ERROR, ...)` pops a dialog and closes the window; `FATAL` exits. Prefer
  `WARNING` for recoverable issues.
- Feature flags gate incomplete subsystems: `HAVE_FMOD 0` (music playback),
  `HAVE_WALL_TYPE 0`, `HAVE_UUID 1`. Check these before touching FMOD/wall-type code.
- `.pro.user*` files are QtCreator local state — do not treat as source of truth.
- `src/Layers/` and `src/Compresser/` are largely empty/WIP (only an `.autosave`);
  the live background code is `src/backgroundimage.{h,cpp}`.
- Generated `moc_*`, `ui_*`, and object files live in the external build dir, never
  in the source tree.

## Engine-facing defects to fix (owner worklist, 2026-11-17)

Found by the engine's climate/collision review and the loader fixes. The engine's account of what this editor
provides, and how each field is consumed, is `src/World/Metaroom/notes.md` in the superproject; read it before
changing the format. Remove an item here when it is fixed.

### Doors (`QuadTree::GetWriteDoors`, `src/quadtree.cpp`)

1. **Door ends are float fractions, so the two sides of a wall only agree to about half a unit.** `door_list.end`
   is `GetOverlap`'s float fraction of the edge. The engine loader has to accept a 0.5-unit mismatch between a
   door and its partner (`kDoorSpanTolerance`, `metaroomblueprint.cpp`). Overlap endpoints are projections of
   integer corners, so write them exactly: snap each end to the nearest integer unit along the edge (or to the
   other side's value) before writing. Alternatively, bump `VERSION` and store an integer unit offset instead
   of a fraction. Then both sides of a wall are bit-identical, and the engine's tolerance can go to 0.
2. **Sliver segments from un-snapped gap fill.** The gap fill compares floats directly (`if(begin < info[i].begin)`
   inserts a wall; `if(begin < 1.f)` appends one). A door ending at 0.99999994 therefore gets a ~0.00003-unit wall
   after it. The desert has 149 edges ending in such a zero-length `(-1, -1, 1.0)` record. Room 18 edge 3 also has
   an epsilon-length door to room 61 (span 0.99999994..1). Snap within an epsilon (or use item 1's integer ends),
   and never emit a segment shorter than one unit.
3. **Overlapping rooms are allowed, and each side of a wall resolves the overlap differently.** In the desert, room
   329's corner is at (-1866, 602) and room 367's is at (-1866, 601), so the two rooms overlap by one unit. As a
   result, room 368's door list on its shared wall with 367 gives the first unit to 329, while 367's says the whole
   wall opens to 368. That is the only asymmetric door in any shipped map. Fix the data: move 329's corner to
   y = 601. Then make the editor refuse (or snap) overlapping rooms. `TestDoorSymmetry` (Debug menu) should flag
   this case.
4. **Once 1-3 are fixed, the engine makes door asymmetry a load error.** Today it is a WARNING
   (`MetaroomBlueprint::AsymmetricDoors`, on branch `bug-door-face-bounds`).

### Sun exposure (owner: "the shade model isn't going to work, the editor needs fixed")

5. **Per-room directional/ambient shade can't tell the climate which walls the sun reaches.** The engine
   climate currently ignores shade (hard-coded 1) and guesses edge facing (`InferEdgeFacing`: an up-facing
   exterior edge is "Sky"). That guess is wrong for this format: sky is the type-1/2 rooms at the top, and an edge
   with no neighbour borders ground or the void. What the editor should author instead, for example per-edge
   exposure or the per-edge `faces` attribute the climate stage-2 spec once specified (phase 5, never built), is
   an owner design decision still to make. Whatever is chosen must be authored per edge, or derivable per edge.
   Until then, buried walls are lit and radiate to the sky, and the desert soak drifts.

### Room data

6. **Room-type names: three lists disagree.** `walltype_db.cpp`'s default list (7 Gravel, 8 Glass, 4 Steel), the
   comments in `game/Lifaundi/Config/Room Thermals.yaml` (4 Metal, 7 Glass, 8 Gravel), and
   `game/Lifaundi/room_types.json` (1 = "Wooden Walkway"; File->Load Walls). The engine treats 0-2 as open air
   (0 Atmosphere, 1 Upper Atmosphere, 2 Space) and 3-15 as wall materials. Room Thermals.yaml is SI (owner
   ruling, 2026-11-16), with rows `[type, density, cp, k, albedo, emissivity, h, depth]`. Pick one canonical list
   (owner decision) and have the editor read its names from that one source.
7. **Room order.** `AutoReseat` (sort by centre y, then by x in 128-unit bands) runs only when asked, and saving
   renumbers every room after a deleted one. Engine consumers keep the file order for cache locality and must not
   depend on it for correctness. Desert and forest are sorted; the mansion files are not. Owner decision: run
   AutoReseat on every save, or leave it advisory?
8. **Room colouring.** It is recomputed on every save (`color_rooms.cpp`, a distance-2 backtracking colouring with
   classes 0 / 1-3 / >=4, 9-13 colours in shipped maps). Its ids change on every re-save, and the engine uses it
   only for a debug overlay. It is not a 4-colouring. The file's count byte is the maximum id, and the engine's
   `MetaroomBlueprint::NoColorsUsed()` reads it as N+1. Owner decision: keep it and name a consumer, or remove it from the writer, the
   format (bump `VERSION`) and the engine loader. The colouring runs on a raw `std::thread`
   (`metaroom.cpp:273`). The superproject forbids `std::thread`; whether that rule covers Tooling is the owner's
   call.
9. **Music.** -1 (0xFF) means no track, and index 0 is a real track (the engine's `track()` was fixed to match).
   `Write` copies `_music` and only then remaps through `GetTrackList`. The result is correct only because
   `MainWindow::fileSave` calls `GetTrackList` first. Remap before the copy.
10. **Audio, depth.** Both are written, and the engine loads them (`m_audio`, `m_depth` in `metaroomblueprint.cpp`),
    but nothing consumes them: `audioProperties()` has no caller and `m_depth` has no getter. The engine keeps no
    separate draw-distance field. Owner decision: consume them or drop the controls.
11. **`_color`** is allocated in `MetaroomMemory` and never saved. Drop it or document it as editor-only.
12. **Winding.** `ArrangeCounterClockwise` produces clockwise corners in the file's +y-up frame (942/942 desert
    rooms). The engine relies on this: `lf_Metaroom::normal() = ortho(ray)` points into the room, and the
    climate now negates it. Rename the function to match what it does, or flip it together with every engine
    consumer. Do not change one side alone.
13. **Gravity** is stored as (0, +9.81) and the engine negates y at load. That is correct, but it reads as "up" to
    anyone using the editor's y-up vertex frame. Say so wherever gravity is edited.

### Round-trip test gaps

14. `tests/metaroom_file_gtest.cpp` checks rooms and permeabilities only. Add colours (if kept), music, shade,
    depth, door ends, and door symmetry (no asymmetric pair, no segment shorter than one unit) to the
    round-trip snapshot.
