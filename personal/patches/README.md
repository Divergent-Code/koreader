# patches/

Runtime patches for the stock KOReader build, so the two fixes on this branch
can go on the tablet without building anything.

Copy the `2-*.lua` files to the device's `<data dir>/patches/`. On Android that
is:

```
/storage/emulated/0/koreader/patches/
```

Note that is **internal shared storage, not the SD card** — `DataStorage` uses
`android.getExternalStoragePath()`, which is distinct from
`android.getExternalSdPath()`. Books can live on the SD card; this cannot.

Restart KOReader fully afterwards.

## ⚠ Not on the F-Droid build

`userpatch.lua` starts with:

```lua
if isAndroid and android.prop.flavor == "fdroid" then
    return userpatch -- applyPatches is a no-op
end
```

`applyPatches` defaults to an empty function, so on the F-Droid flavour patches
never run — no error, no log line, nothing. Use the APK from the GitHub release
(`koreader-android-arm64-*.apk` for a modern tablet).

## The files

| Patch | What it does |
| ----- | ------------ |
| `2-filemanager-folder-up.lua` | Adds "Folder up" to the file browser's plus menu (#5037). |
| `2-newsdownloader-scoped-delete.lua` | Stops "Delete all downloaded items" emptying the whole download folder (#15508). |

The `2-` prefix is the `late` priority — applied after `UIManager` exists but
before any Reader or FileManager is built, which is what the plugin patch needs.
It also means a failing patch shows an InfoMessage instead of failing silently,
which `early` does not.

## How they are written

Both **wrap** rather than replace, so upstream can keep changing the code around
them:

- The file manager patch wraps `getPlusDialogButtons()` and inserts a row,
  anchored on the "Go to HOME folder" row. In select mode that row is absent and
  the patch correctly does nothing.
- The NewsDownloader patch registers through `userpatch.registerPatchPluginFunc`,
  and wraps `processFeed()` to **diff the download folder around it** — a
  directory that appeared while a feed was downloading was created by the plugin.
  This avoids copying the body of `processFeed`, which is long and changes often.
  Only `removeNewsButKeepFeedConfig()` is replaced outright; it is short and
  self-contained.

This is the tradeoff of patches over a fork: if upstream renames
`getPlusDialogButtons` or `processFeed`, these break **silently at runtime**
rather than at build time. The Patch management menu shows which patches applied,
which is the thing to check after a KOReader update.

## Turning them off

- **Patch management** in the menu (under `more_tools`) — per-patch, in the app.
- Create `<data dir>/patches/.patches_disabled` — disables all of them.
- Or just delete the files.

## Testing a change

`patches_spec.lua` loads each patch and asserts it supplies the behaviour. It
must run against **pristine upstream source** — with the source fixes applied the
tests would pass without the patches doing anything:

```bash
git checkout -- .                       # in the build tree
cp personal/patches/patches_spec.lua spec/unit/
KO_PATCH_DIR=/repo/personal/patches ./kodev test front patches
```

The file manager test asserts the entry is absent before `dofile` and present
after, in one test, so it cannot pass by accident.
