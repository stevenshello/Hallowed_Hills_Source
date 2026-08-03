# HH Blip Creator

Open-source Hallowed Hills blip creator for FiveM/QBCore-compatible servers.

This build is meant to actually place map blips from an in-game creator menu.

## What it does

- `/blips`, `/blipcreator`, or `/blipcreate` opens the creator menu.
- `Put Blip Here` grabs your current player location.
- `Use Map Waypoint` grabs your player waypoint from the pause map.
- `Preview` puts a temporary blip down before saving.
- `Save Blip To Map` saves to `blips.json` and refreshes everyone.
- Edit/delete existing blips from the same menu.
- Existing `blips.json` from the uploaded BL resource is preserved.
- No asset escrow, no external CDN.

## Install

1. Drop the `HH_blip_creator` folder into your resources folder.
2. Add this to `server.cfg`:

```cfg
ensure HH_blip_creator
```

3. Restart the resource/server.
4. Use `/blips` in game.

## Permission setup

This build has `Config.RequireAdmin = false` by default so the creator opens while you are testing.

For a live/public server, set this in `config.lua`:

```lua
Config.RequireAdmin = true
```

Then add ACE in `server.cfg`:

```cfg
add_ace group.admin hh.blips allow
add_principal identifier.license:YOUR_LICENSE_HERE group.admin
```

Use `/hh_blips_perms` in-game to print your identifiers and permission status.

## Commands

- `/blips` - open the blip creator menu
- `/blipcreator` - open the blip creator menu
- `/blipcreate` - open the blip creator menu
- `/hh_blips_perms` - debug your access/identifier status
- `/hh_blips_reload` - reload `blips.json`

## Usage

### Put a blip at your feet

1. Stand where the blip should be.
2. Run `/blips`.
3. Click `Put Blip Here`.
4. Type the blip name.
5. Pick a preset or manually enter sprite/color.
6. Click `Save Blip To Map`.

### Put a blip from the pause-map waypoint

1. Open pause map and place your waypoint.
2. Run `/blips`.
3. Click `Use Map Waypoint`.
4. Type the blip name.
5. Click `Save Blip To Map`.
