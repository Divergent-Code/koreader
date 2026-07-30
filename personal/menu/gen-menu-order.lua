-- Generate a user menu-order override from a keep-list.
--
-- MenuSorter merges <settings dir>/<prefix>_menu_order.lua over the built-in
-- order, key by key. Two things are needed to actually hide an entry:
--   1. drop it from the order lists, so it is never placed, and
--   2. name it in KOMenu:disabled, or it comes back as an orphan prefixed "NEW:".
-- Doing only (1) is the trap: the entry reappears at the top of the first menu.
--
-- usage: luajit gen-menu-order.lua <upstream_order.lua> <keeplist.lua> <which>

package.path = "common/?.lua;frontend/?.lua;./?.lua;" .. package.path
package.preload["device"] = function()
    return setmetatable({}, {__index = function() return function() return false end end})
end

local order = dofile(arg[1])
local keep_list = dofile(arg[2])[arg[3]]
local SEP = "----------------------------"

local keep = {}
for _, id in ipairs(keep_list) do keep[id] = true end

-- Top-level buttons are the menu's skeleton; keep any that still have content.
local tops = {}
for _, id in ipairs(order["KOMenu:menu_buttons"]) do tops[id] = true end

-- Walk the tree, deciding what survives. A submenu survives if it is kept
-- explicitly (which keeps everything under it) or still has surviving children.
local kept_lists, dropped = {}, {}

local function survive(id, inherited, seen)
    if seen[id] then return false end
    seen[id] = true
    local children = order[id]
    local mine = inherited or keep[id]

    if not children then            -- leaf
        if mine then return true end
        dropped[id] = true
        return false
    end

    local out = {}
    for _, child in ipairs(children) do
        if child == SEP then
            out[#out + 1] = child
        elseif survive(child, mine, seen) then
            out[#out + 1] = child
        end
    end
    -- trim separators that ended up leading, trailing or doubled
    local trimmed = {}
    for _, v in ipairs(out) do
        if not (v == SEP and (#trimmed == 0 or trimmed[#trimmed] == SEP)) then
            trimmed[#trimmed + 1] = v
        end
    end
    while #trimmed > 0 and trimmed[#trimmed] == SEP do trimmed[#trimmed] = nil end

    local has_content = #trimmed > 0
    if has_content or tops[id] then
        kept_lists[id] = trimmed
        return true
    end
    dropped[id] = true
    return false
end

for _, top in ipairs(order["KOMenu:menu_buttons"]) do
    survive(top, false, {})
end

-- emit
local function quote(s) return string.format("%q", s) end

local out = {}
out[#out + 1] = "-- Generated menu override. Delete this file to get the full menu back."
out[#out + 1] = "-- Hiding an entry does not change the setting behind it."
out[#out + 1] = "return {"

local names = {}
for id in pairs(kept_lists) do names[#names + 1] = id end
table.sort(names)

for _, id in ipairs(names) do
    local items = kept_lists[id]
    if #items == 0 then
        out[#out + 1] = string.format("    [%s] = {},", quote(id))
    else
        out[#out + 1] = string.format("    [%s] = {", quote(id))
        for _, item in ipairs(items) do
            out[#out + 1] = string.format("        %s,", quote(item))
        end
        out[#out + 1] = "    },"
    end
end

local dropped_names = {}
for id in pairs(dropped) do dropped_names[#dropped_names + 1] = id end
table.sort(dropped_names)

out[#out + 1] = "    -- Without this, everything above would come back as \"NEW: ...\"."
out[#out + 1] = "    [\"KOMenu:disabled\"] = {"
for _, id in ipairs(dropped_names) do
    out[#out + 1] = string.format("        %s,", quote(id))
end
out[#out + 1] = "    },"
out[#out + 1] = "}"

print(table.concat(out, "\n"))
io.stderr:write(string.format("kept %d lists, hid %d entries\n", #names, #dropped_names))
