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
[p5d Releases](https://github.com/prjctimg/p5d/releases) when available. If no
matching prebuilt is available, it clones
[prjctimg/p5d](https://github.com/prjctimg/p5d), builds it with Cargo, installs
the binary, and cleans up build artifacts. The binary is installed to
`~/.local/bin/p5d` (ensure it is in your `PATH`).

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

This file is needed for setting up and running sketchspaces.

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

Open a Chrome DevTools Protocol (CDP) debug panel for the current sketch (Console, Network, Eval, Debug, Stats, Info).

```vim
:P5 dbg                  # Toggle panel
:P5 dbg connect          # Connect
:P5 dbg disconnect       # Disconnect
:P5 dbg status           # Connection status
:P5 dbg eval <expr>      # Evaluate JS
:P5 dbg break <file:ln>  # Set breakpoint
:P5 dbg continue         # Resume
:P5 dbg pause            # Pause
:P5 dbg step             # Step over
:P5 dbg stepIn           # Step into
:P5 dbg stepOut          # Step out
:P5 dbg reload           # Reload page
:P5 dbg screenshot [p]   # Save screenshot
```

The panel has context-aware keymaps (`1`-`6` tabs, `q` close, etc.). Disable with `cdp.keymaps = false`.

When CDP is enabled, p5.nvim launches an isolated Chrome instance with its own temp profile (cleaned up on close when `cdp.close_browser_on_close = true`).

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

```vim
:P5 skchbk                # Clone all gists from configured user
:P5 skchbk list           # Browse local sketches or browse/list remotely
```

If `skchbk/` doesn't exist or is empty, `:P5 skchbk list` prompts you to clone
all gists or browse them remotely and clone individual ones.

The `skchbk/` directory is automatically excluded from gist uploads.

See the [sketchbook](https://github.com/prjctimg/sketchbook) template on how to
sync your changes immediately for preview.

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

p5.nvim ships 100+ p5.js snippets (VS Code JSON format, `p5-` prefix). They are loaded automatically when LuaSnip is available; for other snippet engines, the `snippets/` directory is on runtimepath.

Example: type `p5-sketch` and expand to get:

```javascript
function setup() {
	createCanvas(400, 400);
}

function draw() {
	background(220);
}
```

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
  <a href="https://github.com/Petingoso"><img src="https://github.com/Petingoso.png?size=80" width="50" height="50" style="border-radius:50%;margin:4px;" alt="Petingoso"/></a> <a href="https://github.com/prjctimg"><img src="https://github.com/prjctimg.png?size=80" width="50" height="50" style="border-radius:50%;margin:4px;" alt="prjctimg"/></a>
</p>
<!-- /CONTRIBUTORS -->

## License 📜

(c) 2026, [prjctimg](https://prjctimg.me)

This is free software, released under the GPL-3.0 license.
