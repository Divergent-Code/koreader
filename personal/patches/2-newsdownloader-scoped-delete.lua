-- Stops NewsDownloader's "Delete all downloaded items" from emptying the whole
-- download folder. See koreader/koreader#15508.
--
-- The download folder is user-selectable, so it can hold the user's own books.
-- Upstream lists the folder and removes every entry except feed_config.lua,
-- which destroys a library if the folder is pointed at one.
--
-- Ownership is recorded instead. Rather than replacing processFeed() -- a long
-- function that upstream changes often -- this wraps it and diffs the folder:
-- any directory that appeared while a feed was downloading was created by the
-- plugin, and only those may be deleted again. A directory that was already
-- there is never recorded, and so is never touched.

local DataStorage = require("datastorage")
local FFIUtil = require("ffi/util")
local InfoMessage = require("ui/widget/infomessage")
local UIManager = require("ui/uimanager")
local lfs = require("libs/libkoreader-lfs")
local logger = require("logger")
local userpatch = require("userpatch")
local _ = require("gettext")
local T = FFIUtil.template
local BD = require("ui/bidi")

local CREATED_DIRS_KEY = "created_download_dirs"

local function join(dir, name)
    if dir:sub(-1) == "/" then return dir .. name end
    return dir .. "/" .. name
end

-- names of the directories directly inside `dir`
local function subdirs(dir)
    local set = {}
    if not dir or lfs.attributes(dir, "mode") ~= "directory" then return set end
    for entry in lfs.dir(dir) do
        if entry ~= "." and entry ~= ".." then
            if lfs.attributes(join(dir, entry), "mode") == "directory" then
                set[entry] = true
            end
        end
    end
    return set
end

userpatch.registerPatchPluginFunc("news_downloader", function(plugin)
    -- ---------- ownership record ----------

    function plugin:getDefaultDownloadDir()
        return ("%s/%s/"):format(DataStorage:getFullDataDir(), self.download_dir_name)
    end

    function plugin:getCreatedDirs()
        return self.settings:readSetting(CREATED_DIRS_KEY, {})
    end

    function plugin:forgetCreatedDirs()
        self.settings:saveSetting(CREATED_DIRS_KEY, {})
        self.settings:flush()
    end

    -- ---------- claim what a download creates ----------

    local orig_processFeed = plugin.processFeed
    plugin.processFeed = function(self, ...)
        local dir = self.download_dir
        local before = subdirs(dir)

        local rv = table.pack(orig_processFeed(self, ...))

        local created = self:getCreatedDirs()
        local claimed = 0
        for name in pairs(subdirs(dir)) do
            if not before[name] then
                created[name] = true
                claimed = claimed + 1
            end
        end
        if claimed > 0 then
            self.settings:flush()
            logger.dbg("userpatch: NewsDownloader claimed", claimed, "new folder(s)")
        end

        return table.unpack(rv, 1, rv.n)
    end

    -- ---------- delete only what is ours ----------

    plugin.removeNewsButKeepFeedConfig = function(self)
        logger.dbg("userpatch: NewsDownloader removing news from", self.download_dir)

        if self.download_dir == self:getDefaultDownloadDir() then
            -- The plugin created this folder for itself, so everything in it is
            -- ours. This also clears folders predating the record.
            for entry in lfs.dir(self.download_dir) do
                if entry ~= "." and entry ~= ".." and entry ~= self.feed_config_file then
                    local path = join(self.download_dir, entry)
                    local mode = lfs.attributes(path, "mode")
                    if mode == "file" then
                        os.remove(path)
                    elseif mode == "directory" then
                        FFIUtil.purgeDir(path)
                    end
                end
            end
            self:forgetCreatedDirs()
            UIManager:show(InfoMessage:new{
                text = _("All downloaded news feed items deleted."),
            })
            return
        end

        local created = self:getCreatedDirs()
        local deleted = 0
        for name in pairs(created) do
            local path = join(self.download_dir, name)
            if lfs.attributes(path, "mode") == "directory" then
                FFIUtil.purgeDir(path)
                deleted = deleted + 1
            end
            created[name] = nil
        end
        self.settings:flush()

        if deleted == 0 then
            UIManager:show(InfoMessage:new{
                text = T(_("No downloaded news feed items to delete in:\n%1\n\nOnly the feed folders this plugin created are deleted. Anything else here is left alone."),
                    BD.dirpath(self.download_dir)),
            })
        else
            UIManager:show(InfoMessage:new{
                text = T(_("Deleted %1 downloaded news feed folder(s). The rest of the folder was left alone."),
                    deleted),
            })
        end
    end

    logger.info("userpatch: NewsDownloader delete scoped to its own folders")
end)
