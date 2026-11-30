local H = {}
local core = require("p5.core")
local ok, warn, err, info = vim.health.ok, vim.health.warn, vim.health.error, vim.health.info

function H.check_neovim()
	vim.health.start("Neovim")
	local v = vim.version()
	local msg = ("%d.%d.%d"):format(v.major, v.minor, v.patch)
	if v.major > 0 or (v.major == 0 and v.minor >= 11) then
		ok("Neovim: " .. msg)
	else
		warn("Neovim: " .. msg .. " (>= 0.11 recommended)")
	end
end

function H.check_dependencies()
	vim.health.start("Dependencies")
	if pcall(require, "snacks") then
		ok("snacks.nvim: available")
	else
		warn("snacks.nvim: not found (optional, HUD falls back to terminal console)")
	end
	if core.is_cmd("curl") or core.is_cmd("wget") then
		ok("curl/wget: available")
	else
		err("curl/wget: not found (required for downloads)")
	end
	if core.is_cmd("gh") then
		ok("gh: available")
	else
		warn("gh: not found (gist features unavailable)")
	end
end

function H.check_server()
	vim.health.start("Server")
	local root = core.plugin_root()
	local bin
	for _, p in ipairs({
		root .. "/p5d",
		vim.fn.exepath("p5d"),
	}) do
		if p ~= "" and core.is_file(p) then
			bin = p
			break
		end
	end
	if bin then
		ok("p5d: " .. bin)
	else
		warn("p5d: not found (run ./scripts/install-p5d.sh)")
	end
end

function H.check_workspace()
	vim.health.start("Workspace")
	local cwd = vim.fs.normalize(vim.fn.getcwd())
	info("cwd: " .. cwd)
	local cfg = cwd .. "/p5.json"
	if not core.is_file(cfg) then
		info("p5.json: not found")
		return
	end
	local data, e = core.read_json(cfg)
	if not data then
		err("p5.json: " .. (e or "invalid"))
		return
	end
	local libs = type(data.libs) == "table" and vim.tbl_count(data.libs) or 0
	ok(("p5.json: valid (%d libs)"):format(libs))
	if type(data.gist) == "table" and data.gist.url then
		ok("gist: " .. data.gist.url)
	end
end

function H.check()
	H.check_neovim()
	H.check_dependencies()
	H.check_server()
	H.check_workspace()
end

return H
