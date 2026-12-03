# Game engine API and SDK — quick reference

How a game gets from your editor to the screen: you write a Lua module and a manifest, pack them into an `.arcade` file, upload it over the device's Wi-Fi portal, and the host app then runs it inside a sandboxed Lua runtime that can only draw through the engine's graphics interface and report scores through its record interface. The normative contract is [docs/lua-game-sdk.md](lua-game-sdk.md) and the C++ header [include/runtime/GameRuntime.h](../include/runtime/GameRuntime.h); this page is the tour.

See the [game engine architecture diagram](../README.md#game-engine-architecture) for the package, runtime and hardware flow.

## Lifecycle

The host runs one game at a time on one owner task, in fixed steps of **1/60 s**. After the menu selects a world:

```
load(source) → initialize(world, variant, seed, best, previous_session)
             → input(event, held) / tick(dt) / render() in a loop
             → snapshot() → take_record() → export_session()
```

A Lua error at any point makes the instance **unloadable**; the host stops dispatching, shows a recoverable game-error screen, and only a successful reinitialization restores it. A failed NVS write keeps the score in RAM (`PendingScores`) and retries.

## Game module (main.lua)

A UTF-8 Lua source file returning a plain table — callbacks are ordinary functions, not methods:

| Member | Signature | Notes |
|---|---|---|
| `api_version` | `= 1` | required; the loader rejects other values |
| `init` | `(world_id, variant, seed, best, previous_session)` | fresh run state; `best` is the stored record |
| `input` | `(event, held_mask)` | only between ticks; see profiles below |
| `tick` | `(dt)` | exactly one fixed 1/60 s step |
| `render` | `()` | the only place drawing is allowed |
| `snapshot` | `() → state, score, best` | three integers; state 0–3 |
| `take_record` | `() → nil or best` | `nil` keeps the stored record |
| `export_session` | `() → byte string` | ≤ 128 bytes, discarded on boot |

## Input events and control profiles

Event IDs (stable SDK values, defined in `GameRuntime.h`): `Action`=1, `Left`=2, `Right`=3, `Rotate`=4, `SoftDrop`=5, `Buttons`=6. The held mask carries bit 1 = top button, bit 2 = bottom button; a held two-button chord (Tetris soft drop) arrives with mask 3.

The manifest's `controls` field picks how the two physical buttons map to events:

| Profile | Mapping |
|---|---|
| `action_only` | bottom = Action; top is a no-op |
| `tetris` | top/bottom = Left/Right; short both-tap = Rotate; hold both = repeated SoftDrop |
| `shooter` | top/bottom = Left/Right; firing is the game's own business |
| `racing` | top/bottom = one lane left/right; driving is automatic |
| `rhythm` | raw debounced state via `Buttons`: 0 released, 1 top, 2 bottom, 3 both; older firmware rejects the profile |

## Drawing API (`arcade`)

Available only inside `render()`. Colors are RGB565 integers; coordinates are integers; out-of-bounds draws fail the render call.

| Call | Parameters |
|---|---|
| `clear(color)` | fill the whole screen |
| `fill_rect(x, y, w, h, color)` | solid rectangle |
| `draw_rect(x, y, w, h, color)` | outline |
| `line(x1, y1, x2, y2, color)` | straight line |
| `circle(x, y, r, color, filled)` | circle outline or disc |
| `pixel(x, y, color)` | single pixel |
| `text(x, y, font, alignment, fg, bg, s)` | font 1/2/4; alignment 0 left / 1 center / 2 right; ≤ 64 bytes |
| `f32(x)` | round to native float32 for host/render parity |
| `battery()` | availability + percent; render context only |

## Sandbox limits

- Source ≤ 32 KiB, streamed; no I/O, `load`, `coroutine`, `debug`, protected calls or unrestricted metatables.
- Allowlisted globals only: base (`assert`, `error`, `ipairs`, `next`, `pairs`, `select`, `tonumber`, `type`, `tostring`), `math` (`abs`, `ceil`, `floor`, `fmod`, `max`, `min`, `modf`, `sin`, `cos`, `sqrt`, `atan`, `pi`), `string` (`byte`, `char`, `len`, `sub`).
- Per-render draw-call and work quotas (cost units approximate pixels).

## Packaging and installation

`manifest.json` (see [examples/tap_target/manifest.json](../examples/tap_target/manifest.json)): `schema_version`, `id`, `version`, `api_version`, `runtime: "lua"`, `entry`, and up to four `worlds` — each with `id`, `title`, `variant`, `orientation` (`landscape`/`portrait`) and `controls` (profile name). Built-in package ids are reserved and rejected.

```sh
python3 tools/pack_game.py examples/tap_target/manifest.json tap_target.arcade
```

The `.arcade` file is a fixed little-endian envelope with a SHA-256 digest over everything else — no ZIP, JSON parser or native payloads. The device installs it via the [Wi-Fi portal](wifi-game-portal.md): staged upload → digest and manifest checks → a trial-run validation in the engine → atomic commit to one of 16 flash slots. The portal AP and Wi-Fi shut down when the 10-minute session ends.

## Where the pieces live

| Piece | Location |
|---|---|
| Engine contract (events, graphics, runtime interface) | `include/runtime/GameRuntime.h` |
| Lua host, sandbox and `arcade` module | `src/runtime/LuaGameRuntime.cpp`, `LuaVm.h`, `BoundedAllocator.h` |
| Catalog, launcher, score persistence | `src/runtime/GameCatalog.cpp`, `GameLauncher.cpp`, `PendingScores.h` |
| Package format, store, portal | `include/runtime/PackageFormat.h`, `src/runtime/PackageStore.cpp`, `WifiPortal.cpp` |
| Vendored Lua 5.4 | `lib/arcade_lua/` |
| Host app (menu, loop, sleep, display) | `src/runtime/ArcadeApp.cpp`, `src/main.cpp` |
| Sample game and packer | `examples/tap_target/`, `tools/pack_game.py` |
