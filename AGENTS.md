# Biter Settings

A Factorio 2.1 mod for changing enemy settings in an existing save.

## Rules

1. **`experimental` is always ahead of or equal to `main`, never behind.** Work happens on
   `experimental`. To release, fast-forward `main` to it. If `main` ever gets a commit that
   `experimental` lacks, fast-forward `experimental` to `main` right away.
2. **Only two remote branches: `experimental` and `main`.** Don't push any other branch to origin.
   Delete any other remote branch that turns up, such as a `claude/...` branch.
3. **Only change the version for a release.** Leave the version in `info.json` and in the changelog
   headers alone until a release, and ask the owner before changing it.
4. **`changelog.txt` follows [Factorio's changelog format](https://lua-api.factorio.com/latest/auxiliary/changelog-format.html).**
   A line of 99 dashes, then `Version: X.Y.Z` and `Date: YYYY-MM-DD`. Category lines are indented
   2 spaces and end with `:` (e.g. `Features:`, `Changes:`, `Bugfixes:`, `Balancing:`,
   `Graphics:`). Entries are indented 4 spaces and start with `- `, and continuation lines are
   indented 6 spaces. Use spaces only, with no trailing whitespace and the newest version on top.
5. **List Claude as a co-author on every commit it writes.** End the message with a
   `Co-Authored-By: Claude ... <noreply@anthropic.com>` trailer.
6. **Write in simple, plain English.** Many players are not native English speakers. This covers
   in-game strings, help, docs, the changelog, the README and commit messages. Use short
   sentences and common words, write like a person would, and avoid typical AI phrasing.
7. **Make one cohesive commit per feature or fix.** Fold follow-up tweaks, review fixes and
   changes of direction into that commit (amend it, or squash before pushing) instead of adding
   small commits like "drop the hint line". Before pushing, look at the commits since
   `origin/experimental` and squash any that belong together.

## Factorio

- Mod code must stay Lua 5.2-compatible (Factorio's Lua).
- The game is Factorio 2.1 on Steam, in Steam's `steamapps/common/Factorio` folder.
  The API docs are local, in that folder's `doc-html/`.
- The mod is MIT, see `LICENSE`.

## Releasing

1. Fast-forward `main` to `experimental`.
2. Set the version in `info.json` and add the changelog entry (ask the owner first, rule 3).
3. Commit, then tag `vX.Y.Z`.
4. Build the zip with `git archive --prefix=biter-settings/ -o biter-settings_X.Y.Z.zip HEAD`.
   `.gitattributes` keeps dev-only files out of it.
5. Push `main` and the tag, and fast-forward and push `experimental`.
6. Run `gh release create vX.Y.Z` with the changelog entry as notes and the zip attached.
