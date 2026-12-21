# Changelog fragments

Add one file per topic to `changes/`, named `<name>.<type>`. Use a lowercase name made of letters, digits and hyphens.
Each non-empty line is one player-facing entry. The release adds the list marker. Do not prefix entries with `-`.

Write one fact per line in 4–15 words, without a final period or semicolons.

Types map to release sections as follows:

| Type | Release section |
| --- | --- |
| `info` | `Info` |
| `major` | `Major Features` |
| `feature` | `Features` |
| `balance` | `Balancing` |
| `bugfix` | `Bugfixes` |
| `locale` | `Locale` |

Use `info` for what players notice in an existing save or must do by hand, one fact per line. A release adds the line to `changelog.txt` and the matching version section in `docs/save-changes.md`. This README is not a fragment: CI skips it.

CI builds the release notes from these fragments and adds mod-list changes from `info.json`. Do not write mod-list
changes in a fragment or explain the reason for a mod in the list.

Examples:

```text
changes/route-length.balance
Space routes are 75% as long on Easy

changes/recipe-fix.bugfix
Rocket silo construction works again with Rocket Silo Construction enabled

changes/update-save.info
Empty old ESI barrels of merged fluids to get the fluid back
```
