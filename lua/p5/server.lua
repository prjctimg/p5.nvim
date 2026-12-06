-- Live server management
local S = {}
local core = require("p5.core")
local cdp = require("p5.cdp")
local project = require("p5.project")
local notify = core.notify

local function slog(msg, level)
	local port = S.port
	level = level or "info"
	pcall(function()
		local cdpmod = require("p5.cdp")
		cdpmod.push_console(level, msg, "p5nvim")
	end)
	if port and S.server_job then
		local body = vim.json.encode({
			type = "console",
			level = level,
			message = msg,
			source = "p5nvim",
			timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ"),
		})
		vim.fn.jobstart({
			"curl",
			"-s",
			"-X",
			"POST",
			"http://localhost:" .. port .. "/api/console/log",
			"-H",
			"Content-Type: application/json",
			"-d",
			body,
		}, { detach = true })
		return
	end
	notify(msg, level)
end

local user_stopped = false
local server_starting = false
local install_job = nil

S.config = {
	port = 8000,
	auto_open_browser = true,
	browser = "gui", -- "gui" | "terminal-browser"
	browser_fallback = "gui", -- "gui" | "log"
	browser_split = "right",
	verbose = false,
	live_reload = {
		enabled = true,
		port = 12002,
		debounce_ms = 300,
		watch_extensions = { ".js", ".css", ".html", ".json" },
		exclude_dirs = { ".git", "node_modules", "dist", "build" },
	},
	libraries = {
		cdn_sources = { "jsdelivr", "cdnjs", "unpkg" },
		auto_update = false,
	},
}

local function server_bin()
	local root = core.plugin_root()
	local names = { "p5d", "p5d.exe" }
	for _, name in ipairs(names) do
		local p = root .. "/" .. name
		if core.is_file(p) then
			return p
		end
	end
	local in_path = vim.fn.exepath("p5d")
	if in_path ~= "" then
		return in_path
	end
	return nil
end

local function install_binary(cb)
	if install_job then
		if cb then
			cb(false, "install in progress")
		end
		return
	end
	local script = core.plugin_root() .. "/scripts/install-p5d.sh"
	if not core.is_file(script) then
		if cb then
			cb(false, "install script not found")
		end
		return
	end
	local cmd
	if vim.fn.has("win32") == 1 then
		cmd = { "bash", script }
	else
		cmd = { script }
	end
	slog("Installing p5d server binary...", "info")
	install_job = vim.fn.jobstart(cmd, {
		cwd = core.plugin_root(),
		on_exit = function(_, code)
			install_job = nil
			vim.schedule(function()
				if code == 0 and server_bin() then
					slog("p5d installed", "info")
					if cb then
						cb(true)
					end
				else
					slog("p5d install failed (exit " .. tostring(code) .. "). Run ./scripts/install-p5d.sh manually.", "warn")
					if cb then
						cb(false, "exit " .. tostring(code))
					end
				end
			end)
		end,
	})
	if install_job <= 0 then
		install_job = nil
		if cb then
			cb(false, "failed to start install")
		end
	end
end

S.ensure_binary = function(cb)
	if server_bin() then
		if cb then
			cb(true)
		end
		return
	end
	install_binary(cb)
end

local function version_gte(a, b)
	return core.cmp_version(a, b) >= 0
end

