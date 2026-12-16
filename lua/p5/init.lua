local I = {}

local core = require("p5.core")
local project = require("p5.project")
local server = require("p5.server")
local libraries = require("p5.libraries")
local gist = require("p5.gist")
local cdp = require("p5.debug")
local commands = require("p5.commands")

I.config = {
	server = {
		port = 8000,
		auto_open_browser = true,
		browser = "gui", -- "gui" | "terminal-browser"
		browser_fallback = "gui", -- "gui" | "log"
		browser_split = "right", -- "right" | "left" | "down" | "up"
		verbose = false,
		timestamps = false,
		live_reload = {
			enabled = true,
			port = 12002,
			debounce_ms = 300,
			watch_extensions = { ".js", ".css", ".html", ".json" },
			exclude_dirs = { ".git", "node_modules", "dist", "build" },
		},
	},
	libraries = {
		cdn_sources = { "jsdelivr", "cdnjs", "unpkg" },
		auto_update = false,
	},
	sketchbook = {
		user = "",
	},
	-- nil mode => prompt on :P5 new; set "global" | "instance" to skip
	sketch = {
		mode = nil,
	},
	p5 = {
		version = nil, -- default pin for new projects (nil => auto/cache/latest)
		check_update = true, -- prompt on create/setup when a newer p5.js exists
	},
	cdp = {
		enabled = false,
		remote_debugging_port = 9222,
		keymaps = true, -- HUD keymaps (1-6 tabs, s/i/o/x/p/P/R/S, ...); set false to disable
		close_browser_on_close = true, -- kill the CDP Chrome instance and remove its temp profile on close
		browser_flags = {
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
	hover = {
		enabled = false,
		delay_ms = 6000,
	},
	autocmds = {
		server_on_enter = false,
		cdp_on_server_start = false,
		save_on_focus_lost = false,
		refresh_on_save = false,
		close_cdp_on_stop = true,
		reset_on_dir_change = false,
	},
}

I.setup = function(opts)
	I.config = vim.tbl_deep_extend("force", I.config, opts or {})

	core.config = I.config
	project.config = I.config
	server.config = vim.tbl_deep_extend(
		"force",
		server.config,
		vim.tbl_extend("force", I.config.server or {}, { cdp = I.config.cdp or {} })
	)
	libraries.config = vim.tbl_deep_extend("force", libraries.config, I.config)
	gist.config = I.config
	cdp.config = vim.tbl_deep_extend("force", cdp.config, { timestamps = I.config.server.timestamps }, I.config.cdp or {})
	cdp.config.view = vim.tbl_deep_extend("force", cdp.config.view or {}, I.config.view or {})

	local hl = vim.api.nvim_set_hl
	hl(0, "P5CDPActiveTab", { bold = true, reverse = true })
	hl(0, "P5CDPTab", {})
	hl(0, "P5CDPDebugPaused", { fg = "#ff5555", bold = true })
	hl(0, "P5CDPConnected", { fg = "#50fa7b", bold = true })
	hl(0, "P5CDPDisconnected", { fg = "#ff5555", bold = true })
	hl(0, "P5CDPClose", { fg = "#ff5555" })
	hl(0, "P5CDPConsoleError", { fg = "#ff5555", bold = true })
	hl(0, "P5CDPConsoleWarn", { fg = "#ffb86c" })
	hl(0, "P5CDPConsoleInfo", { fg = "#8be9fd" })
	hl(0, "P5CDPConsoleLog", { fg = "#6272a4" })
	hl(0, "P5CDPNetwork2xx", { fg = "#50fa7b" })
	hl(0, "P5CDPNetwork3xx", { fg = "#8be9fd" })
	hl(0, "P5CDPNetwork4xx", { fg = "#ffb86c" })
	hl(0, "P5CDPNetwork5xx", { fg = "#ff5555", bold = true })
	hl(0, "P5CDPEvalSuccess", { fg = "#50fa7b" })
	hl(0, "P5CDPEvalError", { fg = "#ff5555", bold = true })
	hl(0, "P5CDPDebugCurrentLine", { bold = true, sp = "#f1fa8c", underline = true })
	hl(0, "P5CDPDebugSign", { fg = "#f1fa8c", bold = true })
	hl(0, "P5CDPPerfFPS", { fg = "#50fa7b", bold = true })
	hl(0, "P5CDPPerfMem", { fg = "#8be9fd" })
	hl(0, "P5CDPInfoSymbol", { fg = "#bd93f9" })
	hl(0, "P5CDPInfoLabel", { fg = "#6272a4" })

	hl(0, "P5MenuNormal", { link = "NormalFloat", default = true })
	hl(0, "P5MenuBorder", { link = "FloatBorder", default = true })
	hl(0, "P5MenuTitle", { link = "Title", default = true })
	hl(0, "P5MenuKey", { link = "Special", default = true })
	hl(0, "P5MenuLabel", { link = "Normal", default = true })
	hl(0, "P5MenuDesc", { link = "Comment", default = true })
	hl(0, "P5MenuSel", { link = "CursorLine", default = true })
	hl(0, "P5MenuFooter", { link = "Comment", default = true })

	local has_snacks, snacks = pcall(require, "snacks")
	if has_snacks then
		snacks.toggle.new({
			name = "p5cdp",
			get = function()
				return cdp.state.win and vim.api.nvim_win_is_valid(cdp.state.win) or false
			end,
			set = function(state)
				if state then
					cdp.open()
				else
					cdp.close()
				end
			end,
		})
	end

	vim.api.nvim_create_autocmd("DirChanged", {
		callback = function()
			local dir = vim.fn.getcwd()
			if core.is_file(dir .. "/p5.json") then
				core.add_ss(dir)
			end
		end,
	})

	if I.config.hover.enabled then
		local hover_timer
		local group = vim.api.nvim_create_augroup("P5Hover", { clear = true })
		vim.api.nvim_create_autocmd("CursorMoved", {
			group = group,
			callback = function()
				if hover_timer then
					hover_timer:close()
				end
				hover_timer = vim.defer_fn(function()
					vim.lsp.buf.hover()
				end, I.config.hover.delay_ms)
			end,
		})
	end

	local ac = I.config.autocmds
	local augroups = {
		server_on_enter = vim.api.nvim_create_augroup("P5ServerOnEnter", { clear = true }),
		cdp_on_server_start = vim.api.nvim_create_augroup("P5CDPOnServerStart", { clear = true }),
		save_on_focus_lost = vim.api.nvim_create_augroup("P5SaveOnFocusLost", { clear = true }),
		refresh_on_save = vim.api.nvim_create_augroup("P5RefreshOnSave", { clear = true }),
		close_cdp_on_stop = vim.api.nvim_create_augroup("P5CloseCDPOnStop", { clear = true }),
		reset_on_dir_change = vim.api.nvim_create_augroup("P5ResetOnDirChange", { clear = true }),
	}
	if ac.server_on_enter then
		vim.api.nvim_create_autocmd("BufEnter", {
			group = augroups.server_on_enter,
			pattern = "sketch.js",
			callback = function()
				vim.cmd("P5 srv")
			end,
		})
	end
	if ac.cdp_on_server_start then
		vim.api.nvim_create_autocmd("User", {
			group = augroups.cdp_on_server_start,
			pattern = "P5ServerStarted",
			callback = function()
				vim.cmd("P5 dbg")
			end,
		})
	end
	if ac.save_on_focus_lost then
		vim.api.nvim_create_autocmd("FocusLost", {
			group = augroups.save_on_focus_lost,
			pattern = "*.js",
			callback = function()
				pcall(vim.cmd, "silent! wall")
			end,
		})
	end
	if ac.refresh_on_save then
		vim.api.nvim_create_autocmd("BufWritePost", {
			group = augroups.refresh_on_save,
			pattern = "sketch.js",
			callback = function()
				if not cdp.config.enabled then
					return
				end
				local s = cdp.state
				if s.buf and vim.api.nvim_buf_is_valid(s.buf) then
					cdp._fetch_lsp_symbols()
					cdp.render_all()
				end
			end,
		})
	end
	if ac.close_cdp_on_stop then
		vim.api.nvim_create_autocmd("User", {
			group = augroups.close_cdp_on_stop,
			pattern = "P5ServerStopped",
			callback = function()
				if cdp.config.enabled then
					pcall(cdp.close, { shutdown = true })
				end
			end,
		})
	end
	if ac.reset_on_dir_change then
		vim.api.nvim_create_autocmd("DirChanged", {
			group = augroups.reset_on_dir_change,
			callback = function()
				if cdp.state.connected and cdp.config.enabled then
					cdp.disconnect()
				end
				cdp.state.connected = false
				cdp.state.page_url = ""
			end,
		})
	end

	commands.setup({
		require_sketchspace = function()
			return project.is_p5_project()
		end,
		config = I.config,
	})

	local cleanup_group = vim.api.nvim_create_augroup("P5Cleanup", { clear = true })
	vim.api.nvim_create_autocmd("VimLeavePre", {
		group = cleanup_group,
		callback = function()
			if server.server_job then
				pcall(vim.fn.jobstop, server.server_job)
				server.server_job = nil
			end
			pcall(cdp.close, { shutdown = true })
		end,
	})

	vim.defer_fn(function()
		server.ensure_binary(function()
			server.check_update()
		end)
	end, 100)

	pcall(function()
		require("luasnip.loaders.from_vscode").lazy_load({ paths = { core.plugin_root() .. "/snippets" } })
	end)
end

return I
