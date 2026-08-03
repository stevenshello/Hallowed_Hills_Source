# HD Cayo Perico (Heist Island) — FiveM Map Toggle

This is a cleaned, ready-to-use resource that mounts the Cayo Perico (Heist Island) IPLs.

## Install
1. Copy the `hd_cayo_perico` folder to `resources/[hd]/hd_cayo_perico`.
2. In your `server.cfg`, make sure you have:
   ```cfg
   set sv_enforceGameBuild 2189
   ensure hd_cayo_perico
   ```
   • Requires FXServer build 3324 or newer.
3. Start your server. The minimap mask and island IPLs will toggle in/out automatically when players approach the island.

> Note: The original repo had an extra parent folder (`HeistIsland-main`) with the resource inside `/island`. FiveM flagged the outer folder because it didn’t contain a manifest. This package fixes that by making the resource the top-level folder with a proper `fxmanifest.lua`.
