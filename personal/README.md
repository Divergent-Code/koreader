# personal/

Customisations for my own build. Nothing here is upstream, and upstream never
touches this path — so it does not cause conflicts when rebasing onto a new
release.

## What's on this branch

`personal` is an integration branch: it merges the individual fix branches so
there is one thing to build and run. Each fix stays on its own branch so it can
be rebased independently when upstream moves.

| Branch | What it does |
| ------ | ------------ |
| `fix/15508-newsdownloader-delete-scope` | NewsDownloader deletes only the feed folders it created, instead of emptying the whole download folder. Also open upstream as PR #15762. |
| `fix/5037-folder-up-in-plus-menu` | Adds "Folder up" to the file browser's plus menu, so leaving a folder does not depend on reaching `..` in a long grid. |

### Updating after an upstream release

```bash
git fetch upstream
git rebase upstream/master fix/15508-newsdownloader-delete-scope
git rebase upstream/master fix/5037-folder-up-in-plus-menu
git checkout personal && git reset --hard upstream/master
git merge --no-ff fix/15508-newsdownloader-delete-scope
git merge --no-ff fix/5037-folder-up-in-plus-menu
```

Then re-run `./kodev test front` before building.

## menu/ — cutting the menus down

The reader menu has 166 entries and the file browser 127, with 74 of them in
`setting` alone. This trims them to what actually gets used.

**No code change is involved.** `MenuSorter` already merges a user file from
`<data dir>/settings/<prefix>_menu_order.lua` over the built-in order — the
feature shipped years ago, it was just never surfaced. So this survives updates
on its own and needs neither a fork nor a patch.

### The trap

`KOMenu:disabled` is applied *after* the menu is built, so it only suppresses
**orphans**. Dropping an entry from the order lists is not enough on its own —
it comes back at the top of the first menu prefixed `NEW: `. Hiding something
requires **both**: leave it out of the lists *and* name it in `KOMenu:disabled`.
The generator does both; that is most of why it exists.

### Regenerating

Edit `keeplist.lua` — everything listed stays, everything else is hidden.
Naming a submenu (e.g. `network`) keeps all of it. Then, from a container with
the extracted AppImage at `$KO`:

```bash
$KO/luajit personal/menu/gen-menu-order.lua \
    frontend/ui/elements/reader_menu_order.lua \
    personal/menu/keeplist.lua reader \
    > personal/menu/generated/reader_menu_order.lua
```

Same again with `filemanager_menu_order.lua` and `filemanager`.

`menutree.lua` prints the full id tree if you need to find the name of something.

### Installing

Copy `generated/reader_menu_order.lua` and `generated/filemanager_menu_order.lua`
into the device's `<data dir>/settings/` — on Kobo, `/mnt/onboard/.adds/koreader/settings/`.

- Deleting the files restores the full menu. Nothing is destroyed.
- Hiding an entry does **not** reset the setting behind it. Anything already
  configured stays configured; the control just stops being shown.

### Checking a regenerated file

`menuoverride_spec.lua` runs the real `MenuSorter` over the generated output and
asserts every hidden entry is genuinely gone rather than re-attached as an
orphan. It lives here rather than in `spec/unit/` because it tests my config,
not KOReader, so run it by copying it into the build tree:

```bash
cp personal/menu/menuoverride_spec.lua spec/unit/
KO_MENU_GENERATED=/repo/personal/menu/generated ./kodev test front menuoverride
```

`KO_MENU_GENERATED` defaults to `/repo/personal/menu/generated`, which is where
the repo lands in the build container. Point it elsewhere if that changes; if
the files are missing it says so and names the path it tried.
