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
        "page_browser", "go_to", "skim_to", "go_to_previous_location",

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
        "history", "open_previous_document", "favorites", "collections",
        "book_status", "book_info", "help", "exit_menu",
        "frontlight", "night_mode", "network", "screen", "taps_and_gestures",
        "statistics", "profiles", "news_downloader", "more_tools",
        "filemanager_display_mode", "sort_by", "reverse_sorting",
        "show_filter", "fulltext_search",
    },
}
