# Biter Settings

A Factorio 2.1 mod for changing enemy settings in an **existing save**: evolution, expansion, peaceful mode and enemy base generation. Normally these can only be chosen when a map is created.

![thumbnail](thumbnail.png)

## How it works

All settings are under **Settings → Mod settings → Map** and can be changed while playing.

When the mod is added to a save, it fills every field with the map's current values, so adding it changes nothing. Changing a field changes the map; nothing else is touched.

## Settings

**Whole map**

| Setting | Notes |
|---|---|
| Evolution on/off | |
| Evolution time / destroy / pollution factor | Same units as the map generator screen (vanilla 40 / 200 / 9). On Gleba, the pollution factor applies to spores. |
| Expansion on/off | |
| Expansion maximum distance | In chunks. |
| Expansion minimum / maximum group size | Raising the minimum above the maximum raises the maximum too, and vice versa. |
| Expansion minimum / maximum cooldown | In minutes. Same min/max behaviour as group size. |

**Per planet** (Nauvis, and Gleba with Space Age)

| Setting | Notes |
|---|---|
| Peaceful mode | Peaceful enemies only attack when attacked. |
| Enemy base frequency / size (%) | Only affects areas generated from now on; existing bases stay. `-1` keeps the planet's own value. |

**Reset to original values** puts everything back to what the map had when the mod was added (for Gleba: when it was first visited).

### Planets you haven't visited

A planet doesn't exist in a save until it's first visited, so its real settings can't be read before then. Until then, its fields show "Keep map's setting" / `-1`. Anything you set is applied when the planet is created, and from then on the fields show its real values.

## `/biters` command

Prints each planet's current evolution, peaceful mode and enemy base settings, plus the map-wide evolution and expansion settings. Works in chat, the server console and RCON.

## Limitations

- Base generation settings only affect newly generated areas; existing bases are not added or removed.
- If enemy settings are changed by console commands or other mods, the fields show stale values until the next game or mod update re-reads the map. Editing a field only writes that one value.
- Vulcanus' demolishers are not covered.

## Installation

Download the zip from the releases or the Factorio mod portal (if published) and place it in your mods folder (`%APPDATA%\Factorio\mods` on Windows), or clone this repository into a folder named `biter-settings` there.

## License

[MIT](LICENSE)
