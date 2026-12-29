# Biter Settings

A Factorio mod for changing enemy settings in an existing save.

The rules, Factorio notes and release steps shared by all mods are in `../AGENTS.md`. Read that file too.

## Testing

`bash tests/run.sh` tests the mod in the real game, without a window and without touching your own
saves, mods or settings. Run it after every change to the code or the settings. Put `SPACE_AGE=1` in
front of the command to load Space Age too, which also tests Gleba.

`tests/biter-settings-test` changes the fields as a player would, and checks that only the right values
on the map change and that the fields then show what the map has.
