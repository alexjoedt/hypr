local M = {}

-- True when `name` is an executable on PATH or in ~/.local/bin. Checked once at
-- config load, so switching tools needs a `hyprctl reload`.
local function has_command(name)
	local dirs = (os.getenv("PATH") or "") .. ":" .. (os.getenv("HOME") or "") .. "/.local/bin"
	for dir in dirs:gmatch("[^:]+") do
		local f = io.open(dir .. "/" .. name, "r")
		if f then
			f:close()
			return true
		end
	end
	return false
end

function M.setup(opts)
	opts = opts or {}

	local terminal = opts.terminal or "kitty"
	local fileManager = opts.fileManager or "dolphin"
	local menu = opts.menu or "wofi --show drun"
	local mainMod = opts.mainMod or "SUPER"

	hl.bind(mainMod .. " + C", hl.dsp.focus({ workspace = "name:Code" }), { description = "Switch to Code workspace" })

	-- Example binds, see https://wiki.hypr.land/Configuring/Basics/Binds/ for more
	hl.bind(mainMod .. " + Return", hl.dsp.exec_cmd(terminal), { description = "Terminal" })
	--hl.bind(
	--	mainMod .. " + SHIFT + Return",
	--	hl.dsp.exec_cmd("alacritty --class terminal -e tmux new-session -A -s main"),
	--	{ description = "Alternate Terminal" }
	--)
	hl.bind(mainMod .. " + Q", hl.dsp.window.close(), { description = "Close window" })
	hl.bind(mainMod .. " + M", hl.dsp.exit(), { description = "Exit Hyprland" })
	hl.bind(mainMod .. " + E", hl.dsp.exec_cmd(fileManager), { description = "File manager" })
	hl.bind(mainMod .. " + P", require("core.float").toggle_centered, { description = "Toggle float (centered)" })
	hl.bind(mainMod .. " + O", require("core.float").popout, { description = "Pop out (float + pin)" })
	hl.bind(mainMod .. " + SHIFT + F", require("core.focus").toggle, { description = "Focus mode" }) -- focus mode: center 1-2 windows
	hl.bind(
		mainMod .. " + T",
		require("core.layout_toggle").toggle,
		{ description = "Toggle workspace layout (dwindle/scrolling)" }
	)
	hl.bind(mainMod .. " + Space", hl.dsp.exec_cmd(menu), { description = "App launcher" })
	--hl.bind(mainMod .. " + P",         hl.dsp.window.pseudo(),        { description = "Toggle pseudo-tile"     }) -- dwindle
	-- hl.bind(mainMod .. " + J",      hl.dsp.layout("togglesplit")) -- dwindle
	hl.bind(mainMod .. " + minus", hl.dsp.layout("togglesplit"), { description = "Toggle split direction" }) -- dwindle: toggle vertical/horizontal split
	hl.bind(mainMod .. " + SHIFT + O", function()
		if hl.plugin and hl.plugin.scrolloverview then
			hl.plugin.scrolloverview.overview("toggle")
		end
	end, { description = "Workspace overview" }) -- workspace overview (scroll overview)

	-- Lock screen (hypridle lock_cmd → single hyprlock instance)
	hl.bind(mainMod .. " + ALT + L", hl.dsp.exec_cmd("loginctl lock-session"), {
		description = "Lock screen",
	})

	-- Toggle laptop display (off by default when an external monitor is connected)
	hl.bind(
		mainMod .. " + ALT + M",
		require("core.monitors").toggle_extend,
		{ description = "Toggle laptop display (extend/off)" }
	)

	-- Toggle keyboard layout: EurKEY QWERTZ ↔ de
	hl.bind(
		mainMod .. " + CTRL + Space",
		require("core.kb_toggle").toggle,
		{ description = "Toggle keyboard (EurKEY / de)" }
	)

	-- Borrow a window from another workspace / return it (hypr-borrow.sh)
	hl.bind(
		mainMod .. " + B",
		hl.dsp.exec_cmd("~/.config/hypr/scripts/hypr-borrow.sh pull"),
		{ description = "Borrow window" }
	)
	hl.bind(
		mainMod .. " + SHIFT + B",
		hl.dsp.exec_cmd("~/.config/hypr/scripts/hypr-borrow.sh return"),
		{ description = "Return borrowed window" }
	)

	-- Screenshots (saved to ~/Pictures/Screenshots/). omasnap when installed,
	-- otherwise the grim + slurp + satty pipeline.
	local fullscreen_cmd, region_cmd
	if has_command("omasnap") then
		-- Each bind toggles: the first press opens the overlay, the next press dismisses it.
		-- Print saves directly and skips the editor; region capture copies and/or saves from the editor.
		fullscreen_cmd = "omasnap --capture-fullscreen --save"
		region_cmd = "omasnap --capture-region"
	else
		fullscreen_cmd = "mkdir -p ~/Pictures/Screenshots && grim ~/Pictures/Screenshots/$(date +%Y%m%d_%H%M%S).png"
		region_cmd =
			'mkdir -p ~/Pictures/Screenshots && grim -g "$(slurp)" - | satty -f - --copy-command wl-copy -o ~/Pictures/Screenshots/%Y%m%d_%H%M%S.png'
	end
	-- Print: grab the whole screen and save it directly
	hl.bind("Print", hl.dsp.exec_cmd(fullscreen_cmd), { description = "Screenshot (full screen)" })
	-- Super + Print (or Super + Shift + P): select an area, annotate, copy to clipboard and save
	hl.bind(mainMod .. " + Print", hl.dsp.exec_cmd(region_cmd), { description = "Screenshot (select area + annotate)" })
	hl.bind(
		mainMod .. " + SHIFT + P",
		hl.dsp.exec_cmd(region_cmd),
		{ description = "Screenshot (select area + annotate)" }
	)

	-- Walker launcher (elephant window provider)
	hl.bind("CTRL + SPACE", hl.dsp.exec_cmd("walker --provider windows"), { description = "Walker (windows)" })

	hl.bind(mainMod .. " + V", hl.dsp.exec_cmd("walker --provider clipboard"), {
		description = "Walker (clipboard)",
	})

	-- Wallpaper picker (quickshell, see ~/.config/quickshell/docs/wallpaper.md)
	hl.bind(mainMod .. " + SHIFT + W", hl.dsp.exec_cmd("qs ipc call wallpaper toggle"), {
		description = "Wallpaper picker",
	})

	-- hwm repository launcher (quickshell plugin, see ~/.config/quickshell/plugins/hwm)
	hl.bind(mainMod .. " + SHIFT + Space", hl.dsp.exec_cmd("qs ipc call plugins overlay hwm toggle"), {
		description = "hwm launcher",
	})

	-- GitHub PR popup (quickshell github plugin)
	hl.bind(mainMod .. " + SHIFT + R", hl.dsp.exec_cmd("qs ipc call github toggle"), {
		description = "GitHub PRs",
	})

	-- GitHub PR window (same plugin, the view as its own toplevel)
	hl.bind(mainMod .. " + CTRL + G", hl.dsp.exec_cmd("qs ipc call github window"), {
		description = "GitHub PR window",
	})

	-- Launch numbr with Super+Shift+N
	hl.bind(mainMod .. " + SHIFT + N", hl.dsp.exec_cmd("numbr"), { description = "Calculator" })

	-- Keybindings cheatsheet
	hl.bind(
		mainMod .. " + SHIFT + U",
		hl.dsp.exec_cmd("~/.config/hypr/scripts/hypr-keybindings.sh"),
		{ description = "Show keybindings" }
	)

	-- Move focus with mainMod + vim keys / arrow keys
	hl.bind(mainMod .. " + H", hl.dsp.focus({ direction = "left" }), { description = "Focus left" })
	hl.bind(mainMod .. " + L", hl.dsp.focus({ direction = "right" }), { description = "Focus right" })
	hl.bind(mainMod .. " + K", hl.dsp.focus({ direction = "up" }), { description = "Focus up" })
	hl.bind(mainMod .. " + J", hl.dsp.focus({ direction = "down" }), { description = "Focus down" })
	hl.bind(mainMod .. " + left", hl.dsp.focus({ direction = "left" }), { description = "Focus left" })
	hl.bind(mainMod .. " + right", hl.dsp.focus({ direction = "right" }), { description = "Focus right" })
	hl.bind(mainMod .. " + up", hl.dsp.focus({ direction = "up" }), { description = "Focus up" })
	hl.bind(mainMod .. " + down", hl.dsp.focus({ direction = "down" }), { description = "Focus down" })

	-- Swap windows with mainMod + SHIFT + vim keys / arrow keys
	hl.bind(mainMod .. " + SHIFT + H", hl.dsp.window.swap({ direction = "left" }), { description = "Swap window left" })
	hl.bind(
		mainMod .. " + SHIFT + L",
		hl.dsp.window.swap({ direction = "right" }),
		{ description = "Swap window right" }
	)
	hl.bind(mainMod .. " + SHIFT + J", hl.dsp.window.swap({ direction = "down" }), { description = "Swap window down" })
	hl.bind(
		mainMod .. " + SHIFT + left",
		hl.dsp.window.swap({ direction = "left" }),
		{ description = "Swap window left" }
	)
	hl.bind(
		mainMod .. " + SHIFT + right",
		hl.dsp.window.swap({ direction = "right" }),
		{ description = "Swap window right" }
	)
	hl.bind(mainMod .. " + SHIFT + up", hl.dsp.window.swap({ direction = "up" }), { description = "Swap window up" })
	hl.bind(
		mainMod .. " + SHIFT + down",
		hl.dsp.window.swap({ direction = "down" }),
		{ description = "Swap window down" }
	)

	-- Alt + Tab: scrolloverview as a visual switcher (core/alttab); releasing Alt confirms.
	-- submap_universal: the overview activates its own submap while open.
	local altTab = require("core.alttab")
	hl.bind("ALT + Tab", altTab.next, { submap_universal = true, description = "Alt+Tab: next window" })
	hl.bind("ALT + SHIFT + Tab", altTab.prev, { submap_universal = true, description = "Alt+Tab: previous window" })
	for _, mods in ipairs({ "ALT", "ALT + SHIFT" }) do
		for _, key in ipairs({ "Alt_L", "Alt_R" }) do
			hl.bind(mods .. " + " .. key, altTab.close, { release = true, transparent = true, submap_universal = true })
		end
	end

	-- Groups (tabbed windows)
	hl.bind(mainMod .. " + G", hl.dsp.group.toggle(), { description = "Toggle window group" }) -- create / dissolve group
	hl.bind(mainMod .. " + SHIFT + G", hl.dsp.group.lock(), { description = "Lock window group" }) -- lock group (no auto-join)
	hl.bind(mainMod .. " + Tab", hl.dsp.group.next(), { description = "Next tab in group" })
	hl.bind(mainMod .. " + SHIFT + Tab", hl.dsp.group.prev(), { description = "Previous tab in group" })

	-- Switch workspaces with mainMod + [0-9]
	-- Move active window to a workspace with mainMod + SHIFT + [0-9]
	for i = 1, 9 do
		hl.bind(mainMod .. " + " .. i, hl.dsp.focus({ workspace = i }), { description = "Switch to workspace " .. i })
		hl.bind(
			mainMod .. " + SHIFT + " .. i,
			hl.dsp.window.move({ workspace = i }),
			{ description = "Move window to workspace " .. i }
		)
	end
	hl.bind(mainMod .. " + 0", hl.dsp.focus({ workspace = 10 }), { description = "Switch to workspace 10" })
	hl.bind(
		mainMod .. " + SHIFT + 0",
		hl.dsp.window.move({ workspace = 10 }),
		{ description = "Move window to workspace 10" }
	)

	-- Special workspace (scratchpad)
	hl.bind(mainMod .. " + S", hl.dsp.workspace.toggle_special("magic"), { description = "Toggle scratchpad" })
	hl.bind(
		mainMod .. " + SHIFT + S",
		hl.dsp.window.move({ workspace = "special:magic" }),
		{ description = "Move window to scratchpad" }
	)

	-- Scroll through existing workspaces with mainMod + scroll
	hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }), { description = "Next workspace" })
	hl.bind(mainMod .. " + mouse_up", hl.dsp.focus({ workspace = "e-1" }), { description = "Previous workspace" })

	-- Cycle through existing workspaces with mainMod + CTRL + vim keys / arrow keys
	hl.bind(mainMod .. " + CTRL + H", hl.dsp.focus({ workspace = "e-1" }), { description = "Previous workspace" })
	hl.bind(mainMod .. " + CTRL + L", hl.dsp.focus({ workspace = "e+1" }), { description = "Next workspace" })
	hl.bind(mainMod .. " + CTRL + left", hl.dsp.focus({ workspace = "e-1" }), { description = "Previous workspace" })
	hl.bind(mainMod .. " + CTRL + right", hl.dsp.focus({ workspace = "e+1" }), { description = "Next workspace" })

	-- Move/resize windows with mainMod + LMB/RMB and dragging
	hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true, description = "Move window (drag)" })
	hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true, description = "Resize window (drag)" })

	-- Resize mode: hold SUPER, tap R, then SUPER + arrows; releasing SUPER exits (core/resize_cycle)
	local resize = require("core.resize_cycle")
	hl.bind(mainMod .. " + R", hl.dsp.submap("resize"), { description = "Resize mode (hold SUPER + arrows)" })
	hl.define_submap("resize", function()
		hl.bind(mainMod .. " + left", resize.shrink, { description = "Resize: smaller" })
		hl.bind(mainMod .. " + right", resize.grow, { description = "Resize: larger / maximize (solo)" })
		hl.bind(mainMod .. " + up", resize.max, { description = "Resize: max width" })
		hl.bind(mainMod .. " + down", resize.center, { description = "Resize: center 50% (solo)" })
		hl.bind("SUPER + SUPER_L", hl.dsp.submap("reset"), { release = true })
		hl.bind("SUPER + SUPER_R", hl.dsp.submap("reset"), { release = true })
		hl.bind("escape", hl.dsp.submap("reset"))
	end)
	hl.bind(
		mainMod .. " + ALT + F",
		resize.full_width,
		{ description = "Full width window" }
	)

	hl.bind(mainMod .. " + comma", hl.dsp.layout("consume_or_expel prev"))
	hl.bind(mainMod .. " + period", hl.dsp.layout("consume_or_expel next"))
	-- Laptop multimedia keys for volume and LCD brightness
	hl.bind(
		"XF86AudioRaiseVolume",
		hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"),
		{ locked = true, repeating = true, description = "Volume up" }
	)
	hl.bind(
		"XF86AudioLowerVolume",
		hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),
		{ locked = true, repeating = true, description = "Volume down" }
	)
	hl.bind(
		"XF86AudioMute",
		hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),
		{ locked = true, repeating = true, description = "Mute audio" }
	)
	hl.bind(
		"XF86AudioMicMute",
		hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),
		{ locked = true, repeating = true, description = "Mute microphone" }
	)
	hl.bind(
		"XF86MonBrightnessUp",
		hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%+"),
		{ locked = true, repeating = true, description = "Brightness up" }
	)
	hl.bind(
		"XF86MonBrightnessDown",
		hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%-"),
		{ locked = true, repeating = true, description = "Brightness down" }
	)

	-- Requires playerctl
	hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"), { locked = true, description = "Next track" })
	hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true, description = "Play/pause" })
	hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true, description = "Play/pause" })
	hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), { locked = true, description = "Previous track" })
end

return M
