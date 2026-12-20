# elvo-inventory

Minimal standalone inventory UI for FiveM by **Elvo-Script**. Clean dark layout with green accents, live search, adjustable drop amount, and a right-click context menu to drop items directly onto the ground.

## Features

- Opens/closes with **`F2`** (configurable via `RegisterKeyMapping`)
- Shows **only real items** currently in the player's inventory
- Right-click any item to **Drop** it into the **On the Ground:** panel
- Adjustable drop amount input directly in the top bar
- Right-click items on the ground to **Pick up**
- Live search and weight bar indicator on a clean green theme
- Standalone — server-side exports ready for any framework

## Installation

1. Drop `elvo-inventory` into your server `resources/` directory.
2. Add `ensure elvo-inventory` to your `server.cfg`.
3. Configure items and max weight in `config.lua`.

## Configuration

| Option | Default | Description |
| --- | --- | --- |
| `InvCfg.OpenKey` | `'F2'` | Default keybind to toggle the inventory |
| `InvCfg.MaxWeight` | `24.0` | Maximum carry weight shown on the bar |
| `InvCfg.DropRadius` | `2.5` | Distance in meters for nearby ground drops |
| `InvCfg.DefaultDropAmount` | `1` | Initial value in the top amount input |

## Exports (Server-Side)

Give or remove real items from any script:

```lua
exports['elvo-inventory']:AddItem(source, 'water', 2)
exports['elvo-inventory']:RemoveItem(source, 'water', 1)
