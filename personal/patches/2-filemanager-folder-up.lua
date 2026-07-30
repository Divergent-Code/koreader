-- Adds "Folder up" to the file browser's plus menu.
--
-- In mosaic mode the ".." entry is just the first item of the grid, so in a
-- large folder it can be pages away -- and it is absent entirely if "show
-- parent folder" is off. See koreader/koreader#5037.
--
-- Wraps getPlusDialogButtons() rather than replacing it, so upstream can keep
-- changing the rest of that menu freely. The row is inserted next to "Go to
-- HOME folder": the two are the same kind of thing, ways of leaving this
-- folder. Disabled rather than hidden when going up is impossible, so the menu
-- keeps its shape and the entry keeps its position.

local FileManager = require("apps/filemanager/filemanager")
local UIManager = require("ui/uimanager")
local logger = require("logger")
local _ = require("gettext")

local orig_getPlusDialogButtons = FileManager.getPlusDialogButtons

FileManager.getPlusDialogButtons = function(self)
    local title, buttons = orig_getPlusDialogButtons(self)

    -- Anchor on the home row. In select mode it is absent, and then this patch
    -- correctly does nothing.
    local home_text = _("Go to HOME folder")
    local at
    for i, row in ipairs(buttons) do
        for _idx, button in ipairs(row) do
            if button.text == home_text then
                at = i
                break
            end
        end
        if at then break end
    end

    if not at then
        return title, buttons
    end

    local folder = self.file_chooser.path
    table.insert(buttons, at, {
        {
            text = _("Folder up"),
            enabled = folder ~= "/"
                and not (G_reader_settings:isTrue("lock_home_folder")
                         and folder == G_reader_settings:readSetting("home_dir")),
            callback = function()
                UIManager:close(self.plus_dialog)
                self.file_chooser:onFolderUp()
            end,
        },
    })

    return title, buttons
end

logger.info("userpatch: Folder up added to the plus menu")
