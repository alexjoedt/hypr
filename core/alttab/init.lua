-- core/alttab/init.lua — Alt+Tab: scrolloverview as a visual window switcher.
--
-- Cycles windows in most-recently-used order like Windows: a quick Alt+Tab
-- toggles between the last two windows, further Tabs while Alt is held go
-- further back. Releasing Alt closes the overview on the selected window.
-- The overview follows focus changes, so each step just focuses the target.
local M = {}

-- Window addresses, most recently used first. Tracked here instead of read
-- from focus_history_id because stepping through windows focuses each one,
-- which would count the windows merely passed over as recently used.
local mru = {}
-- { addresses = snapshot of mru taken on the first press, index = current entry }
-- while Alt is held; nil otherwise.
local cycle = nil
local overviewDefaults = nil

local function touch(address)
    for i = #mru, 1, -1 do
        if mru[i] == address then
            table.remove(mru, i)
        end
    end
    table.insert(mru, 1, address)
end

-- defaults: the regular overview's layout/scale, restored when Alt+Tab closes.
function M.setup(defaults)
    overviewDefaults = defaults

    -- Seed from Hyprland's focus history so the order survives a config reload.
    local windows = hl.get_windows() or {}
    table.sort(windows, function(a, b)
        return a.focus_history_id < b.focus_history_id
    end)
    mru = {}
    for i, w in ipairs(windows) do
        mru[i] = w.address
    end

    hl.on("window.active", function(w)
        if w and not cycle then
            touch(w.address)
        end
    end)
end

local function overview()
    return hl.plugin and hl.plugin.scrolloverview
end

-- Special-workspace windows would pop their workspace over the overview, and
-- the overview itself never shows pinned floating windows.
local function is_candidate(w)
    if w.workspace and w.workspace.special then
        return false
    end
    return not (w.pinned and w.floating)
end

local function start_cycle()
    local candidates = {}
    local unseen = {}
    for _, w in ipairs(hl.get_windows() or {}) do
        if is_candidate(w) then
            candidates[w.address] = true
            unseen[w.address] = true
        end
    end

    local addresses = {}
    for _, address in ipairs(mru) do
        if candidates[address] then
            addresses[#addresses + 1] = address
            unseen[address] = nil
        end
    end
    -- Windows that were never focused (opened in the background) go last.
    for address in pairs(unseen) do
        addresses[#addresses + 1] = address
    end

    local active = hl.get_active_window()
    return {
        addresses = addresses,
        -- Start on the focused window; 0 if nothing in the list is focused.
        index = (active and addresses[1] == active.address) and 1 or 0,
    }
end

local function step(delta)
    if not overview() then
        return
    end

    if not cycle then
        cycle = start_cycle()
        hl.config({
            plugin = {
                scrolloverview = {
                    layout = "horizontal",
                    scale = 0.3,
                },
            },
        })
    end
    overview().overview("on")

    local open = {}
    for _, w in ipairs(hl.get_windows() or {}) do
        open[w.address] = true
    end

    local count = #cycle.addresses
    for _ = 1, count do
        cycle.index = cycle.index + delta
        if cycle.index < 1 then
            cycle.index = count
        elseif cycle.index > count then
            cycle.index = 1
        end

        local address = cycle.addresses[cycle.index]
        if open[address] then
            hl.dispatch(hl.dsp.focus({ window = "address:" .. address }))
            return
        end
    end
end

function M.next()
    step(1)
end

function M.prev()
    step(-1)
end

function M.close()
    if not cycle then
        return
    end

    cycle = nil
    local active = hl.get_active_window()
    if active then
        touch(active.address)
    end
    if not overview() then
        return
    end

    overview().overview("off")
    if overviewDefaults then
        hl.config({ plugin = { scrolloverview = overviewDefaults } })
    end
end

return M
