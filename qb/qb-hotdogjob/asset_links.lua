-- List of asset links (guns, clothes, props, items) from the text files

local AssetLinks = {
    -- Weapons/Guns
    weapons = {
        "https://www.gta5-mods.com/weapons/vom-feuer-professional-smg-add-on-animated-tints-lore-friendly",
        "https://www.gta5-mods.com/weapons/hawk-little-military-pistol-replace-fivem-singleplayer",
        "https://www.gta5-mods.com/weapons/vom-feuer-classic-combat-pistol-sp-fivem-animated-tints-lore-friendly",
        "https://www.gta5-mods.com/weapons/mini-ak-47-sp-fivem",
        "https://www.gta5-mods.com/weapons/hawk-little-barely-legal-shotgun-lore-friendly-equinox407-s-mossberg",
        "https://www.gta5-mods.com/weapons/vom-feuer-combat-pistol-black-mesa-glock-17",
        "https://www.gta5-mods.com/weapons/psa-dagger",
        "https://forum.cfx.re/t/free-weapons-samourai-weaponpack/5296349"
    },

    -- Clothes/Apparel
    clothes = {
        -- From New Text Document (3).txt
        "https://www.gta5-mods.com/player/classy-scarf-pack-unisex",
        "https://www.gta5-mods.com/player/graphic-oversized-t-shirt-pack-mp-male",
        "https://www.gta5-mods.com/player/sapd-patrolmen-san-andreas-police-department-restoration-project",
        "https://www.gta5-mods.com/player/gymbag-for-mp-female-male",
        "https://www.gta5-mods.com/player/hayes-mechanic-uniforms-add-on-fivem-sp-zeusss",
        "https://www.gta5-mods.com/player/graphic-t-shirts-pack-mp-male",
        "https://www.gta5-mods.com/player/just-tees-for-mp-males-females",
        "https://www.gta5-mods.com/player/benny-s-mechanic-chain",
        "https://www.gta5-mods.com/player/graphic-tees-for-mp-males",
        "https://www.gta5-mods.com/player/burger-shot-chain-vybes-customs",
        "https://www.gta5-mods.com/player/holy-tee-pack-for-mp-male",
        "https://www.gta5-mods.com/player/better-helmets-gloves",
        "https://www.gta5-mods.com/player/classic-nba-inspired-jersey-hoodie-combo",
        "https://www.gta5-mods.com/player/san-andreas-department-of-corrections-and-rehabilitation-pack-eup-singleplayer-v1-0-laisanundercover",
        "https://www.gta5-mods.com/player/ls-gangs-menyoo",
        "https://www.gta5-mods.com/player/east-side-ballas-esb-mask-custom-textures-male-female-compatibility",
        "https://www.gta5-mods.com/player/better-windbreakers",
        "https://www.gta5-mods.com/player/better-sweatsuits-for-mp-females",
        "https://www.gta5-mods.com/player/better-baggy-jeans",
        "https://www.gta5-mods.com/player/fib-vest-for-mp-freemode-female",
        "https://www.gta5-mods.com/player/lore-friendly-bandana-pack-for-mp-male-57cc03da-d6c5-49cc-a60f-1684da860f38",
        "https://www.gta5-mods.com/player/high-tops-colors",
        "https://www.gta5-mods.com/player/danish-ems-beredskab-uniform-pack-fivem-ready-joomoo",
        "https://www.gta5-mods.com/player/dk-danish-ems-uniform-fivem-ready",
        "https://www.gta5-mods.com/player/lithuanian-european-ems-gmp-uniforms-for-mp-male-mp-female",
        "https://www.gta5-mods.com/player/rettungsdienst-notarzt-ped-german-paramedic-ems",
        "https://www.gta5-mods.com/player/side-part-loose-wave-hair-for-mp-female",
        "https://www.gta5-mods.com/player/alycia-hair-for-mp-female-quixotic",
        "https://www.gta5-mods.com/player/wavy-hair-with-bun-for-mp-female",
        "https://www.gta5-mods.com/player/tucked-straight-hair-with-bang",
        "https://www.gta5-mods.com/player/mega-hair-pack-for-mp-male",
        "https://www.gta5-mods.com/player/traplanta-s-mega-hair-pack",
        "https://www.gta5-mods.com/player/hair-pack-for-mp-female",
        "https://www.gta5-mods.com/player/3-hair-pack-for-mp-female",
        "https://www.gta5-mods.com/player/2-hair-pack-for-mp-male",
        "https://www.gta5-mods.com/player/fluffy-hair-for-mp-male",
        "https://www.gta5-mods.com/player/new-heads-for-mpmales-females-clutit",
        "https://www.gta5-mods.com/player/sitd-pants-mpfemale-7b875d88-465f-4062-9a1d-61fa0054c316",
        "https://www.gta5-mods.com/player/bennys-original-workwear-full-set",
        "https://www.gta5-mods.com/player/t-shirt-for-male-and-dress-for-female",
        "https://www.gta5-mods.com/player/xmas-clothing-pack-male-and-female-mermaidgamermom",
        "https://www.gta5-mods.com/player/shoes-male-and-female-exclusive-shop",
        "https://www.gta5-mods.com/player/heartless-t-shirt-female-and-male",
        "https://www.gta5-mods.com/player/t-shirt-male-and-female",
        "https://www.gta5-mods.com/player/jacket-male-and-female",
        "https://www.gta5-mods.com/player/black-nitryle-gloves-for-mp-male-sp-fivem-betkal2",
        "https://www.gta5-mods.com/player/colored-gang-masks-for-mp-male",
        "https://www.gta5-mods.com/player/colored-gang-neck-masks-for-mp-male",
        "https://www.gta5-mods.com/player/vlone-ski-mask",
        "https://www.gta5-mods.com/player/ftp-ski-mask-for-mp-male",
        "https://www.gta5-mods.com/player/female-mask",
        "https://www.gta5-mods.com/player/uk-drill-masks-with-bandana-for-franklin",
        "https://www.gta5-mods.com/player/p-covid-mask",
        "https://www.gta5-mods.com/player/vintage-headphone-for-mp-male",
        "https://www.gta5-mods.com/player/mw-2019-ctsfo-kit-for-mp-male",
        "https://www.gta5-mods.com/player/united-states-armed-forces-uniforms-pack-fivem-sp"
    },

    -- Props/Items
    props_items = {
        "https://forum.cfx.re/t/free-esx-qb-stand-treasure-hunting-script-custom-props/5307669",
        "https://forum.cfx.re/t/free-donut-skateboard-props-hodgepodge3d/5306851",
        "https://forum.cfx.re/t/multiplayer-builder-job-qbcore-esx-vrp-standalone-custom-props/4952579"
    }
}

return AssetLinks
