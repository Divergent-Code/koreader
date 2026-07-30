-- Verification for the user patches. Tests my patches, not KOReader, so it
-- lives here rather than in spec/unit/. Must be run against PRISTINE upstream
-- source, otherwise it proves nothing -- the point is that the patch supplies
-- the behaviour.
--
--   git checkout -- .            # in the build tree
--   cp personal/patches/patches_spec.lua spec/unit/
--   KO_PATCH_DIR=/repo/personal/patches ./kodev test front patches

local PATCH_DIR = os.getenv("KO_PATCH_DIR") or "/repo/personal/patches"

local function patchPath(name)
    local path = PATCH_DIR .. "/" .. name
    local f = io.open(path, "r")
    if not f then
        error(("patch not found: %s\nSet KO_PATCH_DIR to the folder holding it."):format(path))
    end
    f:close()
    return path
end

describe("user patches", function()
    setup(function()
        require("commonrequire")
        disable_plugins()
        require("document/canvascontext"):init(require("device"))
    end)

    describe("2-filemanager-folder-up", function()
        local FileManager, Screen

        setup(function()
            FileManager = require("apps/filemanager/filemanager")
            Screen = require("device").screen
        end)

        local function findButton(buttons, text)
            for _, row in ipairs(buttons) do
                for _, button in ipairs(row) do
                    if button.text == text then return button end
                end
            end
        end

        it("is absent before the patch and present after", function()
            local fm = FileManager:new{
                dimen = Screen:getSize(),
                root_path = "spec/front/unit/data",
            }
            local _t, before = fm:getPlusDialogButtons()
            assert.is_nil(findButton(before, "Folder up"))
            fm:onClose()

            dofile(patchPath("2-filemanager-folder-up.lua"))

            fm = FileManager:new{
                dimen = Screen:getSize(),
                root_path = "spec/front/unit/data",
            }
            local _t2, after = fm:getPlusDialogButtons()
            local button = findButton(after, "Folder up")
            assert.is_not_nil(button)
            assert.is_true(button.enabled)
            -- the row it anchors on is still there
            assert.is_not_nil(findButton(after, "Go to HOME folder"))
            fm:onClose()
        end)
    end)

    describe("2-newsdownloader-scoped-delete", function()
        local NewsDownloader, DataStorage, FFIUtil, UIManager, lfs
        local tmp_dir, saved_dir, saved_show

        setup(function()
            local plugin_path = "plugins/newsdownloader.koplugin"
            package.path = plugin_path .. "/?.lua;" .. package.path
            NewsDownloader = require("main")
            NewsDownloader.path = plugin_path
            NewsDownloader:lazyInitialization()

            DataStorage = require("datastorage")
            FFIUtil = require("ffi/util")
            UIManager = require("ui/uimanager")
            lfs = require("libs/libkoreader-lfs")
            tmp_dir = DataStorage:getDataDir() .. "/patchspec.tmp"

            -- The patch registers through PluginLoader; capture what it registers
            -- and apply it directly to the module, which is what PluginLoader
            -- would hand it anyway.
            local userpatch = require("userpatch")
            local captured
            local orig_register = userpatch.registerPatchPluginFunc
            userpatch.registerPatchPluginFunc = function(name, fn)
                if name == "news_downloader" then captured = fn end
            end
            dofile(patchPath("2-newsdownloader-scoped-delete.lua"))
            userpatch.registerPatchPluginFunc = orig_register
            assert(captured, "patch did not register for news_downloader")
            captured(NewsDownloader)
        end)

        local function touch(path)
            local f = assert(io.open(path, "w"))
            f:write("x")
            f:close()
        end

        before_each(function()
            saved_dir = NewsDownloader.download_dir
            saved_show = UIManager.show
            UIManager.show = function() end
            NewsDownloader:forgetCreatedDirs()
            FFIUtil.purgeDir(tmp_dir)
            lfs.mkdir(tmp_dir)
            NewsDownloader.download_dir = tmp_dir .. "/"
        end)

        after_each(function()
            NewsDownloader.download_dir = saved_dir
            UIManager.show = saved_show
            NewsDownloader:forgetCreatedDirs()
            FFIUtil.purgeDir(tmp_dir)
        end)

        it("leaves files it did not download alone", function()
            touch(tmp_dir .. "/MyBook.epub")
            lfs.mkdir(tmp_dir .. "/MyBook.sdr")
            touch(tmp_dir .. "/MyBook.sdr/metadata.epub.lua")
            lfs.mkdir(tmp_dir .. "/.stfolder")

            NewsDownloader:removeNewsButKeepFeedConfig()

            assert.is_not_nil(lfs.attributes(tmp_dir .. "/MyBook.epub", "mode"))
            assert.is_not_nil(lfs.attributes(tmp_dir .. "/MyBook.sdr", "mode"))
            assert.is_not_nil(lfs.attributes(tmp_dir .. "/MyBook.sdr/metadata.epub.lua", "mode"))
            assert.is_not_nil(lfs.attributes(tmp_dir .. "/.stfolder", "mode"))
        end)

        it("deletes a folder that appeared while a feed downloaded", function()
            -- stand in for a download: the wrapper diffs the folder around it
            local orig_processFeed = NewsDownloader.processFeed
            NewsDownloader.processFeed = function(self)
                lfs.mkdir(self.download_dir .. "Some Feed")
                touch(self.download_dir .. "Some Feed/article.epub")
            end
            -- re-wrap so the patch's diffing runs over our stand-in
            local userpatch = require("userpatch")
            local captured
            local orig_register = userpatch.registerPatchPluginFunc
            userpatch.registerPatchPluginFunc = function(name, fn)
                if name == "news_downloader" then captured = fn end
            end
            dofile(patchPath("2-newsdownloader-scoped-delete.lua"))
            userpatch.registerPatchPluginFunc = orig_register
            captured(NewsDownloader)

            NewsDownloader:processFeed()
            assert.is_true(NewsDownloader:getCreatedDirs()["Some Feed"])

            NewsDownloader:removeNewsButKeepFeedConfig()
            assert.is_nil(lfs.attributes(tmp_dir .. "/Some Feed", "mode"))

            NewsDownloader.processFeed = orig_processFeed
        end)
    end)
end)
