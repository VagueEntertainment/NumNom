# NumNom

A maths game for small to medium-sized children, first made during the App A Week Challenge. Eat the number cookies
that fit the rule ("Find even numbers", "Count by 3", "7 + 5", "9 - 4"); a cookie that doesn't fit costs one of
three lives. From level 4, Mechaheart the robot comes for the right cookies too: get them before it does.

This is the Godot 4.6 version, built on the [Thicket SDK](https://github.com/RhemaGames/thicket_sdk)
(`addons/thicket_sdk`, a submodule). The older Qt version (Android) is in [`legacy-qt/`](legacy-qt/) for reference.

## Playing

Pick **Easy** (numbers up to 10), **Medium** (50) or **Hard** (100). Click or tap a cookie, or move with the arrows or
d-pad and press Enter or A. Later levels and harder games are worth more points.

## Thicket features

| Feature | Where |
|---|---|
| Log in and sign up | `components/login_panel.gd` |
| High scores, one list per difficulty | `main.gd` (`submit_score` at game over, `request_scores`) |
| Saved progress: level, lives and score after every level, per account | `game/progress.gd`, `main.gd` (Continue) |

The game is saved on this device, under the logged-in account (or as the guest), so a player carries on where they
stopped. A game over clears it.

`tools/make_config.gd` writes the game's identity and store text into `thicket_config.dat`:

    godot --headless --path . -s tools/make_config.gd

## Tests

    GODOT=/path/to/godot tests/run.sh       # headless checks
    GODOT=/path/to/godot tests/screens.sh   # the screens as PNGs

## Credits

Vague Entertainment. Music: "Breezing By". Font: Eraser.
