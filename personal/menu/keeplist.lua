-- EDIT THIS FILE. Everything listed here stays in the menu; everything else is
-- hidden. Hiding a menu entry does not change the setting behind it -- anything
-- already configured stays configured, you just stop seeing the control.
--
-- Listing a submenu id (e.g. "network") keeps the whole submenu.
-- Deleting a line hides that entry. Adding one back un-hides it.

return {
    reader = {
        -- reading: the things touched mid-book
        "table_of_contents", "bookmarks", "toggle_bookmark", "book_map",
        -- both directions: keeping only "previous" left no way back forward
        -- after following a link or footnote.
        "page_browser", "go_to", "skim_to",
        "go_to_previous_location", "go_to_next_location",

        -- how the text looks
        "document_settings", "change_font", "typography", "set_render_style",
        "style_tweaks", "switch_zoom_mode", "highlight_options",

        -- device state worth reaching often
        "frontlight", "night_mode", "network", "screen", "taps_and_gestures",
        "status_bar",

        -- tools actually in use
        "statistics", "profiles", "news_downloader", "more_tools",

        -- lookup
        "dictionary_lookup", "wikipedia_lookup", "vocabbuilder", "fulltext_search",

        -- getting around the library
        "history", "open_previous_document", "favorites", "collections",
        "book_status", "book_info", "help", "exit_menu",
    },

    filemanager = {
        -- open_last_document, not open_previous_document: the latter is the
        -- reader's id and does not exist here, so listing it kept nothing and
        -- the browser had no way back to the book in progress.
        -- book_status and book_info were the same mistake, with nothing to
        -- restore -- in the browser that information is a long-press on a file,
        -- not a menu entry.
        "history", "open_last_document", "favorites", "collections",
        "help", "exit_menu",
        "frontlight", "night_mode", "network", "screen", "taps_and_gestures",
        "statistics", "profiles", "news_downloader", "more_tools",
        -- file_search finds a book by name. Note fulltext_search is reader-only
        -- and does not exist here, so without this the browser has no search at
        -- all -- listing it here was a no-op that looked like coverage.
        "filemanager_display_mode", "sort_by", "reverse_sorting",
        "show_filter", "file_search",
    },
}
