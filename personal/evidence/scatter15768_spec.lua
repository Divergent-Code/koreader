-- Evidence for koreader#15768 -- NewsDownloader adopts a folder the user
-- already had, and writes a feed's articles into it.
--
-- THIS SPEC IS EXPECTED TO FAIL against current master. That is the point: it
-- is the proof, not a passing test. It lives here rather than in spec/unit/ so
-- that whoever fixes the bug sees it go red first, instead of inheriting a
-- green test that quietly encodes the broken behaviour.
--
-- Run it with:
--     cp personal/evidence/scatter15768_spec.lua spec/unit/
--     ./kodev test front scatter15768
--
-- processFeed() picks a feed's output directory from the feed's title and only
-- calls mkdir when nothing is there:
--
--     local feed_output_dir = ("%s%s/"):format(self.download_dir,
--         util.getSafeFilename(util.htmlEntitiesToUtf8(feed_title)))
--     if not lfs.attributes(feed_output_dir, "mode") then
--         lfs.mkdir(feed_output_dir)
--     end
--
-- There is no else. The download folder is user-selectable, so a feed titled
-- "My Books" lands its .epubs inside the user's own "My Books" folder.
--
-- Both cases below resolve to the same path, which is the whole difficulty:
-- the plugin cannot tell its own folder from the user's by looking at it. So
-- the two tests assert opposite things about that one path, separated only by
-- what was on disk beforehand.

describe("NewsDownloader #15768 pre-existing folder adoption", function()
    local NewsDownloader, lfs, ffiutil, tmp_root, saved_download_dir

    setup(function()
        require("commonrequire")
        local plugin_path = "plugins/newsdownloader.koplugin"
        package.path = plugin_path .. "/?.lua;" .. package.path
        NewsDownloader = require("main")
        NewsDownloader.path = plugin_path
        NewsDownloader:lazyInitialization()
        lfs = require("libs/libkoreader-lfs")
        ffiutil = require("ffi/util")
        tmp_root = require("datastorage"):getDataDir() .. "/scatter15768"
        saved_download_dir = NewsDownloader.download_dir
    end)

    teardown(function()
        NewsDownloader.download_dir = saved_download_dir
        if lfs.attributes(tmp_root, "mode") == "directory" then
            ffiutil.purgeDir(tmp_root)
        end
    end)

    local rss = [[
<?xml version="1.0" encoding="UTF-8" ?>
<rss version="2.0">
<channel>
  <title>My Books</title>
  <link>https://example.com/feed</link>
  <description>A feed whose title collides with a folder name</description>
  <item>
    <title>An article</title>
    <link>https://example.com/article</link>
    <description>Article body</description>
  </item>
</channel>
</rss>
]]

    -- The directory processFeed hands to createFromDescription is the one the
    -- articles are written into, so capturing it is enough; nothing is written.
    local function captureOutputDir()
        local feeds = NewsDownloader:deserializeXMLString(rss)
        local captured
        local old = NewsDownloader.createFromDescription
        NewsDownloader.createFromDescription = function(self, feed, title, desc, dir)
            captured = dir
        end
        NewsDownloader:processFeed("rss", feeds, nil, nil, 1, false, false, "Testing", true, nil)
        NewsDownloader.createFromDescription = old
        return captured
    end

    before_each(function()
        if lfs.attributes(tmp_root, "mode") == "directory" then
            ffiutil.purgeDir(tmp_root)
        end
        lfs.mkdir(tmp_root)
        NewsDownloader.download_dir = tmp_root .. "/"
    end)

    -- The control. Nothing on disk, so the folder the plugin makes is its own
    -- and using it is correct. This one passes today and must keep passing.
    it("uses its own new folder when nothing is in the way", function()
        assert.equals(tmp_root .. "/My Books/", captureOutputDir())
    end)

    -- The bug. Same feed, but the folder was the user's first and has their
    -- book in it. Any fix -- disambiguating the name, or refusing -- makes this
    -- pass; today it fails, because the plugin writes straight into it.
    it("must not write into a folder the user already had", function()
        local users_dir = tmp_root .. "/My Books"
        lfs.mkdir(users_dir)
        local marker = io.open(users_dir .. "/my_novel.epub", "w")
        marker:write("the user's own book")
        marker:close()

        local captured = captureOutputDir()

        assert.is_not.equals(users_dir .. "/", captured)
        -- And the user's book is still there either way -- this is pollution,
        -- not deletion. Asserted so a future fix is not mistaken for one.
        assert.is_not_nil(lfs.attributes(users_dir .. "/my_novel.epub", "mode"))
    end)
end)
