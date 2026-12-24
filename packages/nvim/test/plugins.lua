-- Prints the plugins of the config that are not on disk.
local missing = {}

for _, plugin in ipairs(require("lazy").plugins()) do
	if not plugin._.installed then
		table.insert(missing, plugin.name)
	end
end

io.stdout:write("missing: " .. #missing .. "\n" .. table.concat(missing, "\n") .. "\n")
vim.cmd("qa!")