S.check_update = function(opts, cb)
	if type(opts) == "function" then
		cb = opts
		opts = {}
	end
	opts = opts or {}
	local done = function(ok)
		if cb then
			cb(ok)
		end
	end
	local bin = server_bin()
	local function fetch_latest(next_cb)
		local cmd
		if vim.fn.executable("curl") == 1 then
			cmd = { "curl", "-fsSL", "https://api.github.com/repos/prjctimg/p5d/releases/latest" }
		elseif vim.fn.executable("wget") == 1 then
			cmd = { "wget", "-qO-", "https://api.github.com/repos/prjctimg/p5d/releases/latest" }
		else
			next_cb(nil)
			return
		end
		vim.fn.jobstart(cmd, {
			stdout_buffered = true,
			on_stdout = function(_, data)
				local raw = table.concat(data or {}, "\n")
				local ok, j = pcall(vim.json.decode, raw)
				if ok and type(j) == "table" and type(j.tag_name) == "string" then
					next_cb((j.tag_name:gsub("^v", "")))
				else
					next_cb(nil)
				end
			end,
			on_exit = function(_, code)
				if code ~= 0 then
					next_cb(nil)
				end
			end,
		})
	end

	local function maybe_update(latest)
		if not latest or latest == "" then
			if not bin then
				install_binary(done)
			else
				done(true)
			end
			return
		end
		if not bin then
			install_binary(done)
			return
		end
		vim.fn.jobstart({ bin, "--version" }, {
			stdout_buffered = true,
			on_stdout = function(_, data)
				local local_v = table.concat(data or {}, "\n"):gsub("%s+", ""):gsub("^v", "")
				if local_v == "" then
					done(true)
					return
				end
				vim.schedule(function()
					if not version_gte(local_v, latest) then
						slog("p5d update available: " .. local_v .. " -> " .. latest, "info")
						install_binary(done)
					else
						done(true)
					end
				end)
			end,
			on_exit = function(_, code)
				if code ~= 0 then
					done(true)
				end
			end,
		})
	end

	fetch_latest(maybe_update)
end

