-- Verification for the generated menu overrides. This tests my config, not
-- KOReader, which is why it lives under personal/ rather than in spec/unit/.
-- Proves that every entry the generator hid is really gone -- not merely
-- unplaced and re-attached as an orphan with the "NEW: " prefix.
--
-- Run it by copying this file into the build tree's spec/unit/ and pointing it
-- at the generated files:
--
--   cp personal/menu/menuoverride_spec.lua spec/unit/
--   KO_MENU_GENERATED=/repo/personal/menu/generated ./kodev test front menuoverride
--
-- The default suits the container layout used to build this (repo mounted at
-- /repo); override the variable if it lives somewhere else.

local GENERATED = os.getenv("KO_MENU_GENERATED") or "/repo/personal/menu/generated"

describe("generated menu override", function()
    local MenuSorter
    setup(function()
        require("commonrequire")
        MenuSorter = require("ui/menusorter")
    end)

    local function readGenerated(name)
        local path = GENERATED .. "/" .. name
        local f = io.open(path, "r")
        if not f then
            error(("generated file not found: %s\nSet KO_MENU_GENERATED to the folder holding it.")
                  :format(path))
        end
        f:close()
        return dofile(path)
    end

    local function deepcopy(t)
        if type(t) ~= "table" then return t end
        local out = {}
        for k, v in pairs(t) do out[k] = deepcopy(v) end
        return out
    end

    -- every id mentioned anywhere in the upstream order
    local function allIds(order)
        local ids = {}
        for key, list in pairs(order) do
            if key ~= "KOMenu:menu_buttons" then ids[key] = true end
            if type(list) == "table" then
                for _, child in ipairs(list) do
                    if child ~= "----------------------------" then ids[child] = true end
                end
            end
        end
        return ids
    end

    local function collect(node, found, depth)
        if type(node) ~= "table" or depth > 12 then return end
        if node.id then found[node.id] = node.text or true end
        for _, v in ipairs(node) do collect(v, found, depth + 1) end
        if node.sub_item_table then collect(node.sub_item_table, found, depth + 1) end
    end

    local function check(order_module, generated_name)
        local upstream = deepcopy(require(order_module))
        local user = readGenerated(generated_name)

        local item_table = {["KOMenu:menu_buttons"] = {}}
        for id in pairs(allIds(upstream)) do
            item_table[id] = {text = id}
        end

        local merged = deepcopy(upstream)
        for k, v in pairs(user) do merged[k] = v end

        local sorted = MenuSorter:sort(item_table, merged)
        local found = {}
        collect(sorted, found, 0)
        return found, user
    end

    local function assertHidden(order_module, generated_name)
        local found, user = check(order_module, generated_name)

        local leaked, orphaned = {}, {}
        for _, id in ipairs(user["KOMenu:disabled"]) do
            if found[id] then
                table.insert(leaked, id)
                if type(found[id]) == "string" and found[id]:match("^NEW: ") then
                    table.insert(orphaned, id)
                end
            end
        end
        assert.same({}, orphaned)  -- the failure mode we actually care about
        assert.same({}, leaked)
        return found
    end

    it("hides every disabled reader entry, with none re-attached as orphans", function()
        local found = assertHidden("ui/elements/reader_menu_order",
                                   "reader_menu_order.lua")
        -- and the things worth keeping are still there
        for _, id in ipairs({"table_of_contents", "bookmarks", "frontlight",
                             "night_mode", "change_font", "history",
                             "news_downloader", "patch_management"}) do
            assert.is_truthy(found[id], id .. " should still be in the menu")
        end
    end)

    it("hides every disabled file manager entry, with none re-attached as orphans", function()
        local found = assertHidden("ui/elements/filemanager_menu_order",
                                   "filemanager_menu_order.lua")
        for _, id in ipairs({"history", "favorites", "frontlight", "more_tools"}) do
            assert.is_truthy(found[id], id .. " should still be in the menu")
        end
    end)
end)
