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
| `fix/15508-ownership-recording` | NewsDownloader deletes only the feed folders it created, instead of emptying the whole download folder. |
| `fix/5037-folder-up-in-plus-menu` | Adds "Folder up" to the file browser's plus menu, so leaving a folder does not depend on reaching `..` in a long grid. |
| `fix/4505-delete-installed-dictionary` | Long-press a row in "Manage installed dictionaries" to delete it, instead of finding its folder by hand. |

**Not the same as PR #15762 any more.** That PR started as this ownership-recording
work, but @Frenzie asked for something smaller — rename the menu entry and warn
when a non-empty folder is chosen — so `fix/15508-newsdownloader-delete-scope`
was rebuilt to do that and force-pushed. The ownership version was kept here,
under its own name, because for one person's own device it is the better guard:
it stops the deletion rather than relabelling it. The two are independent, and
only this one is merged into `personal`.

### Updating after an upstream release

```bash
git fetch upstream
git rebase upstream/master fix/15508-ownership-recording
git rebase upstream/master fix/5037-folder-up-in-plus-menu
git rebase upstream/master fix/4505-delete-installed-dictionary
git checkout personal && git reset --hard upstream/master
git merge --no-ff fix/15508-ownership-recording
git merge --no-ff fix/5037-folder-up-in-plus-menu
git merge --no-ff fix/4505-delete-installed-dictionary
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

## evidence/ — specs that are supposed to fail

Reproductions for bugs reported upstream but not fixed. They assert the
behaviour that *should* hold, so they fail against current master. That is
deliberate: whoever fixes the bug should watch the spec go green, rather than
inherit a passing test that quietly encodes the broken behaviour.

**Do not move these into `spec/unit/`.** They would turn `./kodev test front`
red for a bug that is not ours to fix yet.

| File | Issue | Status |
| ---- | ----- | ------ |
| `scatter15768_spec.lua` | [#15768](https://github.com/koreader/koreader/issues/15768) | Fails on master, as intended |

### Running one

```bash
cp personal/evidence/scatter15768_spec.lua spec/unit/
./kodev test front scatter15768
```

Expect **1 pass, 1 fail**. The passing one is the control — with nothing in the
way, NewsDownloader creates and uses its own folder. The failing one is the bug:
the same feed, with a folder of the user's already there, is handed that folder
instead. Both resolve to the same path, which is exactly why the plugin cannot
tell them apart; only the starting state on disk differs.

Remember to `rm spec/unit/scatter15768_spec.lua` afterwards.