S.start = function(port)
	if S.server_job or server_starting then
		return
	end
	server_starting = true

	local buffer_dir = vim.fn.expand("%:p:h")
	if buffer_dir == "" or not core.is_dir(buffer_dir) then
		buffer_dir = vim.fn.getcwd()
	end

	local is_project = project.is_p5_project(buffer_dir)

	if not is_project then
		server_starting = false
		vim.ui.select(
			{ "Create new sketchspace", "Open recent sketchspace" },
			{ prompt = "Not in a valid p5.js sketchspace. What would you like to do?" },
			function(choice)
				if choice == "Create new sketchspace" then
					vim.cmd("P5 create")
				elseif choice == "Open recent sketchspace" then
					local recent = core.read_ss()
					if #recent == 0 then
						notify("No recent sketchspaces found", "warn")
						return
					end
					vim.ui.select(recent, { prompt = "Select a sketchspace:" }, function(selected)
						if selected then
							vim.api.nvim_set_current_dir(selected)
							S.start(port)
						end
					end)
				end
			end
		)
		return
	end

	vim.api.nvim_set_current_dir(buffer_dir)

	local bin = server_bin()
	if not bin then
		server_starting = false
		S.check_update(function(ok)
			if ok then
				vim.schedule(function()
					S.start(port)
				end)
			end
		end)
		return
	end

	port = port or S.config.port or 8000

	local cmd = { bin, tostring(port), "--dir", buffer_dir }
	if S.config.live_reload then
		local lr = S.config.live_reload
		table.insert(cmd, "--lr-port")
		table.insert(cmd, tostring(lr.port or 12002))
		table.insert(cmd, "--lr-debounce")
		table.insert(cmd, tostring(lr.debounce_ms or 300))
		if lr.watch_extensions then
			table.insert(cmd, "--lr-extensions")
			table.insert(cmd, table.concat(lr.watch_extensions, ","))
		end
		if lr.exclude_dirs then
			table.insert(cmd, "--lr-exclude")
			table.insert(cmd, table.concat(lr.exclude_dirs, ","))
		end
		if lr.enabled == false then
			table.insert(cmd, "--lr-disabled")
		end
	end

	if S.config.cdp then
		table.insert(cmd, "--cdp-port")
		table.insert(cmd, tostring(S.config.cdp.remote_debugging_port or 9222))
	end

	if S.config.verbose then
		table.insert(cmd, "--verbose")
	end

	S.port = port

	S.server_job = vim.fn.jobstart(cmd, {
		detach = true,
		cwd = buffer_dir,
		on_stdout = function(_, data)
			if not data then
				return
			end
			for _, line in ipairs(data) do
				if line and line ~= "" then
					vim.schedule(function()
						pcall(function()
							require("p5.cdp").push_console("info", line, "p5d")
						end)
					end)
				end
			end
		end,
		on_stderr = function(_, data)
			if not data then
				return
			end
			for _, line in ipairs(data) do
				if line and line ~= "" then
					vim.schedule(function()
						pcall(function()
							require("p5.cdp").push_console("error", line, "p5d")
						end)
					end)
				end
			end
		end,
		on_exit = function(_, exit_code, event)
			pcall(cdp.close)
			vim.api.nvim_exec_autocmds("User", { pattern = "P5ServerStopped" })
			S.server_job = nil

			if not user_stopped then
				if exit_code == 0 then
					slog("Server stopped", "info")
				else
					local reason = ""
					if event == "exit" then
						reason = " (exited normally)"
					elseif event == "term" then
						reason = " (terminated)"
					else
						reason = " (event: " .. (event or "unknown") .. ")"
					end
					slog("Server stopped with code " .. exit_code .. reason, "warn")
				end
			end
			user_stopped = false
		end,
	})

	if S.server_job > 0 then
		server_starting = false
		local url = "http://localhost:" .. port
		local cdp_enabled = S.config.cdp and S.config.cdp.enabled
		local msg = "Server started at " .. url
		if cdp_enabled then
			msg = msg .. " (CDP enabled)"
		end
		slog(msg, "info")
		vim.api.nvim_exec_autocmds("User", { pattern = "P5ServerStarted" })

		vim.defer_fn(function()
			pcall(cdp.open)
		end, 500)

		if S.config.auto_open_browser ~= false and not cdp_enabled then
			local function open_gui()
				local chrome_cmd = core.find_chrome()
				if chrome_cmd then
					vim.fn.jobstart({ chrome_cmd, url }, {
						detach = true,
						on_exit = function(_, exit_code)
							if exit_code ~= 0 then
								notify("Failed to launch Chrome. Open manually: " .. url, "warn")
							end
						end,
					})
					return
				end
				local open_cmd
				if vim.fn.has("unix") == 1 then
					if vim.fn.has("mac") == 1 then
						open_cmd = { "open", url }
					else
						open_cmd = { "xdg-open", url }
					end
				elseif vim.fn.has("win32") == 1 then
					open_cmd = { "cmd", "/c", "start", "", url }
				else
					open_cmd = { "xdg-open", url }
				end
				vim.fn.jobstart(open_cmd, {
					detach = true,
					on_exit = function(_, exit_code)
						if exit_code ~= 0 then
							notify("Please open manually: " .. url, "info")
						end
					end,
				})
			end
			local function open_terminal_browser()
				local term = core.detect_terminal()
				local can_split = core.terminal_supports_split(term) and core.is_cmd("terminal-browser")
				if not can_split then
					local fallback = S.config.browser_fallback or "gui"
					if fallback == "log" then
						notify("Open in browser: " .. url, "info")
					else
						open_gui()
					end
					return
				end
				local split = S.config.browser_split or "right"
				local cmd = { "terminal-browser", "open", url, "--split", split }
				vim.fn.jobstart(cmd, {
					detach = true,
					on_exit = function(_, exit_code)
						if exit_code ~= 0 then
							local fallback = S.config.browser_fallback or "gui"
							if fallback == "log" then
								notify("Open in browser: " .. url, "info")
							else
								open_gui()
							end
						end
					end,
				})
			end
			vim.defer_fn(function()
				local browser = S.config.browser
				local use_terminal = browser == "terminal-browser"
					or browser == "terminal"
					or browser == true
					or S.config.terminal_browser == true
				if use_terminal then
					open_terminal_browser()
				else
					open_gui()
				end
			end, 500)
		end
	else
		server_starting = false
	end
end

S.stop_server = function()
	if not S.server_job then
		slog("No server running", "info")
		return
	end

	user_stopped = true
	vim.fn.jobstop(S.server_job)
	S.server_job = nil

	cdp.close()

	slog("Server stopped", "info")
end

return S
