# Changelog

All notable changes since v0.5.0.

---

## Unreleased

_No unreleased changes._

---

## v1.0.0-rc3

### Changed
- **Debug module** — renamed Lua module/file `p5.cdp` (`lua/p5/cdp.lua`) to `p5.debug` (`lua/p5/debug.lua`); updated internal requires and debug panel filetype/namespace.

### Fixed
- **CDP panel timestamps** — panel no longer always prefixes console timestamps; timestamp display is controlled by config (`server.timestamps`, default `false`, overridable via `cdp.timestamps`).
- **p5d timestamps** — plugin now passes `--timestamps` / `--no-timestamps` to `p5d` so daemon log timestamp behavior follows config.

---

## v1.0.0-rc1

### Changed
- **Commands (breaking)** — renamed `:P5` subcommands: `server` → `srv`, `install` → `add`, `uninstall` → `rm`, `list` → `ls`, `cdp` → `dbg`. Old names were removed.
- **README** — clarify that `p5.nvim` is a Neovim wrapper over [`p5d`](https://github.com/prjctimg/p5d).

### Fixed
- **CDP panel** — closing/toggling the CDP panel no longer emits a notification and no longer tears down the CDP session/browser/SSE; panel close only hides the window, while full shutdown happens on server stop/Neovim exit.
- **Process cleanup** — stop spawned `p5d` and shut down CDP resources on `VimLeavePre` to avoid ghost daemon processes after Neovim exits.

---

## v0.8.25

### Fixed
- **Docs** — update p5 help page version headers to 2.4.0; remove stale `:P5 create --1.x` reference from `doc/p5-nvim.txt`

---

## v0.8.24

### Added
- **Verbose server logging** — `server.verbose` config / `p5d --verbose`; p5d emits structured colored logs for startup, reload, CDP, shutdown; Neovim echoes and colorizes server output lines

---

## v0.8.23

### Fixed
- **Server robustness** — `p5d` CDP connect HTTP probe now times out; CDP in-flight request tracking capped to prevent unbounded growth; live reload WS disconnect cleans closed clients
- **p5d auto-install** — missing `p5d` is auto-installed during plugin setup and on server start using `scripts/install-p5d.sh` (lazy.nvim `build` hook script)

### Changed
- **Gist clone** — normalize `vim.NIL`/empty gist descriptions before trimming to avoid errors

---

## v0.8.22

### Fixed
- **Live reload** — embedded console/livereload inject scripts in `p5d` (with on-disk overrides) so live reload and browser hooks work with standalone/prebuilt binaries; `p5d` now accepts `--dir`/`--watch-dir` and the plugin starts it against the current sketchspace so the daemon serves/watches the correct directory
- **Sketch assets & serving** — materialize/refresh essential sketch assets (`p5.json`, `tsconfig.json`, bundled types, `assets/libs/libs.js`, favicon) at expected paths, avoid runtime fallbacks, add CORS/OPTIONS preflight and common p5 path aliases, and auto-fetch/cache the resolved **unminified** `p5.js` release with validation/replacement of truncated/invalid copies
- **Browser logs** — forward browser console output as `[browser] [LEVEL] ...` and echo it in Neovim
- **IntelliSense/types** — generate global-mode p5 declarations from `p5.d.ts` at runtime (Lua/`p5d`) instead of shipping a static `global.d.ts`, keeping types in sync with automata-updated `p5.d.ts`; generated `libs.js` includes `// @ts-nocheck`
- **p5.js version handling** — prefer valid cached/latest p5.js releases and remove hardcoded default p5.js version fallbacks
- **Gists** — prefer the first comment by the gist author as the sketch description/title when a gist has no description (clone/list), instead of relying on a commit/gist-id fallback
- **Cross-platform & Windows** — platform-aware cache dirs and browser detection, `p5d`/`p5d.exe` discovery, Windows-aware install flow, and improved path/OS handling for Windows compatibility

### Changed
- **Release/build** — build x86_64 targets with baseline `-C target-cpu=x86-64` for legacy hardware compatibility; expand release matrix (add `x86_64-windows`, `x86_64-darwin`) with Windows artifact packaging/checksums

---

## v0.8.21

### Fixed
- **Live reload** — file watcher now detects new and modified watched files in sketchspaces, avoids initial-scan reload bursts, and reliably broadcasts reloads on save (with debounce/stability handling)
- **CDP stream events** — connected `/api/cdp/stream` NDJSON events now include the event `type` in payloads so clients receive correctly typed console/network/debugger/perf/status events

### Added
- **Grimoire tasks** — `Grimoire.toml` with sigils for build, release build, install, check, Rust tests, Lua tests, and all tests (`grimoire cast ...`)

---

## v0.7.13

### Added
- **Debugger watches** — add/remove watch expressions in the Debug tab (`w`/`W`, `:P5 cdp watch <expr>`), auto-evaluated when paused
- **Object expansion for watches** — expandable one-level property inspection for object watch results (`e` in Debug tab, via `Runtime.getProperties`)
- **Breakpoint management** — breakpoints are tracked and can be removed from the Debug tab (`d`) and via server API (`POST /api/cdp/debug/remove`, `GET /api/cdp/debug/breakpoints`)
- **Paused scope inspection** — Debug tab shows `this` and local/closure/block/catch scope values for the top paused frame
- **Network log details** — request log now includes type/MIME and size (when available)
- `:P5 cdp stats` alias for the runtime stats tab

### Changed
- **CDP panel naming/docs** — panel described as a lightweight CDP debug panel (not a full Chrome DevTools UI); tab 5 labeled **Stats** (sampled `Performance.metrics`, not a trace/profiler)
- **Eval behavior** — removed server-side substring "dangerous pattern" filter (browser-context eval; previous filter was not real security)
- README and `doc/p5-nvim.txt` updated to reflect actual capabilities and limits

### Fixed
- Vim help manpages: converted heading link tags to target tags so Table of Contents entries jump to headings

### Docs/Assets
- Bundled `assets/types/p5.d.ts` updated to p5 `2.4.0` (`assets/types/.p5-version` updated). p5 API help pages (`doc/p5-*.txt`) remain automata-generated/synced artifacts; TOC jump targets fixed in-repo.

### Fixed (previously unreleased)
- **Console levels** — CDP console entries read the real `Runtime.consoleAPICalled` `type` field (previously read a non-existent `level`, so every Captured message showed as `log` and Console-tab filtering never worked); `console.assert` failures now show as errors
- **`cdp.remote_debugging_port`** — the dev server now forwards the port to `server.py` (`--cdp-port`) so a non-default debug port actually connects to Chrome
- **Server config wiring** — `server.port` / `server.auto_open_browser` / `server.live_reload.*` are merged into the server config at the top level (`setup()` was nesting them under `server.config.server.*`, so they were silently ignored)
- **Bounded stream reconnect** — the CDP SSE stream reconnect is capped at 5 attempts with exponential backoff instead of retrying forever
- **Perf baseline** — the FPS `Frames` baseline is reset on disconnect so reconnect/reload can't show a bogus delta

### Changed (previously unreleased)
- Removed the undocumented `server.auto_start` option (`autocmds.server_on_enter` is the supported way to auto-start the server)
- Docs corrected: dropped non-existent `:P5 create --1.x`, fixed `:P5 sync libs`/`:P5 gist` references and the gist `description` claim in `p5.json`

---

## v0.7.12

### Changed
- **Honest FPS** — Perf tab FPS is computed from Chrome's `Performance.metrics` `Frames` counter deltas (plus `JSHeapUsedSize`, `Nodes`, `JSEventListeners`) instead of a fabricated `fps: 60`
- **Chrome isolation** — CDP launches Chrome with a temp `--user-data-dir` + `--remote-debugging-address=127.0.0.1`, so the debug port is bound even when a regular Chrome instance is already running; the temp profile is removed on close (`cdp.close_browser_on_close`)
- **Console dedupe** — the injectable `console.js` fallback now unhooks while CDP is connected, so messages aren't double-captured
- **HUD keymaps opt-out** — `cdp.keymaps = false` disables the HUD keymap table (it remains HUD-only)
- **Heap split** — the Perf tab reports used/total heap (`JSHeapUsedSize` / `JSHeapTotalSize`) instead of always showing the total
- **First-sample FPS** — the first perf sample no longer shows a fabricated `0 fps` while the Frames baseline is seeded
- **Live canvas state** — the Info tab now populates p5 mode, canvas size, frame rate, and frame count by evaluating in the page on connect and tab switch

### Fixed
- **Breakpoints** — resolve against the served script URL (`scriptParsed` scriptId map, exact URL or basename) instead of a bare filename that V8's `setBreakpointByUrl` never matched
- **Pause eval** — expressions evaluate on the current call frame while paused via `Debugger.evaluateOnCallFrame`
- **Paused highlight** — `_highlight_paused` no longer double-appends the basename (`sketch.jssketch.js`)
- **Missing inject scripts** — `assets/inject/console.js`/`livereload.js` were gitignored by an ineffective pattern and never shipped; now tracked
- **Screenshots** — `screenshot` decodes Chrome's base64 PNG (via `vim.base64.decode`) instead of writing the base64 text to the file, producing a valid image
- **Page selection** — CDP connect prefers the page served from the dev server's origin instead of always targeting the first tab
- **Reload without cache** — `Page.reload` now sends `ignoreCache` so p5 asset/sketch changes are actually picked up
- **Pause exceptions validation** — the `pauseExceptions` endpoint rejects invalid states (`none`/`uncaught`/`all` only) instead of passing them through to CDP

### Added
- CDP commands `pause`, `pauseExceptions [none|uncaught|all]`, `reload`, `screenshot [path]`, `network_clear` (server-side) with HUD keymaps `p`/`P`/`R`/`S`
- `/api/cdp/debug/pause`, `/api/cdp/debug/pauseExceptions`, `/api/cdp/page/reload`, `/api/cdp/page/screenshot` endpoints; `DELETE /api/cdp/network` now routed; `Page.enable` on connect
- `--cdp-port` CLI flag for the dev server
- Server `server_starting` watchdog so a failed validation can no longer permanently block restarts

---

## v0.7.11

### Changed
- **Fast create** — scaffold + open `sketch.js` immediately; p5.js hydrates from versioned cache/CDN in the background
- **Sketch mode** — prompt for global vs instance on create (configurable via `sketch.mode`); stored in `p5.json`
- **Version cache** — `~/.cache/p5.nvim/meta.json` + `versions/<ver>/p5.js`; offline uses cache; newer version prompts on create/setup
- **Types** — copy plugin-shipped `assets/types` (automata) instead of downloading raw CDN `.d.ts` files
- **Docs** — p5 API vim help owned by automata; removed local `scripts/gen-docs.sh` pipeline

### Fixed
- **Version meta round-trip** — legacy `write_json(string)` cache could not be read back offline

---

## v0.7.0-alpha.3

> Tag: `v0.7.0-alpha.3` — fix: eliminate all E5560 fast-event-context errors in async callbacks, consolidate CDN URLs, remove dead library references

### Fixes
- **E5560 in async callbacks** — replaced all `vim.fn.*` calls inside `vim.system`/`jobstart` callbacks with context-safe alternatives: `vim.fn.writefile` → `io.open`, `vim.fn.delete` → `core.rmtree` (UV-based recursive delete), `vim.fn.mkdir` → `vim.uv.fs_mkdir`, `vim.fn.json_decode/encode` → `vim.json.decode/encode`
- **`core.notify` always schedules** — wrapped `vim.notify` call in `vim.schedule` so it's safe from any context
- **`core.read_json`/`write_json`** — replaced `vim.fn.*` calls with `io.open` + `vim.json.*` to work in async contexts
- **`core.rmtree`** — new UV-based recursive directory deletion (`vim.uv.fs_scandir`/`fs_unlink`/`fs_rmdir`), safe in fast event context
- **`gist.lua` step-runner** — all error/early-exit branches now call `next_step()` instead of bare `return` (prevents silent hangs); removed undefined `wrap_cb` reference (LSP error)
- **`p5-v2.sound.js` removed** — not bundled for p5 v2.x; sound merged into core
- **Broken unpkg types URLs removed** — `ml5` and `p5.speech` type URLs returned 404

### Refactoring
- **CDN URL consolidation** — `project.cdn = { lib, types }` module-level constants, referenced by both `project.lua` and `commands.lua` instead of duplicating hardcoded strings

### Tests
- **Integration tests fixed** — `done`-reset race conditions fixed between sequential async calls; assertions updated for `io.open` read (trailing newline)
- **All 121 tests pass** — 115 unit tests + 6 integration tests
- **Manual gist creation verified** — E5560-free async gist create

---

## v0.7.0-alpha.2

> Tag: `v0.7.0-alpha.2` — fix: server blocking, CDP layout, gist edit save error, async CDP calls, and p5.json version field

### Fixes
- **Server blocking** — detached all `jobstart` calls (server, browser-Chrome, fallback browser); reduced browser/console launch defer from 2000ms to 500ms
- **CDP horizontal layout** — window creation now uses `core.split_cmd` respecting `C.config.view.position` and `view.height` instead of hardcoded `botright 10new`
- **CDP async calls** — converted all remaining `vim.fn.system` calls in `cdp.lua` (connect, disconnect, status, set_breakpoint, continue, step, step_in, step_out) to `vim.fn.jobstart` with callbacks
- **p5.json version field** — `cdn_url` and `cdn_version` are now always computed before the asset cache check, ensuring `override_version` is always passed to `p5_version` regardless of cache state
- **Gist edit save error** — `BufWriteCmd` autocmd now sets `modified = false` immediately before the save branch (not only in the `on_done` callback), fixing re-save issues; added default no-op callback to `G.get_comment`
- **P5 setup** — restructured as a step-runner chain: async gist fetch → create default sketch.js → download v2 assets if not cached → copy assets and install libs
- **Project syntax error** — fixed missing `end` closing `vim.schedule` in `project.lua:217`

### Refactoring
- **gist.lua** — converted all synchronous `vim.fn.system` calls to async `vim.system` with callbacks; replaced recursive callback chaining with `step_runner` pattern in `G.create` and `G.sync`
- **cdp.lua** — converted `vim.fn.system` to `vim.fn.jobstart` for all CDP operations; window creation respects config position
- **server.lua** — detached all process launches; defer time reduced
- **commands.lua** — `handlers.setup` rewritten as async step-runner
- **init.lua** — added `view` config (position, height) for CDP window
- **project.lua** — CDN version computation moved before cache check

### Tests
- **gist_spec.lua** — updated all mocks from `vim.fn.system` to `vim.system` with callback pattern (20 tests, all green)
- **gist_integration_spec.lua** — converted sync calls to async with `vim.wait()` pattern (6 tests)

---

---

## v0.6.1-alpha.1

> Tag: `v0.6.1-alpha.1` — fix: resolve gist sync/edit hang caused by `gh gist edit --desc` in non-interactive mode

### Highlights
- Fixed `G.sync` and `G.edit` hanging when `gh gist edit --desc` blocks in non-interactive mode (gh ≥2.89)
- `P5 sync` deprecated; use `P5 gist sync` and `P5 update` instead
- `P5 gist sync` — gist sync moved to gist subcommand
- `P5 update [libs...]` — update all or specific installed libraries (replaces `P5 sync libs`)
- SHA256 integrity verification removed (dead code that blocked library installs)
- Gist creation and comment fixes; integration tests added

### Features
- `:P5 gist sync` — bidirectional gist sync via `gist` subcommand
- `:P5 update [libs...]` — update installed libraries (all if no args, specific if named)
- `:P5 sync` deprecated — shows error with migration hint
- Updated menu: "Sync" → "Update libraries", "Create gist" separated

### Fixes
- **G.sync hang** — replaced `gh gist edit --desc` with `gh api -X PATCH /gists/:id -f description=` to avoid blocking in non-interactive mode
- **G.edit hang** — same `gh gist edit --desc` → `gh api -X PATCH` fix
- **G.create empty description** — guard added: requires a description before creating a gist
- **G.create_comment** — now sends JSON body via `--input` file instead of raw `-f body=` argument, fixing gh CLI argument parsing
- **Temp file cleanup** — migrated `vim.fn.delete(temp_file)` → `vim.uv.fs_unlink(temp_file)` for consistency
- **SHA256 verification removed** — `core.verify_hash`, `expected_hash` option, and CI hash computation stripped; hash mismatches were silently blocking library installs
- **Unit tests** — added `G.create_comment` JSON body test and `G.create` unit test suite

### Refactoring
- `core.fetch` — removed integrity check and retry logic; unused `verify_hash` function deleted
- `gist.lua` — flattened deeply nested conditionals in `G.create` callback; moved sync title-update into callback chain instead of fire-and-forget `vim.fn.system`
- `init.lua` — extracted `handlers.update` for `:P5 update`; simplified `handlers.sync` to deprecation stub
- `libraries.lua` — dropped `expected_hash` from all `core.fetch` calls
- CI — removed `hashlib` import and `get_file_sha256` computation from `update-p5libs.yml`

---

## v0.7.0-alpha.1

> Tag: `v0.7.0-alpha.1` — fix: create project before downloading v2 assets; rebranding

### Highlights
- `:P5 create` now creates the project skeleton immediately and downloads v2 assets in background
- p5.js v2 CDN URL updated to working version; `p5.sound.min.js` removed from v2 download chain (sound is built into core in 2.x)
- Rebranded logo and updated license

### Fixes
- **P5 create blocking download** — project skeleton (dir, files, sketch.js, navigation) now created immediately; v2 assets download in background; download failure no longer blocks creation
- **P5 create v2 CDN URL** — switched from `cdnjs.cloudflare.com/ajax/libs/p5.js/2.0.0` to `cdn.jsdelivr.net/npm/p5@2.0.5` for reliable version availability
- **P5 create v2 sound removed** — `p5.sound.min.js` no longer downloaded for v2 (sound merged into core in p5.js 2.x), fixing a 404 that silently blocked project creation
- **P5 create v2 types** — types download made best-effort; silently skipped when unavailable (v2 has no official types yet)

### Refactoring
- `project.lua` — restructured `create_project` to separate skeleton creation from asset download; v2 download chain simplified (sound removed, types best-effort); CDN switched to jsdelivr

### Docs
- Updated README with new screenshot, P5 create types note, and license text

---

## v0.6.0-alpha-7b9accc

> Tag: `7b9accc` — Merge branch 'pr/gist-edit'

### Highlights
- Bidirectional gist sync with per-item conflict prompts
- Gist `p5.json` stores metadata as an object (`url`, `title`, `description`) instead of a plain URL string
- Gist edit command updates both remote (GitHub) and local (`p5.json`) metadata
- Console insert mode disabled — terminal mode is blocked on focus
- **100+ p5.js code snippets** in VS Code JSON format, auto-discovered from runtimepath
- Codebase-wide cleanup: modernized APIs (`vim.system`), removed dead code, normalized notification levels

### Features
- `:P5 gist edit` — edit gist title or first comment; changes sync to both remote and `p5.json`
- `:P5 sync gist` — bidirectional sync with per-item prompts (title, description, source files)
- **Snippets** — 100+ p5.js snippets in `snippets/p5.js.json` with `p5-` prefix trigger convention
  - Lifecycle (setup, draw, preload, full sketch skeleton)
  - Paired constructs (push/pop, beginShape/endShape, loadPixels/updatePixels, createGraphics)
  - All vertex call types (vertex, curveVertex, bezierVertex, quadraticVertex)
  - Basic shapes, color & style, transformations, math & vector
  - Typography, images, events, 3D/WebGL, DOM, sound, IO
  - Common idioms (grid loop, polar loop, particles, bounce, fadeout, color palette)
  - Works with LuaSnip (from_vscode loader), blink.cmp (default/ luasnip preset), nvim-cmp
- **Removed** SHA256 integrity verification during library downloads — hash mismatches were blocking installs; `core.fetch` simplified, `libs.json` sha256 fields dropped, CI no longer computes hashes

### Gist URL format change

The `gist` field in `p5.json` now stores an object instead of a plain URL string:

```diff
- "gist": "https://gist.github.com/user/abc123"
+ "gist": {
+   "url": "user/abc123",
+   "title": "My Sketch",
+   "description": "First comment body"
+ }
```

Legacy string-format gists are still read correctly on upgrade.

### Gist Sync Flow

```mermaid
flowchart TD
    A[P5 sync gist] --> B[Fetch remote gist + first comment]
    B --> C[Compare local vs remote for title, desc, each file]
    C --> D{Build diff summary}
    D --> E{Any diffs?}
    E -->|No| F[Up to date]
    E -->|Yes| G[Single prompt: Apply all remote / Apply all local / Skip]
    G --> H[Apply chosen direction]
    H --> I[Write pulled files to disk + update p5.json]
    H --> J[Push local files to remote + update title/comment]
    I --> K[Done]
    J --> K
```

### Gist Create Flow

```mermaid
flowchart LR
    A[P5 gist] --> B[Copy includes to temp dir]
    B --> C[gh gist create --public --desc]
    C --> D[Extract gist ID from URL]
    D --> E[Fetch gist description via GH API]
    D --> F[Fetch first comment body]
    E --> G[Store gist = {url, title, desc} in p5.json]
    F --> G
    G --> H[Upload p5.json to gist via gh gist edit]
    H --> I[Done]
```

### Refactoring
- **gist.lua**:
  - `G.sync` replaces `G.update` — bidirectional comparison with prompts
  - `G.current` returns `{ id, url, title, description }` from object format
  - `G.create` stores full gist object with title and description metadata
  - `G.edit` updates both remote API and local `p5.json`
  - `clone_gist` writes gist metadata into cloned project's `p5.json`
  - Added missing `list_user_gists` and `clone_gist` helper functions
  - Removed redundant `G.skchbk_browse_remote` (unified into `G.clone`)
  - `G.update` → `G.sync` converted to async `vim.system` with recursive callback chaining
- **console.lua**: Disabled terminal/insert mode on console buffer; fixed `connected` variable scope; added cleanup on hide (jobstop + term close)
- **core.lua**: Removed dead `require_snacks`, redundant nil checks, cleaned up comments
- **health.lua**: Expanded checks (bundled libs, server script, websockets, gist metadata fields, python detection)
- **server.lua**: Removed duplicated validation checks, normalized notification levels
- **init.lua**: `handlers.sync` calls `gist.sync()` instead of `gist.update()`
- Normalized non-fatal notification levels from `"error"` to `"warn"` across all modules

---

## v0.6.0

> Tag: `3d11940` — feat: add skchbk command for cloning gist-based sketchbooks

### Features
- `:P5 skchbk` — clone all gists from a GitHub user's sketchbook into a local `skchbk/` directory
- `:P5 skchbk list` — browse local sketches or prompt to clone from remote
- Gists are organized into subdirectories named by slugified description
- Each cloned gist includes a `README.md` with the first comment body
- `skchbk/` directory is automatically excluded from gist uploads

### Sketchbook Clone Flow

```mermaid
flowchart TD
    A[P5 skchbk] --> B{User configured?}
    B -->|Yes| C[Clone all gists from user]
    B -->|No| D[Prompt for username]
    D --> C
    C --> E[gh api /users/user/gists --paginate]
    E --> F[For each gist]
    F --> G[Slugify description → directory name]
    G --> H{Directory exists?}
    H -->|Yes| I[Skip]
    H -->|No| J[gh api /gists/id → get files]
    J --> K[Write files to directory]
    J --> L[Fetch first comment body]
    L --> M[Write README.md]
    K --> F
    M --> F
    F --> N[Report: cloned / skipped / errors]
```

### Fixes
- Fixed issues with `:P5 create` and console commands (`b6626ea`)

---

## v0.5.1

> Tag: `60ae1af` — fix: resolve issues with create console commands

### Fixes
- Resolved timing/interaction issues between project creation and console initialization
- Fixed release workflow to properly commit version bumps in help files
- Updated release workflow and help file content

---

## v0.5.0

> Tag: `1937008` — feat: add integrity check for downloaded assets (#23)

### Features
- SHA256 integrity verification for downloaded p5.js assets
- Automatic retry on integrity check failure
- Cache layer for asset downloads with hash verification

### Changes
- `core.fetch` now supports `expected_hash` option for integrity verification
- Asset download in `P.create_project` validates hashes before proceeding
- Cache system uses `fs_copyfile` for efficient cache restoration
