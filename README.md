# WhoRolls

An addon for **World of Warcraft: Forever** (interface 16001) that displays each player's Need, Greed or Pass choice, roll value and winner in a window. It also shows players who are still waiting and any other choices reported by the game.

### Installation

1. Copy this project's `WhoRolls` folder to `World of Warcraft/_forever_/Interface/AddOns/WhoRolls`.
2. Enable the addon on the character selection screen and enter the game (or use `/reload`).
3. Use `/wr test` to see an example.

### Usage

The window opens automatically when the game reports a new group loot roll. Drag its background to move it; the position is saved. Use the mouse wheel to see all players and items. Hover over an item for its tooltip; Shift-click it to link it in chat.

| Command | Action |
| --- | --- |
| `/wr` or `/whorolls` | Show or hide the window |
| `/wr test` | Show an example roll |
| `/wr clear` | Clear finished rolls, keeping active rolls |

The addon does not roll for you or replace the original loot window. It also works outside dungeons and raids when group loot is used. The list lasts only for the current session and depends on the game's loot history data. Manual `/roll` and master loot are not tracked.

### Compatibility

Built for the Forever 1.60.1 `C_LootHistory` API.
