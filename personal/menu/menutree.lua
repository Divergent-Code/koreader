-- Print the full menu tree (ids only) for a given *_menu_order.lua file.
package.path = "common/?.lua;frontend/?.lua;./?.lua;" .. package.path
package.preload["device"] = function()
    return setmetatable({}, {__index = function() return function() return false end end})
end

local order = dofile(arg[1])
local SEP = "----------------------------"

local function walk(id, depth, seen)
    seen[id] = true
    for _, child in ipairs(order[id] or {}) do
        if child ~= SEP then
            local has_sub = order[child] and not seen[child]
            print(string.format("%s%s%s", string.rep("  ", depth), child,
                                has_sub and "/" or ""))
            if has_sub then walk(child, depth + 1, seen) end
        end
    end
end

for _, top in ipairs(order["KOMenu:menu_buttons"]) do
    print("\n[" .. top .. "]")
    walk(top, 1, {[top] = true})
end
