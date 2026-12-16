![](./logo.png)

![](image.png)

# `p5.nvim` 🌸

> Better editor support for p5.js sketchspaces in Neovim.

`p5.nvim` is essentially a Lua wrapper over
[`p5d`](https://github.com/prjctimg/p5d) and makes it more fun to manage and
publish sketchspaces in Neovim.

[![Release](https://img.shields.io/github/v/release/prjctimg/p5.nvim)](https://github.com/prjctimg/p5.nvim/releases/latest)
[![Tests](https://github.com/prjctimg/p5.nvim/actions/workflows/release.yml/badge.svg)](https://github.com/prjctimg/p5.nvim/actions/workflows/release.yml)

## On this page

- [Features](#features-)
- [Requirements](#requirements-)
- [Installation](#installation-)
- [What's a sketchspace?](#whats-a-sketchspace)
- [Quick Start](#quick-start-)
- [Commands](#commands-)
- [Snippets](#snippets-)
- [Configuration](#configuration-)
- [Auto Commands](#auto-commands-)
- [Troubleshooting](#troubleshooting-)
- [Doc Generation](#doc-generation-)
- [Contributors](#contributors)
- [License](#license-)

---

## Features ✨

- Live Server 🚀 - Auto-reload preview in browser
- Package Management 📦 - Install contributor libraries
- Sketchspace 📁 - Minimal project setup
- GitHub Gist 🔗 - Share sketches (synced to sketchspace)
- CDP debug panel 🛠️ - Chrome DevTools Protocol-backed panel for sketches:
  Console logs, Network requests, JS eval, Debugger
  (breakpoints/stepping/scopes), runtime Stats, and project Info
- p5.js Docs 📖 - Built-in reference (`:help p5.nvim`)
- Snippets ✂️ - 100+ p5.js code snippets (VS Code JSON format, compatible with
  luasnip, blink.cmp, nvim-cmp)

---

## Requirements 📋

- `nvim` >= 0.11.0
- `curl` (used by CDP panel / console streaming integration)
- [p5d](https://github.com/prjctimg/p5d) (auto-installed by the plugin)

---

## Installation 💾

```lua
-- lazy.nvim
{
  "prjctimg/p5.nvim",
  dependencies = {
    "nvim-lua/plenary.nvim",
  },
  build = "./scripts/install-p5d.sh",
  config = function()
    require("p5").setup({})
  end
}
```

The install step downloads a prebuilt `p5d` binary for your platform from
[p5d Releases](https://github.com/prjctimg/p5d/releases) when available. If
nomatching prebuilt is available, it clones
[prjctimg/p5d](https://github.com/prjctimg/p5d), builds it with Cargo, installs
the binary, and cleans up build artifacts. The binary is installed to
`~/.local/bin/p5d` (ensure it is in your `PATH`) and copied into the plugin

> root.

---

## What's a sketchspace?

A directory that has a `p5.json` file is called a `sketchspace`. The file looks
like this:

```json
{
	"version": "2.0.0",
	"libs": {},
	"includes": ["sketch.js"],
	"gist": {
		"url": "username/gistId",
		"title": "My Sketch"
	}
}
```

- `version`: p5.js version to use
- `libs`: Object with library names as keys and their versions as values
- `includes`: Files to include in the Gist (default: `["sketch.js"]`)
- `gist`: Gist metadata object (optional) with `url` (`"user/gistId"`) and
  `title`

> [!important]
>
> This file is needed for setting up and running `sketchspaces`.
>
> It currently only works with `p5d`.

---

## Quick Start 🚀

```vim
P5 new my-sketch
P5 srv
P5 dbg
```

---

## Commands 📖

### :P5 (interactive menu)

Open a floating picker with all available commands. This is the default when
`:P5` is called without arguments.

```vim
:P5              # Open picker
```

The picker shows hotkeys, descriptions, and context-aware labels (e.g. "Stop
server" when the server is running vs "Start server" when it's not). Use `j`/`k`
(or arrows) to move, `<CR>` to run, a hotkey to jump, and `q` to close.

---

### :P5 new [name]

Create a new sketchspace by running `p5d init [sketch-name]` under the hood,
then open it in Neovim.

```vim
:P5 new my-sketch
:P5 new
```

Type definitions ship with the plugin (`assets/types/`, produced by
[automata](https://github.com/prjctimg/automata)) and are copied into the
sketchspace. The generated `tsconfig.json` enables `checkJs`. Create `.ts` files
alongside `.js` for full TypeScript support. Refresh types by updating the
plugin.

---

### :P5 init

Setup assets in current sketchspace.

Downloads files from gist (if configured), creates default sketch.js if missing,
copies assets, generates libs.js, and installs configured libraries.

```vim
:P5 init
```

---

### :P5 add [libs...]

Install contributor libraries. Use picker or specify directly.

```vim
:P5 add ml5
:P5 add ml5 rita p5play
:P5 add
```

### :P5 rm [libs...]

Remove installed libraries.

```vim
:P5 rm ml5
:P5 rm
```

---

### :P5 srv [port]

Start/stop the development server (toggle). Opens browser automatically and
enables live reload.

```vim
:P5 srv
:P5 srv 8080
```

Set `server.verbose = true` in setup (or pass `--verbose` to `p5d`) to see
pretty, color-coded daemon logs, reload state, and browser console/error output
in the terminal.

---

### :P5 dbg [subcommand]

Open a Chrome DevTools Protocol (CDP) debug panel for your p5.js sketch with 6
tabs. It is a lightweight in-editor view (not a full Chrome DevTools UI).

| Tab     | Key | What it shows                                                                                     |
| ------- | --- | ------------------------------------------------------------------------------------------------- |
| Console | `1` | Browser console logs/errors and exception stack traces (with basic level filter/search)           |
| Network | `2` | Request log: method, status, time, type/MIME/size (when available), URL, and load errors          |
| Eval    | `3` | Evaluate JS expressions in the page context (or current call frame while paused)                  |
| Debug   | `4` | Breakpoints (set/remove), pause/continue/step, call stack, and scope/`this` values when paused    |
| Stats   | `5` | Runtime metrics sampled from CDP `Performance.metrics` (FPS delta, JS heap, DOM nodes, listeners) |
| Info    | `6` | Project info, live canvas state (via eval), and LSP document symbols for the current buffer       |

```vim
:P5 dbg                # Toggle CDP panel
:P5 dbg connect        # Connect to Chrome debugger
:P5 dbg disconnect     # Disconnect
:P5 dbg status         # Show connection status
:P5 dbg eval <expr>    # Evaluate JS expression
:P5 dbg break <loc>    # Set breakpoint (e.g., sketch.js:12)
:P5 dbg continue       # Resume execution
:P5 dbg pause          # Pause execution
:P5 dbg pauseExceptions [none|uncaught|all]  # Pause on exceptions
:P5 dbg reload         # Reload the page
:P5 dbg screenshot [path]  # Save a screenshot of the page
:P5 dbg step           # Step over
:P5 dbg stepIn         # Step into
:P5 dbg stepOut        # Step out
:P5 dbg stats          # Open Stats tab
:P5 dbg network_clear  # Clear the network log
```

**CDP panel keymaps** (context-aware per tab, HUD only — set
`cdp.keymaps = false` to disable):

| Key         | Console    | Network    | Eval       | Debug             | Stats           | Info        |
| ----------- | ---------- | ---------- | ---------- | ----------------- | --------------- | ----------- |
| `1`-`6`     | Switch tab | Switch tab | Switch tab | Switch tab        | Switch tab      | Switch tab  |
| `q`/`<Esc>` | Close      | Close      | Close      | Close             | Close           | Close       |
| `c`         | Clear      | Clear      | Clear      | Clear             | Clear           | —           |
| `r`         | Refresh    | Refresh    | —          | —                 | Toggle sampling | Refresh LSP |
| `<CR>`      | —          | —          | Enter expr | Set BP            | —               | Jump to sym |
| `f`         | Filter     | —          | —          | —                 | —               | —           |
| `/`         | Search     | Search     | —          | —                 | —               | —           |
| `p`         | —          | —          | —          | Pause             | —               | —           |
| `P`         | —          | —          | —          | Pause on exc.     | —               | —           |
| `s`         | —          | —          | —          | Step over         | —               | —           |
| `i`         | —          | —          | —          | Step into         | —               | —           |
| `o`         | —          | —          | —          | Step out          | —               | —           |
| `x`         | —          | —          | —          | Continue          | —               | —           |
| `b`         | —          | —          | —          | Set breakpoint    | —               | —           |
| `d`         | —          | —          | —          | Remove breakpoint | —               | —           |
| `D`         | —          | Clear all  | —          | —                 | —               | —           |
| `R`         | Reload     | Reload     | Reload     | Reload            | Reload          | Reload      |
| `S`         | Screenshot | Screenshot | Screenshot | Screenshot        | Screenshot      | Screenshot  |
| `K`/`J`     | —          | —          | —          | —                 | —               | Nav symbols |
| `g`/`G`     | Top/Bot    | Top/Bot    | Top/Bot    | Top/Bot           | Top/Bot         | Top/Bot     |

**Keyboard shortcuts** example:

```lua
vim.keymap.set("n", "<leader>pd", ":P5 dbg<CR>", { desc = "Toggle CDP debug panel" })
```

**Browser flags:** When CDP is enabled, Chrome launches with graphics-debugging
flags: `--enable-gpu-rasterization`, `--disable-frame-rate-limit`,
`--enable-precise-memory-info`, and more. Configure via
`setup({ cdp = { browser_flags = { ... } } })`.

**Isolation:** The CDP Chrome instance always runs with its own temp
`--user-data-dir` (cleaned up on close when
`cdp.close_browser_on_close = true`), so the debugging port is bound even when a
regular Chrome/Chromium is already running.

**Troubleshooting — port not exposed:** If you launched Chrome manually with
`--remote-debugging-port` and nothing appears on that port, a pre-existing
Chrome instance likely ignored the flag. Quit all Chrome processes, or let
p5.nvim launch its own isolated instance (the default).

**Notes:** Breakpoints resolve against served script URLs, evaluation runs on
the current call frame while paused, `screenshot` saves a PNG, and reload
bypasses the cache. The panel targets the page served from the dev server origin
when connecting. Stats are sampled runtime metrics (not a Chrome Performance
trace/profiler).

---

### :P5 gist [desc|sync|edit]

Create, sync, or edit a GitHub Gist from your sketchspace.

```vim
:P5 gist "My awesome sketch"     # Create gist with title
:P5 gist                         # Prompt for title then create
:P5 gist sync                    # Bidirectional sync (title, description, files)
:P5 gist edit                    # Edit gist title or first comment
```

On creation, stores `gist` as an object in `p5.json` with `url` and `title`
(from the gist's description).

When syncing, compares remote vs local state and prompts per difference: title
(the gist description) and each source file. Files existing on only one side are
auto-accepted.

Use `:P5 gist edit` to change the title or first comment — changes sync both to
the remote gist and the local `p5.json`.

---

### :P5 update [libs...]

Update all installed libraries or specific ones.

```vim
:P5 update                       # Update all installed addons
:P5 update ml5 p5play            # Update specific libraries
```

---

### :P5 skchbk [list]

Clone all gists from a GitHub user into a local `skchbk/` directory. Each gist
is saved in its own subdirectory named after the gist description.

Requires a [dedicated GitHub account](https://docs.github.com/en/gists) whose
gists are all valid p5.js sketches.

```vim
:P5 skchbk                # Clone all gists from configured user
:P5 skchbk list           # Browse local sketches or browse/list remotely
```

If `skchbk/` doesn't exist or is empty, `:P5 skchbk list` prompts you to clone
all gists or browse them remotely and clone individual ones.

The `skchbk/` directory is automatically excluded from gist uploads.

---

### :P5 ls

Open a picker of recently used sketchspaces and change directory to the selected
one.

```vim
:P5 ls
```

---

### :P5 docs

Open the p5.nvim help docs (`:help p5.nvim`).

```vim
:P5 docs
```

---

## Snippets ✂️

p5.nvim ships with 100+ p5.js code snippets in VS Code JSON format. All snippets
use a `p5-` prefix to avoid conflicts with other snippet packs.

### Installation

Snippets are auto-discovered from runtimepath. Just add a snippet loader:

**LuaSnip:**

```lua
require("luasnip.loaders.from_vscode").lazy_load()
```

**blink.cmp (default preset):** Auto-discovered, zero configuration.

**blink.cmp (luasnip preset):**

```lua
-- Already using luasnip? snippets are auto-discovered via luasnip
sources = {
  default = { "lsp", "path", "snippets", "buffer" },
}
```

**nvim-cmp:**

```lua
cmp.setup({
  snippet = {
    expand = function(args)
      require("luasnip").lsp_expand(args.body)
    end,
  },
  sources = {
    { name = "luasnip" },
  },
})
```

### Trigger Convention

Type `p5-` followed by the snippet name in a `.js` file to trigger:

| Category          | Example Trigger                                                  | Expands To                       |
| ----------------- | ---------------------------------------------------------------- | -------------------------------- |
| Lifecycle         | `p5-sketch`, `p5-setup`, `p5-draw`, `p5-preload`                 | Full sketch skeleton or function |
| Paired constructs | `p5-push`, `p5-beginshape`, `p5-loadpixels`, `p5-creategraphics` | Block with open/close calls      |
| Vertex calls      | `p5-vertex`, `p5-curvevertex`, `p5-beziervertex`                 | Single vertex() inside shape     |
| Basic shapes      | `p5-canvas`, `p5-circle`, `p5-rect`, `p5-line`                   | Common 2D primitives             |
| Color & style     | `p5-fill`, `p5-stroke`, `p5-nofill`, `p5-colormode-hsb`          | Color and attribute setters      |
| Transformations   | `p5-translate`, `p5-rotate`, `p5-scale`                          | Coordinate transforms            |
| Math & vector     | `p5-map`, `p5-constrain`, `p5-random`, `p5-vector`               | Math utilities                   |
| Typography        | `p5-text`, `p5-textsize`, `p5-loadfont`, `p5-textalign`          | Text rendering                   |
| Images            | `p5-loadimage`, `p5-pixels`, `p5-tint`, `p5-filter`              | Image loading and processing     |
| Events            | `p5-mousepressed`, `p5-keypressed`, `p5-mousedragged`            | Input event handlers             |
| 3D / WebGL        | `p5-box`, `p5-sphere`, `p5-orbitcontrol`, `p5-texture`           | 3D primitives and lights         |
| DOM               | `p5-createslider`, `p5-createbutton`, `p5-createselect`          | UI elements                      |
| Sound             | `p5-loadsound`, `p5-fft`, `p5-oscillator`                        | Audio playback and analysis      |
| IO                | `p5-loadjson`, `p5-loadstrings`, `p5-savecanvas`                 | Data loading and saving          |
| Common idioms     | `p5-forgrid`, `p5-forpolar`, `p5-particles`, `p5-bounce`         | Multi-line patterns              |

### Example

Typing `p5-sketch` and expanding gives:

```javascript
function setup() {
	createCanvas(400, 400);
}

function draw() {
	background(220);
}
```

Typing `p5-beginshape` and expanding gives:

```javascript
beginShape();
vertex(x, y);
endShape(CLOSE);
```

All tab stops (`$1`, `$2`, etc.) are navigable; press `<Tab>` to jump between
them (requires luasnip or blink.cmp luasnip preset).

---

## Configuration ⚡

```lua
require("p5").setup({
  -- Server settings
  server = {
    port = 8000,                    -- Server port
    auto_open_browser = true,      -- Open browser automatically
    browser = "gui",               -- "gui" | "terminal-browser"
    browser_fallback = "gui",      -- "gui" | "log" when terminal-browser split is unavailable
    browser_split = "right",       -- "right" | "left" | "down" | "up"
    verbose = false,               -- Pretty p5d logs in terminal (--verbose)

    -- Live reload settings
    live_reload = {
      enabled = true,               -- Enable live reload
      port = 12002,                -- Live reload port
      debounce_ms = 300,           -- Debounce delay
      watch_extensions = {".js", ".css", ".html", ".json"},  -- Files to watch
      exclude_dirs = {".git", "node_modules", "dist", "build"}  -- Exclude directories
    }
  },

  -- Default sketch template mode: nil = prompt on :P5 new
  sketch = {
    mode = nil,                    -- "global" | "instance" | nil
  },

  -- Runtime p5.js version defaults
  p5 = {
    version = nil,                 -- pin default for new projects (nil = plugin default/cache)
    check_update = true,           -- prompt on create/setup when a newer version exists
  },

  -- Library settings
  libraries = {
    auto_update = false            -- Auto update libraries on setup
  },

  -- Sketchbook settings
  sketchbook = {
    user = ""                      -- GitHub username whose gists form the sketchbook
  },

  -- CDP debug panel settings
  cdp = {
    enabled = false,               -- Enable CDP (auto-enabled when panel opens)
    remote_debugging_port = 9222,  -- Chrome remote debugging port
    keymaps = true,                -- HUD keymaps (1-6 tabs, p/P/R/S, ...); false to disable
    close_browser_on_close = true, -- Kill the CDP Chrome instance and remove its temp profile on close
    browser_flags = {              -- Extra Chrome flags for graphics debugging
      "--enable-gpu-rasterization",
      "--disable-frame-rate-limit",
      "--disable-gpu-driver-bug-workarounds",
      "--enable-precise-memory-info",
      "--disable-software-rasterizer",
    },
  },

  view = {
    position = "below",
    height = 10,
  },
})
```

---

## Auto Commands 🔌

Toggle built-in autocmds via config to avoid boilerplate:

```lua
require("p5").setup({
  autocmds = {
    server_on_enter = false,      -- Auto-start server when opening sketch.js
    cdp_on_server_start = false,  -- Open CDP panel when server starts
    save_on_focus_lost = false,   -- Auto-save *.js on focus loss (triggers live reload)
    refresh_on_save = false,      -- Refresh CDP info tab when sketch.js is saved
    close_cdp_on_stop = true,     -- Close CDP panel when server stops
    reset_on_dir_change = false,  -- Reset CDP connection when changing directories
  },
})
```

Or, create your own:

```lua
-- Auto-start server when opening sketch.js
vim.api.nvim_create_autocmd({ "BufEnter" }, {
  pattern = "sketch.js",
  callback = function() vim.cmd("P5 srv") end,
})

-- Auto-open CDP panel when server starts
vim.api.nvim_create_autocmd({ "User", "P5ServerStarted" }, {
  callback = function() vim.cmd("P5 dbg") end,
})
```

---

## Troubleshooting 🔧

### Server Won't Start

Symptoms: running `:P5 srv` shows an error or nothing happens.

Solutions:

1. Ensure `p5d` is installed (the plugin can auto-install it, or run
   `./scripts/install-p5d.sh`):

   ```bash
   p5d --version
   ```

2. Check if the port is already in use:

   ```bash
   lsof -i :8000
   ```

3. Try a different port:

   ```vim
   :P5 srv 8080
   ```

4. Check Neovim notifications and run `:checkhealth p5` for diagnostics.

### Downloads Not Working

Library installation fails or downloads timeout.

Solutions:

1. Ensure curl is installed:

   ```bash
   curl --version
   ```

2. Check internet connection:

   ```bash
   curl -I https://cdnjs.cloudflare.com
   ```

3. Verify firewall isn't blocking `localhost` connections

4. Check that you're in a valid sketchspace (has `p5.json`)

### Gist Upload/Sync Fails

`:P5 gist` or `:P5 gist sync` shows an error.

Solutions:

1. Ensure GitHub CLI is installed:

   ```bash
   gh --version
   ```

2. Authenticate with GitHub:

   ```bash
   gh auth login
   ```

3. Verify gist URL in `p5.json` is valid:

   ```vim
   :edit p5.json
   ```

4. For sync failures, the gist may have been deleted - run `:P5 gist` to create
   a new one

### Library Install/Uninstall Fails

`:P5 add` or `:P5 rm` shows an error.

Solutions:

1. Verify you're in a sketchspace (directory with a `p5.json` file):

   ```bash
   ls p5.json
   ```

2. Check assets/libs directory is writable:

   ```bash
   ls -la assets/libs
   ```

3. Run setup first to initialize:

   ```vim
   :P5 init
   ```

---

## Doc Generation 📚

Plugin help (`doc/p5-nvim.txt`) is maintained in this repository.

p5.js API reference pages (`doc/p5-*.txt`, `doc/tags`) and bundled TypeScript
definitions (`assets/types/`) are produced by
[prjctimg/automata](https://github.com/prjctimg/automata) (`p5-sync` workflow)
and synced into this repo. Do not regenerate them locally.

---

## Contributors

<!-- CONTRIBUTORS -->
<p align="left">
  <a href="https://github.com/Petingoso"><img src="https://github.com/Petingoso.png?size=80" width="50" height="50" style="border-radius:50%;margin:4px;" alt="Petingoso"/></a> <a href="https://github.com/iseeheaven"><img src="https://github.com/iseeheaven.png?size=80" width="50" height="50" style="border-radius:50%;margin:4px;" alt="iseeheaven"/></a> <a href="https://github.com/prjctimg"><img src="https://github.com/prjctimg.png?size=80" width="50" height="50" style="border-radius:50%;margin:4px;" alt="prjctimg"/></a>
</p>
<!-- /CONTRIBUTORS -->

## License 📜

(c) 2026, [prjctimg](https://prjctimg.me)

This is free software, released under the GPL-3.0 license.
