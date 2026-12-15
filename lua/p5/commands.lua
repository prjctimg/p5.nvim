local Cm = {}

local core = require("p5.core")
local project = require("p5.project")
local server = require("p5.server")
local libraries = require("p5.libraries")
local gist = require("p5.gist")
local cdp = require("p5.debug")

Cm.setup = function(opts)
	local require_sketchspace = opts.require_sketchspace
	local config = opts.config
	Cm._config = config

	local handlers = {}

	handlers.new = function(args)
		local name = args[1]
		if not name then
			vim.ui.input({
				prompt = "Sketchspace name: ",
				default = "p5-sketch",
				completion = "dir",
			}, function(input)
				if input and input ~= "" then
					project.create_project(input)
				end
			end)
		else
			project.create_project(name)
		end
	end

	handlers.init = function()
		if not require_sketchspace("Init") then
			return
		end

		local cwd = vim.fs.normalize(vim.fn.getcwd())
		local config = core.read_workspace_config()

		local steps = {
			function(next_step)
				if config and config.gist then
					local gist_info = gist.current()
					if gist_info and gist_info.id then
						gist.fetch(gist_info.id, cwd, function(ok)
							if not ok then
								config.gist = nil
								core.write_workspace_config(config)
							end
							next_step()
						end)
						return
					end
				end
				next_step()
			end,
			function(next_step)
				local sketch_file = cwd .. "/sketch.js"
				if not core.is_file(sketch_file) then
					local mode = (config and config.mode)
						or (Cm._config and Cm._config.sketch and Cm._config.sketch.mode)
						or "instance"
					vim.fn.writefile(vim.split(project.sketch_template(mode), "\n"), sketch_file)
				end
				next_step()
			end,
			function(next_step)
				project.ensure_assets(cwd, function()
					pcall(libraries.generate_libs_js, cwd)
					local updated_config = core.read_workspace_config()
					if updated_config and updated_config.libs then
						local lib_names = vim.tbl_keys(updated_config.libs)
						if #lib_names > 0 then
							libraries.install_libs(lib_names)
						end
					end
					next_step()
				end)
			end,
		}

		core.step_runner(steps)
	end

	handlers.add = function(args)
		if not require_sketchspace("Add") then
			return
		end

		local lib_names = #args > 0 and args or nil
		if not lib_names then
			local libs = libraries.get_available_libs()
			if not libs or #libs == 0 then
				return
			end
			local items = {}
			local lib_map = {}
			for _, lib in ipairs(libs) do
				local display = lib.name
				if lib.description and lib.description ~= "" then
					display = display .. " - " .. lib.description
				end
				if lib.status and lib.status ~= "" then
					display = display .. " " .. lib.status
				end
				table.insert(items, display)
				lib_map[display] = lib.name
			end
			vim.ui.select(items, { prompt = "Select library to install:" }, function(selected)
				if selected then
					libraries.install_libs({ lib_map[selected] or selected })
				end
			end)
		else
			libraries.install_libs(lib_names)
		end
	end

	handlers.rm = function(args)
		if not require_sketchspace("Remove") then
			return
		end

		local lib_names = #args > 0 and args or nil
		if not lib_names then
			local installed = libraries.get_installed_libs()
			if #installed == 0 then
				return
			end
			local items = {}
			local lib_map = {}
			for _, lib in ipairs(installed) do
				table.insert(items, lib.name)
				lib_map[lib.name] = lib.name
			end
			vim.ui.select(items, { prompt = "Select library to uninstall:" }, function(selected)
				if selected then
					libraries.uninstall_libs({ lib_map[selected] or selected })
				end
			end)
		else
			libraries.uninstall_libs(lib_names)
		end
	end

	handlers.srv = function(args)
		if server.server_job then
			server.stop_server()
		else
			local port = #args > 0 and tonumber(args[1]) or nil
			server.start(port)
		end
	end

	handlers.docs = function()
		vim.cmd("help p5.nvim")
	end

	handlers.sync = function(_) end

	handlers.gist = function(args)
		if not require_sketchspace("Gist") then
			return
		end
		local sub = args[1]
		if not sub then
			gist.create("")
		elseif sub == "sync" then
			gist.sync()
		elseif sub == "edit" then
			gist.edit()
		else
			gist.create(table.concat(args, " ", 2))
		end
	end

	handlers.update = function(args)
		if not require_sketchspace("Update") then
			return
		end
		if #args > 0 then
			libraries.install_libs(args)
		else
			libraries.update_libs()
		end
	end

	handlers.skchbk = function(args)
		local subcmd = args and args[1]
		local username = config.sketchbook.user

		if not username or username == "" then
			vim.ui.input({ prompt = "GitHub username for sketchbook: " }, function(input)
				if input and input ~= "" then
					username = input
					if subcmd == "list" then
						gist.skchbk_list(username, vim.fn.getcwd() .. "/skchbk")
					else
						gist.clone(username, vim.fn.getcwd() .. "/skchbk", "all")
					end
				else
				end
			end)
			return
		end

		local skchbk_dir = vim.fn.getcwd() .. "/skchbk"

		if subcmd == "list" then
			gist.skchbk_list(username, skchbk_dir)
		else
			gist.clone(username, skchbk_dir, "all")
		end
	end

	handlers.dbg = function(args)
		local sub = args[1]
		if not sub then
			cdp.toggle()
		elseif sub == "connect" then
			cdp.connect()
		elseif sub == "disconnect" then
			cdp.disconnect()
		elseif sub == "status" then
			cdp.status()
		elseif sub == "eval" then
			local expr = table.concat(args, " ", 2)
			cdp.eval(expr ~= "" and expr or nil)
		elseif sub == "break" then
			local loc = args[2]
			cdp.set_breakpoint(loc)
		elseif sub == "watch" then
			local expr = table.concat(args, " ", 2)
			cdp.add_watch(expr ~= "" and expr or nil)
		elseif sub == "continue" then
			cdp.continue()
		elseif sub == "pause" then
			cdp.pause()
		elseif sub == "pauseExceptions" then
			cdp.pause_exceptions(args[2])
		elseif sub == "reload" then
			cdp.reload()
		elseif sub == "screenshot" then
			cdp.screenshot(args[2])
		elseif sub == "step" then
			cdp.step()
		elseif sub == "stepIn" then
			cdp.step_in()
		elseif sub == "stepOut" then
			cdp.step_out()
		elseif sub == "perf" or sub == "stats" then
			cdp.switch_tab(5)
			cdp.toggle()
		elseif sub == "network_clear" then
			cdp.clear_network()
		end
	end

	handlers.menu = function()
		local on = server.server_job ~= nil
		local items = {
			{
				key = "n",
				label = "New sketchspace",
				desc = "Create a new sketchspace",
				run = function()
					handlers.new({})
				end,
			},
			{ key = "r", label = "Recent sketchspaces", desc = "Open a recent sketchspace", run = handlers.ls },
			{ key = "i", label = "Init sketchspace", desc = "Set up current directory", run = handlers.init },
			{
				key = "a",
				label = "Add library",
				desc = "Install a p5 library",
				run = function()
					handlers.add({})
				end,
			},
			{
				key = "x",
				label = "Remove library",
				desc = "Uninstall a p5 library",
				run = function()
					handlers.rm({})
				end,
			},
			{
				key = "s",
				label = on and "Stop server" or "Start server",
				desc = on and "Stop the local dev server" or "Start the local dev server",
				run = function()
					handlers.srv({})
				end,
			},
			{ key = "d", label = "Open docs", desc = "p5.nvim help", run = handlers.docs },
			{
				key = "u",
				label = "Update libraries",
				desc = "Update installed libraries",
				run = function()
					handlers.update({})
				end,
			},
			{
				key = "g",
				label = "Create gist",
				desc = "Share sketch as GitHub gist",
				run = function()
					handlers.gist({})
				end,
			},
			{
				key = "b",
				label = "Download sketchbook",
				desc = "Clone gists from GitHub",
				run = function()
					handlers.skchbk({})
				end,
			},
		}

		local ns = vim.api.nvim_create_namespace("p5_menu")
		local lw = 0
		for _, it in ipairs(items) do
			lw = math.max(lw, vim.fn.strdisplaywidth(it.label))
		end
		local lines = {}
		for _, it in ipairs(items) do
			local pad = string.rep(" ", lw - vim.fn.strdisplaywidth(it.label))
			table.insert(lines, string.format("  %s  %s%s  %s  ", it.key, it.label, pad, it.desc))
		end

		local width = 0
		for _, l in ipairs(lines) do
			width = math.max(width, vim.fn.strdisplaywidth(l))
		end
		local height = #items
		local buf = vim.api.nvim_create_buf(false, true)
		vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
		vim.bo[buf].modifiable = false
		vim.bo[buf].bufhidden = "wipe"
		vim.bo[buf].buftype = "nofile"
		vim.bo[buf].filetype = "p5menu"

		local win = vim.api.nvim_open_win(buf, true, {
			relative = "editor",
			row = math.floor((vim.o.lines - height) / 2) - 1,
			col = math.floor((vim.o.columns - width) / 2),
			width = width,
			height = height,
			style = "minimal",
			border = "rounded",
			title = "  p5.nvim  ",
			title_pos = "center",
			footer = " <cr> run  j/k move  q close ",
			footer_pos = "center",
		})
		vim.wo[win].cursorline = true
		vim.wo[win].winhl =
			"Normal:P5MenuNormal,FloatBorder:P5MenuBorder,CursorLine:P5MenuSel,FloatTitle:P5MenuTitle,FloatFooter:P5MenuFooter"
		vim.wo[win].cursorlineopt = "line"

		for i, it in ipairs(items) do
			local row = i - 1
			local key_col = 2
			local label_col = key_col + #it.key + 2
			local desc_col = label_col + #it.label + (lw - vim.fn.strdisplaywidth(it.label)) + 2
			vim.api.nvim_buf_set_extmark(buf, ns, row, key_col, {
				end_col = key_col + #it.key,
				hl_group = "P5MenuKey",
			})
			vim.api.nvim_buf_set_extmark(buf, ns, row, label_col, {
				end_col = label_col + #it.label,
				hl_group = "P5MenuLabel",
			})
			vim.api.nvim_buf_set_extmark(buf, ns, row, desc_col, {
				end_col = #lines[i],
				hl_group = "P5MenuDesc",
			})
		end

		local function close()
			if win and vim.api.nvim_win_is_valid(win) then
				vim.api.nvim_win_close(win, true)
			end
		end

		local function run(idx)
			local it = items[idx]
			close()
			if it and it.run then
				vim.schedule(it.run)
			end
		end

		local kopts = { buffer = buf, nowait = true, silent = true }
		vim.keymap.set("n", "q", close, kopts)
		vim.keymap.set("n", "<Esc>", close, kopts)
		vim.keymap.set("n", "<CR>", function()
			run(vim.api.nvim_win_get_cursor(win)[1])
		end, kopts)
		for i, it in ipairs(items) do
			vim.keymap.set("n", it.key, function()
				run(i)
			end, kopts)
			vim.keymap.set("n", tostring(i), function()
				run(i)
			end, kopts)
		end
	end

	handlers.ls = function()
		local recent = core.purge_ss()
		if #recent == 0 then
			return
		end
		vim.ui.select(recent, { prompt = "Select a sketchspace:" }, function(selected)
			if selected then
				vim.api.nvim_set_current_dir(selected)
			end
		end)
	end

	local subcommands = vim.tbl_filter(function(k)
		return k ~= "sync"
	end, vim.tbl_keys(handlers))

	local function get_completion(line)
		local args = vim.split(line, "%s+")
		local cmd_pos = 1
		while args[cmd_pos] and args[cmd_pos] ~= "P5" do
			cmd_pos = cmd_pos + 1
		end
		local subcmd_pos = cmd_pos + 1

		if #args <= subcmd_pos then
			return subcommands
		end

		local subcmd = args[subcmd_pos]
		if subcmd == "add" or subcmd == "rm" then
			local libs = libraries.get_available_libs()
			return vim.tbl_map(function(l)
				return l.name
			end, libs or {})
		elseif subcmd == "srv" then
			return { "8000", "8001", "8002", "8003" }
		elseif subcmd == "gist" then
			return { "sync", "edit" }
		elseif subcmd == "update" then
			local libs = libraries.get_available_libs()
			return vim.tbl_map(function(l)
				return l.name
			end, libs or {})
		elseif subcmd == "skchbk" then
			return { "list" }
		elseif subcmd == "dbg" then
			local sub = args[subcmd_pos + 1]
			if not sub then
				return {
					"connect",
					"disconnect",
					"status",
					"eval",
					"break",
					"watch",
					"continue",
					"pause",
					"pauseExceptions",
					"reload",
					"screenshot",
					"step",
					"stepIn",
					"stepOut",
					"stats",
					"perf",
					"network_clear",
				}
			end
		end
		return {}
	end

	vim.api.nvim_create_user_command("P5", function(cmd)
		local args = {}
		for match in vim.gsplit(vim.trim(cmd.args), "%s+") do
			if match and match ~= "" then
				table.insert(args, match)
			end
		end
		local subcmd = #args > 0 and args[1] or "menu"

		table.remove(args, 1)

		local handler = handlers[subcmd]
		if handler then
			handler(args)
		else
		end
	end, {
		nargs = "*",
		bar = true,
		desc = "p5.nvim commands",
		complete = function(_, line)
			return get_completion(line)
		end,
	})
end

return Cm
