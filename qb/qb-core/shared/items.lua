QBShared = QBShared or {}
QBShared.Items = {

-- WEAPONS
    -- Melee
    weapon_unarmed               = { name = 'weapon_unarmed', label = 'Fists', weight = 1000, type = 'weapon', ammotype = nil, image = 'default.png', unique = true, useable = false, description = 'Fisticuffs' },
    weapon_dagger                = { name = 'weapon_dagger', label = 'Dagger', weight = 1000, type = 'weapon', ammotype = nil, image = 'weapon_dagger.png', unique = true, useable = false, description = 'A short knife with a pointed and edged blade, used as a weapon' },
    weapon_bat                   = { name = 'weapon_bat', label = 'Bat', weight = 1000, type = 'weapon', ammotype = nil, image = 'weapon_bat.png', unique = true, useable = false, description = 'Used for hitting a ball in sports (or other things)' },
    weapon_bottle                = { name = 'weapon_bottle', label = 'Broken Bottle', weight = 1000, type = 'weapon', ammotype = nil, image = 'weapon_bottle.png', unique = true, useable = false, description = 'A broken bottle' },
    weapon_crowbar               = { name = 'weapon_crowbar', label = 'Crowbar', weight = 1000, type = 'weapon', ammotype = nil, image = 'weapon_crowbar.png', unique = true, useable = false, description = 'An iron bar with a flattened end, used as a lever' },
    weapon_flashlight            = { name = 'weapon_flashlight', label = 'Flashlight', weight = 1000, type = 'weapon', ammotype = nil, image = 'weapon_flashlight.png', unique = true, useable = false, description = 'A battery-operated portable light' },
    weapon_golfclub              = { name = 'weapon_golfclub', label = 'Golfclub', weight = 1000, type = 'weapon', ammotype = nil, image = 'weapon_golfclub.png', unique = true, useable = false, description = 'A club used to hit the ball in golf' },
    weapon_hammer                = { name = 'weapon_hammer', label = 'Hammer', weight = 1000, type = 'weapon', ammotype = nil, image = 'weapon_hammer.png', unique = true, useable = false, description = 'Used for jobs such as breaking things (legs) and driving in nails' },
    weapon_hatchet               = { name = 'weapon_hatchet', label = 'Hatchet', weight = 1000, type = 'weapon', ammotype = nil, image = 'weapon_hatchet.png', unique = true, useable = false, description = 'A small axe with a short handle for use in one hand' },
    weapon_pickaxe               = { name = 'weapon_pickaxe', label = 'Pickaxe', weight = 1000, type = 'weapon', ammotype = nil, image = 'pickaxe.png', unique = true, useable = false, description = 'A sturdy pickaxe for mining and breaking rocks' },
    weapon_knuckle               = { name = 'weapon_knuckle', label = 'Knuckle', weight = 1000, type = 'weapon', ammotype = nil, image = 'weapon_knuckle.png', unique = true, useable = false, description = 'A metal guard worn over the knuckles in fighting, especially to increase the effect of the blows' },
    weapon_knife                 = { name = 'weapon_knife', label = 'Knife', weight = 1000, type = 'weapon', ammotype = nil, image = 'weapon_knife.png', unique = true, useable = false, description = 'An instrument composed of a blade fixed into a handle, used for cutting or as a weapon' },
    weapon_machete               = { name = 'weapon_machete', label = 'Machete', weight = 1000, type = 'weapon', ammotype = nil, image = 'weapon_machete.png', unique = true, useable = false, description = 'A broad, heavy knife used as a weapon' },
    weapon_switchblade           = { name = 'weapon_switchblade', label = 'Switchblade', weight = 1000, type = 'weapon', ammotype = nil, image = 'weapon_switchblade.png', unique = true, useable = false, description = 'A knife with a blade that springs out from the handle when a button is pressed' },
    weapon_nightstick            = { name = 'weapon_nightstick', label = 'Nightstick', weight = 1000, type = 'weapon', ammotype = nil, image = 'weapon_nightstick.png', unique = true, useable = false, description = 'A police officer\'s club or billy' },
    weapon_wrench                = { name = 'weapon_wrench', label = 'Wrench', weight = 1000, type = 'weapon', ammotype = nil, image = 'weapon_wrench.png', unique = true, useable = false, description = 'A tool used for gripping and turning nuts, bolts, pipes, etc' },
    weapon_battleaxe             = { name = 'weapon_battleaxe', label = 'Battle Axe', weight = 1000, type = 'weapon', ammotype = nil, image = 'weapon_battleaxe.png', unique = true, useable = false, description = 'A large broad-bladed axe used in ancient warfare' },
    weapon_poolcue               = { name = 'weapon_poolcue', label = 'Poolcue', weight = 1000, type = 'weapon', ammotype = nil, image = 'weapon_poolcue.png', unique = true, useable = false, description = 'A stick used to strike a ball, usually the cue ball (or other things)' },
    weapon_briefcase             = { name = 'weapon_briefcase', label = 'Briefcase', weight = 1000, type = 'weapon', ammotype = nil, image = 'weapon_briefcase.png', unique = true, useable = false, description = 'A briefcase for storing important documents' },
    weapon_briefcase_02          = { name = 'weapon_briefcase_02', label = 'Suitcase', weight = 1000, type = 'weapon', ammotype = nil, image = 'weapon_briefcase_02.PNG', unique = true, useable = false, description = 'Wonderfull for nice vacation to Liberty City' },
    weapon_garbagebag            = { name = 'weapon_garbagebag', label = 'Garbage Bag', weight = 1000, type = 'weapon', ammotype = nil, image = 'weapon_garbagebag.png', unique = true, useable = false, description = 'A garbage bag' },
    weapon_handcuffs             = { name = 'weapon_handcuffs', label = 'Handcuffs', weight = 1000, type = 'weapon', ammotype = nil, image = 'weapon_handcuffs.png', unique = true, useable = false, description = 'A pair of lockable linked metal rings for securing a prisoner\'s wrists' },
    weapon_bread                 = { name = 'weapon_bread', label = 'Baquette', weight = 1000, type = 'weapon', ammotype = nil, image = 'baquette.png', unique = true, useable = false, description = 'Bread...?' },
    weapon_stone_hatchet         = { name = 'weapon_stone_hatchet', label = 'Stone Hatchet', weight = 1000, type = 'weapon', ammotype = nil, image = 'weapon_stone_hatchet.png', unique = true, useable = true, description = 'Stone Hatchet' },
    weapon_candycane             = { name = 'weapon_candycane', label = 'Candy Cane', weight = 1000, type = 'weapon', ammotype = nil, image = 'weapon_candycane.png', unique = true, useable = true, description = 'Candy Cane' },

    -- Handguns
    weapon_pistol                = { name = 'weapon_pistol', label = 'Walther P99', weight = 1000, type = 'weapon', ammotype = 'AMMO_PISTOL', image = 'weapon_pistol.png', unique = true, useable = false, description = 'A small firearm designed to be held in one hand' },
    weapon_uspmatch              = { name = 'weapon_uspmatch', label = 'USP Match', weight = 1000, type = 'weapon', ammotype = 'AMMO_PISTOL', image = 'weapon_uspmatch.png', unique = true, useable = false, description = 'USP Match pistol' },
    weapon_cutlass               = { name = 'weapon_cutlass', label = 'Cutlass', weight = 1000, type = 'weapon', ammotype = 'AMMO_PISTOL', image = 'weapon_cutlass.png', unique = true, useable = false, description = 'Cutlass pistol' },
    weapon_cutlass_gold          = { name = 'weapon_cutlass_gold', label = 'Cutlass Gold', weight = 1000, type = 'weapon', ammotype = 'AMMO_PISTOL', image = 'weapon_cutlass_gold.png', unique = true, useable = false, description = 'Gold cutlass pistol' },
    weapon_makarov               = { name = 'weapon_makarov', label = 'Makarov', weight = 1000, type = 'weapon', ammotype = 'AMMO_PISTOL', image = 'weapon_makarov.png', unique = true, useable = false, description = 'Makarov pistol' },
    weapon_disintegration        = { name = 'weapon_disintegration', label = 'Disintegration', weight = 1000, type = 'weapon', ammotype = 'AMMO_PISTOL', image = 'weapon_disintegration.png', unique = true, useable = false, description = 'Disintegration pistol' },
    weapon_pistol_mk2            = { name = 'weapon_pistol_mk2', label = 'Pistol Mk II', weight = 1000, type = 'weapon', ammotype = 'AMMO_PISTOL', image = 'weapon_pistol_mk2.png', unique = true, useable = false, description = 'An upgraded small firearm designed to be held in one hand' },
    weapon_combatpistol          = { name = 'weapon_combatpistol', label = 'Combat Pistol', weight = 1000, type = 'weapon', ammotype = 'AMMO_PISTOL', image = 'weapon_combatpistol.png', unique = true, useable = false, description = 'A combat version small firearm designed to be held in one hand' },
    weapon_appistol              = { name = 'weapon_appistol', label = 'AP Pistol', weight = 1000, type = 'weapon', ammotype = 'AMMO_PISTOL', image = 'weapon_appistol.png', unique = true, useable = false, description = 'A small firearm designed to be held in one hand that is automatic' },
    weapon_stungun               = { name = 'weapon_stungun', label = 'Taser', weight = 1000, type = 'weapon', ammotype = nil, image = 'weapon_stungun.png', unique = true, useable = false, description = 'A weapon firing barbs attached by wires to batteries, causing temporary paralysis' },
    weapon_pistol50              = { name = 'weapon_pistol50', label = 'Pistol .50', weight = 1000, type = 'weapon', ammotype = 'AMMO_PISTOL', image = 'weapon_pistol50.png', unique = true, useable = false, description = 'A .50 caliber firearm designed to be held with both hands' },
    weapon_snspistol             = { name = 'weapon_snspistol', label = 'SNS Pistol', weight = 1000, type = 'weapon', ammotype = 'AMMO_PISTOL', image = 'weapon_snspistol.png', unique = true, useable = false, description = 'A very small firearm designed to be easily concealed' },
    weapon_heavypistol           = { name = 'weapon_heavypistol', label = 'Heavy Pistol', weight = 1000, type = 'weapon', ammotype = 'AMMO_PISTOL', image = 'weapon_heavypistol.png', unique = true, useable = false, description = 'A hefty firearm designed to be held in one hand (or attempted)' },
    weapon_vintagepistol         = { name = 'weapon_vintagepistol', label = 'Vintage Pistol', weight = 1000, type = 'weapon', ammotype = 'AMMO_PISTOL', image = 'weapon_vintagepistol.png', unique = true, useable = false, description = 'An antique firearm designed to be held in one hand' },
    weapon_flaregun              = { name = 'weapon_flaregun', label = 'Flare Gun', weight = 1000, type = 'weapon', ammotype = 'AMMO_FLARE', image = 'weapon_flaregun.png', unique = true, useable = false, description = 'A handgun for firing signal rockets' },
    weapon_marksmanpistol        = { name = 'weapon_marksmanpistol', label = 'Marksman Pistol', weight = 1000, type = 'weapon', ammotype = 'AMMO_PISTOL', image = 'weapon_marksmanpistol.png', unique = true, useable = false, description = 'A very accurate small firearm designed to be held in one hand' },
    weapon_revolver              = { name = 'weapon_revolver', label = 'Revolver', weight = 1000, type = 'weapon', ammotype = 'AMMO_PISTOL', image = 'weapon_revolver.png', unique = true, useable = false, description = 'A pistol with revolving chambers enabling several shots to be fired without reloading' },
    weapon_revolver_mk2          = { name = 'weapon_revolver_mk2', label = 'Violence', weight = 1000, type = 'weapon', ammotype = 'AMMO_PISTOL', image = 'weapon_revolver_mk2.png', unique = true, useable = true, description = 'da Violence' },
    weapon_doubleaction          = { name = 'weapon_doubleaction', label = 'Double Action Revolver', weight = 1000, type = 'weapon', ammotype = 'AMMO_PISTOL', image = 'weapon_doubleaction.png', unique = true, useable = true, description = 'Double Action Revolver' },
    weapon_snspistol_mk2         = { name = 'weapon_snspistol_mk2', label = 'SNS Pistol Mk II', weight = 1000, type = 'weapon', ammotype = 'AMMO_PISTOL', image = 'weapon_snspistol_mk2.png', unique = true, useable = true, description = 'SNS Pistol MK2' },
    weapon_raypistol             = { name = 'weapon_raypistol', label = 'Up-n-Atomizer', weight = 1000, type = 'weapon', ammotype = 'AMMO_PISTOL', image = 'weapon_raypistol.png', unique = true, useable = true, description = 'Weapon Raypistol' },
    weapon_ceramicpistol         = { name = 'weapon_ceramicpistol', label = 'Ceramic Pistol', weight = 1000, type = 'weapon', ammotype = 'AMMO_PISTOL', image = 'weapon_ceramicpistol.png', unique = true, useable = true, description = 'Weapon Ceramicpistol' },
    weapon_navyrevolver          = { name = 'weapon_navyrevolver', label = 'Navy Revolver', weight = 1000, type = 'weapon', ammotype = 'AMMO_PISTOL', image = 'weapon_navyrevolver.png', unique = true, useable = true, description = 'Weapon Navyrevolver' },
    weapon_gadgetpistol          = { name = 'weapon_gadgetpistol', label = 'Perico Pistol', weight = 1000, type = 'weapon', ammotype = 'AMMO_PISTOL', image = 'weapon_gadgetpistol.png', unique = true, useable = true, description = 'Weapon Gadgetpistol' },
    weapon_pistolxm3             = { name = 'weapon_pistolxm3', label = 'Pistol XM3', weight = 1000, type = 'weapon', ammotype = 'AMMO_PISTOL', image = 'weapon_pistolxm3.png', unique = true, useable = true, description = 'Pistol XM3' },

    -- Submachine Guns
    weapon_microsmg              = { name = 'weapon_microsmg', label = 'Micro SMG', weight = 1000, type = 'weapon', ammotype = 'AMMO_SMG', image = 'weapon_microsmg.png', unique = true, useable = false, description = 'A handheld light weight machine gun' },
    weapon_smg                   = { name = 'weapon_smg', label = 'SMG', weight = 1000, type = 'weapon', ammotype = 'AMMO_SMG', image = 'weapon_smg.png', unique = true, useable = false, description = 'A handheld light weight machine gun' },
    weapon_smg_mk2               = { name = 'weapon_smg_mk2', label = 'SMG Mk II', weight = 1000, type = 'weapon', ammotype = 'AMMO_SMG', image = 'weapon_smg_mk2.png', unique = true, useable = true, description = 'SMG MK2' },
    weapon_assaultsmg            = { name = 'weapon_assaultsmg', label = 'Assault SMG', weight = 1000, type = 'weapon', ammotype = 'AMMO_SMG', image = 'weapon_assaultsmg.png', unique = true, useable = false, description = 'An assault version of a handheld light weight machine gun' },
    weapon_combatpdw             = { name = 'weapon_combatpdw', label = 'Combat PDW', weight = 1000, type = 'weapon', ammotype = 'AMMO_SMG', image = 'weapon_combatpdw.png', unique = true, useable = false, description = 'A combat version of a handheld light weight machine gun' },
    weapon_machinepistol         = { name = 'weapon_machinepistol', label = 'Tec-9', weight = 1000, type = 'weapon', ammotype = 'AMMO_PISTOL', image = 'weapon_machinepistol.png', unique = true, useable = false, description = 'A self-loading pistol capable of burst or fully automatic fire' },
    weapon_minismg               = { name = 'weapon_minismg', label = 'Mini SMG', weight = 1000, type = 'weapon', ammotype = 'AMMO_SMG', image = 'weapon_minismg.png', unique = true, useable = false, description = 'A mini handheld light weight machine gun' },
    weapon_raycarbine            = { name = 'weapon_raycarbine', label = 'Unholy Hellbringer', weight = 1000, type = 'weapon', ammotype = 'AMMO_SMG', image = 'weapon_raycarbine.png', unique = true, useable = true, description = 'Weapon Raycarbine' },
    weapon_pdw                   = { name = 'weapon_pdw', label = 'PDW', weight = 1000, type = 'weapon', ammotype = 'AMMO_SMG', image = 'weapon_pdw.png', unique = true, useable = false, description = 'PDW submachine gun' },
    weapon_saiga                 = { name = 'weapon_saiga', label = 'Saiga', weight = 1000, type = 'weapon', ammotype = 'AMMO_SMG', image = 'weapon_saiga.png', unique = true, useable = false, description = 'Saiga shotgun platform' },

    -- Shotguns
    weapon_pumpshotgun           = { name = 'weapon_pumpshotgun', label = 'Pump Shotgun', weight = 1000, type = 'weapon', ammotype = 'AMMO_SHOTGUN', image = 'weapon_pumpshotgun.png', unique = true, useable = false, description = 'A pump-action smoothbore gun for firing small shot at short range' },
    weapon_sawnoffshotgun        = { name = 'weapon_sawnoffshotgun', label = 'Sawn-off Shotgun', weight = 1000, type = 'weapon', ammotype = 'AMMO_SHOTGUN', image = 'weapon_sawnoffshotgun.png', unique = true, useable = false, description = 'A sawn-off smoothbore gun for firing small shot at short range' },
    weapon_assaultshotgun        = { name = 'weapon_assaultshotgun', label = 'Assault Shotgun', weight = 1000, type = 'weapon', ammotype = 'AMMO_SHOTGUN', image = 'weapon_assaultshotgun.png', unique = true, useable = false, description = 'An assault version of asmoothbore gun for firing small shot at short range' },
    weapon_bullpupshotgun        = { name = 'weapon_bullpupshotgun', label = 'Bullpup Shotgun', weight = 1000, type = 'weapon', ammotype = 'AMMO_SHOTGUN', image = 'weapon_bullpupshotgun.png', unique = true, useable = false, description = 'A compact smoothbore gun for firing small shot at short range' },
    weapon_musket                = { name = 'weapon_musket', label = 'Musket', weight = 1000, type = 'weapon', ammotype = 'AMMO_SHOTGUN', image = 'weapon_musket.png', unique = true, useable = false, description = 'An infantryman\'s light gun with a long barrel, typically smooth-bored, muzzleloading, and fired from the shoulder' },
    weapon_heavyshotgun          = { name = 'weapon_heavyshotgun', label = 'Heavy Shotgun', weight = 1000, type = 'weapon', ammotype = 'AMMO_SHOTGUN', image = 'weapon_heavyshotgun.png', unique = true, useable = false, description = 'A large smoothbore gun for firing small shot at short range' },
    weapon_dbshotgun             = { name = 'weapon_dbshotgun', label = 'Double-barrel Shotgun', weight = 1000, type = 'weapon', ammotype = 'AMMO_SHOTGUN', image = 'weapon_dbshotgun.png', unique = true, useable = false, description = 'A shotgun with two parallel barrels, allowing two single shots to be fired in quick succession' },
    weapon_autoshotgun           = { name = 'weapon_autoshotgun', label = 'Auto Shotgun', weight = 1000, type = 'weapon', ammotype = 'AMMO_SHOTGUN', image = 'weapon_autoshotgun.png', unique = true, useable = false, description = 'A shotgun capable of rapid continous fire' },
    weapon_saiga2                = { name = 'weapon_saiga2', label = 'Saiga2', weight = 1000, type = 'weapon', ammotype = 'AMMO_SHOTGUN', image = 'weapon_saiga2.png', unique = true, useable = false, description = 'Saiga2 shotgun' },
    weapon_pumpshotgun_mk2       = { name = 'weapon_pumpshotgun_mk2', label = 'Pumpshotgun Mk II', weight = 1000, type = 'weapon', ammotype = 'AMMO_SHOTGUN', image = 'weapon_pumpshotgun_mk2.png', unique = true, useable = true, description = 'Pumpshotgun MK2' },
    weapon_combatshotgun         = { name = 'weapon_combatshotgun', label = 'Combat Shotgun', weight = 1000, type = 'weapon', ammotype = 'AMMO_SHOTGUN', image = 'weapon_combatshotgun.png', unique = true, useable = true, description = 'Weapon Combatshotgun' },

    -- Assault Rifles
    weapon_assaultrifle          = { name = 'weapon_assaultrifle', label = 'Assault Rifle', weight = 1000, type = 'weapon', ammotype = 'AMMO_RIFLE', image = 'weapon_assaultrifle.png', unique = true, useable = false, description = 'A rapid-fire, magazine-fed automatic rifle designed for infantry use' },
    weapon_assaultrifle_mk2      = { name = 'weapon_assaultrifle_mk2', label = 'Assault Rifle Mk II', weight = 1000, type = 'weapon', ammotype = 'AMMO_RIFLE', image = 'weapon_assaultrifle_mk2.png', unique = true, useable = true, description = 'Assault Rifle MK2' },
    weapon_carbinerifle          = { name = 'weapon_carbinerifle', label = 'Carbine Rifle', weight = 1000, type = 'weapon', ammotype = 'AMMO_RIFLE', image = 'weapon_carbinerifle.png', unique = true, useable = false, description = 'A light weight automatic rifle' },
    weapon_carbinerifle_mk2      = { name = 'weapon_carbinerifle_mk2', label = 'Carbine Rifle Mk II', weight = 1000, type = 'weapon', ammotype = 'AMMO_RIFLE', image = 'weapon_carbinerifle_mk2.png', unique = true, useable = true, description = 'Carbine Rifle MK2' },
    weapon_advancedrifle         = { name = 'weapon_advancedrifle', label = 'Advanced Rifle', weight = 1000, type = 'weapon', ammotype = 'AMMO_RIFLE', image = 'weapon_advancedrifle.png', unique = true, useable = false, description = 'An assault version of a rapid-fire, magazine-fed automatic rifle designed for infantry use' },
    weapon_specialcarbine        = { name = 'weapon_specialcarbine', label = 'Special Carbine', weight = 1000, type = 'weapon', ammotype = 'AMMO_RIFLE', image = 'weapon_specialcarbine.png', unique = true, useable = false, description = 'An extremely versatile assault rifle for any combat situation' },
    weapon_bullpuprifle          = { name = 'weapon_bullpuprifle', label = 'Bullpup Rifle', weight = 1000, type = 'weapon', ammotype = 'AMMO_RIFLE', image = 'weapon_bullpuprifle.png', unique = true, useable = false, description = 'A compact automatic assault rifle' },
    weapon_compactrifle          = { name = 'weapon_compactrifle', label = 'Compact Rifle', weight = 1000, type = 'weapon', ammotype = 'AMMO_RIFLE', image = 'weapon_compactrifle.png', unique = true, useable = false, description = 'A compact version of an assault rifle' },
    weapon_ar_orange             = { name = 'weapon_ar_orange', label = 'ar_orange', weight = 1000, type = 'weapon', ammotype = 'AMMO_RIFLE', image = 'weapon_ar_orange.png', unique = true, useable = false, description = 'ar_orange' },
    ["weapon_ar-15hw"]           = { name = 'weapon_ar-15hw', label = 'AR-15 HALLOWEEN 2025', weight = 1000, type = 'weapon', ammotype = 'AMMO_RIFLE', image = 'weapon_ar-15hw.png', unique = true, useable = false, description = 'AR-15 HALLOWEEN 2025' },
    weapon_ar_draco              = { name = 'weapon_ar_draco', label = 'draco', weight = 1000, type = 'weapon', ammotype = 'AMMO_RIFLE', image = 'weapon_ar_draco.png', unique = true, useable = false, description = 'draco' },
    weapon_draco1                = { name = 'weapon_draco1', label = 'draco1', weight = 1000, type = 'weapon', ammotype = 'AMMO_RIFLE', image = 'weapon_draco1.png', unique = true, useable = false, description = 'draco1' },
    weapon_mk18md1               = { name = 'weapon_mk18md1', label = 'MK18_MOD1', weight = 1000, type = 'weapon', ammotype = 'AMMO_RIFLE', image = 'weapon_mk18md1.png', unique = true, useable = false, description = 'MK18_MOD1' },
    weapon_maorzoromods          = { name = 'weapon_maorzoromods', label = 'maorzoromods', weight = 1000, type = 'weapon', ammotype = 'AMMO_RIFLE', image = 'weapon_maorzoromods.png', unique = true, useable = false, description = 'maorzoromods' },
    weapon_onepiecekilo141       = { name = 'weapon_onepiecekilo141', label = 'onepiecekilo141', weight = 1000, type = 'weapon', ammotype = 'AMMO_RIFLE', image = 'weapon_onepiecekilo141.png', unique = true, useable = false, description = 'onepiecekilo141' },
    weapon_ar_sukuna             = { name = 'weapon_ar_sukuna', label = 'Sukuna', weight = 1000, type = 'weapon', ammotype = 'AMMO_RIFLE', image = 'weapon_ar_sukuna.png', unique = true, useable = false, description = 'Sukuna' },
    weapon_sukura                = { name = 'weapon_sukura', label = 'Sukura', weight = 1000, type = 'weapon', ammotype = 'AMMO_RIFLE', image = 'weapon_sukura.png', unique = true, useable = false, description = 'Sukura' },
    weapon_skeleton              = { name = 'weapon_skeleton', label = 'ar_skeleton', weight = 1000, type = 'weapon', ammotype = 'AMMO_RIFLE', image = 'weapon_skeleton.png', unique = true, useable = false, description = 'Skeleton rifle' },
    weapon_future                = { name = 'weapon_future', label = 'ar_future', weight = 1000, type = 'weapon', ammotype = 'AMMO_RIFLE', image = 'weapon_future.png', unique = true, useable = false, description = 'Future rifle' },
    weapon_longbow               = { name = 'weapon_longbow', label = 'Longbow', weight = 1000, type = 'weapon', ammotype = 'AMMO_RIFLE', image = 'weapon_longbow.png', unique = true, useable = false, description = 'Longbow rifle' },
    weapon_ak47_holo             = { name = 'weapon_ak47_holo', label = 'AK47 Holo', weight = 1000, type = 'weapon', ammotype = 'AMMO_RIFLE', image = 'weapon_ak47_holo.png', unique = true, useable = false, description = 'AK47 with holo sight' },
    weapon_ak47_reddot           = { name = 'weapon_ak47_reddot', label = 'AK47 Reddot', weight = 1000, type = 'weapon', ammotype = 'AMMO_RIFLE', image = 'weapon_ak47_reddot.png', unique = true, useable = false, description = 'AK47 with reddot sight' },
    weapon_draco2                = { name = 'weapon_draco2', label = 'draco', weight = 1000, type = 'weapon', ammotype = 'AMMO_RIFLE', image = 'weapon_draco2.png', unique = true, useable = false, description = 'draco' },
    weapon_specialcarbine_mk2    = { name = 'weapon_specialcarbine_mk2', label = 'Special Carbine Mk II', weight = 1000, type = 'weapon', ammotype = 'AMMO_RIFLE', image = 'weapon_specialcarbine_mk2.png', unique = true, useable = true, description = 'Weapon Wpecialcarbine MK2' },
    weapon_bullpuprifle_mk2      = { name = 'weapon_bullpuprifle_mk2', label = 'Bullpup Rifle Mk II', weight = 1000, type = 'weapon', ammotype = 'AMMO_RIFLE', image = 'weapon_bullpuprifle_mk2.png', unique = true, useable = true, description = 'Bull Puprifle MK2' },
    weapon_militaryrifle         = { name = 'weapon_militaryrifle', label = 'Military Rifle', weight = 1000, type = 'weapon', ammotype = 'AMMO_RIFLE', image = 'weapon_militaryrifle.png', unique = true, useable = true, description = 'Weapon Militaryrifle' },

    -- Light Machine Guns
    weapon_mg                    = { name = 'weapon_mg', label = 'Machinegun', weight = 1000, type = 'weapon', ammotype = 'AMMO_MG', image = 'weapon_mg.png', unique = true, useable = false, description = 'An automatic gun that fires bullets in rapid succession for as long as the trigger is pressed' },
    weapon_hk21e                 = { name = 'weapon_hk21e', label = 'hk21e', weight = 1000, type = 'weapon', ammotype = 'AMMO_MG', image = 'weapon_hk21e.png', unique = true, useable = false, description = 'hk21e' },
    weapon_combatmg              = { name = 'weapon_combatmg', label = 'Combat MG', weight = 1000, type = 'weapon', ammotype = 'AMMO_MG', image = 'weapon_combatmg.png', unique = true, useable = false, description = 'A combat version of an automatic gun that fires bullets in rapid succession for as long as the trigger is pressed' },
    weapon_gusenberg             = { name = 'weapon_gusenberg', label = 'Thompson SMG', weight = 1000, type = 'weapon', ammotype = 'AMMO_MG', image = 'weapon_gusenberg.png', unique = true, useable = false, description = 'An automatic rifle commonly referred to as a tommy gun' },
    weapon_combatmg_mk2          = { name = 'weapon_combatmg_mk2', label = 'Combat MG Mk II', weight = 1000, type = 'weapon', ammotype = 'AMMO_MG', image = 'weapon_combatmg_mk2.png', unique = true, useable = true, description = 'Weapon Combatmg MK2' },

    -- Sniper Rifles
    weapon_sniperrifle           = { name = 'weapon_sniperrifle', label = 'Sniper Rifle', weight = 1000, type = 'weapon', ammotype = 'AMMO_SNIPER', image = 'weapon_sniperrifle.png', unique = true, useable = false, description = 'A high-precision, long-range rifle' },
    weapon_heavysniper           = { name = 'weapon_heavysniper', label = 'Heavy Sniper', weight = 1000, type = 'weapon', ammotype = 'AMMO_SNIPER', image = 'weapon_heavysniper.png', unique = true, useable = false, description = 'An upgraded high-precision, long-range rifle' },
    weapon_marksmanrifle         = { name = 'weapon_marksmanrifle', label = 'Marksman Rifle', weight = 1000, type = 'weapon', ammotype = 'AMMO_SNIPER', image = 'weapon_marksmanrifle.png', unique = true, useable = false, description = 'A very accurate single-fire rifle' },
    weapon_remotesniper          = { name = 'weapon_remotesniper', label = 'Remote Sniper', weight = 1000, type = 'weapon', ammotype = 'AMMO_SNIPER_REMOTE', image = 'weapon_remotesniper.png', unique = true, useable = false, description = 'A portable high-precision, long-range rifle' },
    weapon_heavysniper_mk2       = { name = 'weapon_heavysniper_mk2', label = 'Heavy Sniper Mk II', weight = 1000, type = 'weapon', ammotype = 'AMMO_SNIPER', image = 'weapon_heavysniper_mk2.png', unique = true, useable = true, description = 'Weapon Heavysniper MK2' },
    weapon_marksmanrifle_mk2     = { name = 'weapon_marksmanrifle_mk2', label = 'Marksman Rifle Mk II', weight = 1000, type = 'weapon', ammotype = 'AMMO_SNIPER', image = 'weapon_marksmanrifle_mk2.png', unique = true, useable = true, description = 'Weapon Marksmanrifle MK2' },

    -- Heavy Weapons
    weapon_rpg                   = { name = 'weapon_rpg', label = 'RPG', weight = 1000, type = 'weapon', ammotype = 'AMMO_RPG', image = 'weapon_rpg.png', unique = true, useable = false, description = 'A rocket-propelled grenade launcher' },
    weapon_grenadelauncher       = { name = 'weapon_grenadelauncher', label = 'Grenade Launcher', weight = 1000, type = 'weapon', ammotype = 'AMMO_GRENADELAUNCHER', image = 'weapon_grenadelauncher.png', unique = true, useable = false, description = 'A weapon that fires a specially-designed large-caliber projectile, often with an explosive, smoke or gas warhead' },
    weapon_grenadelauncher_smoke = { name = 'weapon_grenadelauncher_smoke', label = 'Smoke Grenade Launcher', weight = 1000, type = 'weapon', ammotype = 'AMMO_GRENADELAUNCHER', image = 'weapon_smokegrenade.png', unique = true, useable = false, description = 'A bomb that produces a lot of smoke when it explodes' },
    weapon_minigun               = { name = 'weapon_minigun', label = 'Minigun', weight = 1000, type = 'weapon', ammotype = 'AMMO_MINIGUN', image = 'weapon_minigun.png', unique = true, useable = false, description = 'A portable machine gun consisting of a rotating cluster of six barrels and capable of variable rates of fire of up to 6,000 rounds per minute' },
    weapon_firework              = { name = 'weapon_firework', label = 'Firework Launcher', weight = 1000, type = 'weapon', ammotype = nil, image = 'weapon_firework.png', unique = true, useable = false, description = 'A device containing gunpowder and other combustible chemicals that causes a spectacular explosion when ignited' },
    weapon_railgun               = { name = 'weapon_railgun', label = 'Railgun', weight = 1000, type = 'weapon', ammotype = nil, image = 'weapon_railgun.png', unique = true, useable = false, description = 'A weapon that uses electromagnetic force to launch high velocity projectiles' },
    weapon_railgunxm3            = { name = 'weapon_railgunxm3', label = 'Railgun XM3', weight = 1000, type = 'weapon', ammotype = nil, image = 'weapon_railgunxm3.png', unique = true, useable = false, description = 'A weapon that uses electromagnetic force to launch high velocity projectiles' },
    weapon_hominglauncher        = { name = 'weapon_hominglauncher', label = 'Homing Launcher', weight = 1000, type = 'weapon', ammotype = 'AMMO_STINGER', image = 'weapon_hominglauncher.png', unique = true, useable = false, description = 'A weapon fitted with an electronic device that enables it to find and hit a target' },
    weapon_compactlauncher       = { name = 'weapon_compactlauncher', label = 'Compact Launcher', weight = 1000, type = 'weapon', ammotype = nil, image = 'weapon_compactlauncher.png', unique = true, useable = false, description = 'A compact grenade launcher' },
    weapon_rayminigun            = { name = 'weapon_rayminigun', label = 'Widowmaker', weight = 1000, type = 'weapon', ammotype = 'AMMO_MINIGUN', image = 'weapon_rayminigun.png', unique = true, useable = true, description = 'Weapon Rayminigun' },

    -- Throwables
    weapon_grenade               = { name = 'weapon_grenade', label = 'Grenade', weight = 1000, type = 'weapon', ammotype = nil, image = 'weapon_grenade.png', unique = true, useable = false, description = 'A handheld throwable bomb' },
    weapon_bzgas                 = { name = 'weapon_bzgas', label = 'BZ Gas', weight = 1000, type = 'weapon', ammotype = nil, image = 'weapon_bzgas.png', unique = true, useable = false, description = 'A cannister of gas that causes extreme pain' },
    weapon_molotov               = { name = 'weapon_molotov', label = 'Molotov', weight = 1000, type = 'weapon', ammotype = nil, image = 'weapon_molotov.png', unique = true, useable = false, description = 'A crude bomb made of a bottle filled with a flammable liquid and fitted with a wick for lighting' },
    weapon_stickybomb            = { name = 'weapon_stickybomb', label = 'C4', weight = 1000, type = 'weapon', ammotype = nil, image = 'weapon_stickybomb.png', unique = true, useable = false, description = 'An explosive charge covered with an adhesive that when thrown against an object sticks until it explodes' },
    weapon_proxmine              = { name = 'weapon_proxmine', label = 'Proxmine Grenade', weight = 1000, type = 'weapon', ammotype = nil, image = 'weapon_proxmine.png', unique = true, useable = false, description = 'A bomb placed on the ground that detonates when going within its proximity' },
    weapon_snowball              = { name = 'weapon_snowball', label = 'Snowball', weight = 1000, type = 'weapon', ammotype = nil, image = 'weapon_snowball.png', unique = true, useable = false, description = 'A ball of packed snow, especially one made for throwing at other people for fun' },
    weapon_pipebomb              = { name = 'weapon_pipebomb', label = 'Pipe Bomb', weight = 1000, type = 'weapon', ammotype = nil, image = 'weapon_pipebomb.png', unique = true, useable = false, description = 'A homemade bomb, the components of which are contained in a pipe' },
    weapon_ball                  = { name = 'weapon_ball', label = 'Ball', weight = 1000, type = 'weapon', ammotype = 'AMMO_BALL', image = 'weapon_ball.png', unique = true, useable = false, description = 'A solid or hollow spherical or egg-shaped object that is kicked, thrown, or hit in a game' },
    weapon_smokegrenade          = { name = 'weapon_smokegrenade', label = 'Smoke Grenade', weight = 1000, type = 'weapon', ammotype = nil, image = 'weapon_c4.png', unique = true, useable = false, description = 'An explosive charge that can be remotely detonated' },
    weapon_flare                 = { name = 'weapon_flare', label = 'Flare pistol', weight = 1000, type = 'weapon', ammotype = 'AMMO_FLARE', image = 'weapon_flare.png', unique = true, useable = false, description = 'A small pyrotechnic devices used for illumination and signalling' },

    -- Miscellaneous
    weapon_petrolcan             = { name = 'weapon_petrolcan', label = 'Petrol Can', weight = 1000, type = 'weapon', ammotype = 'AMMO_PETROLCAN', image = 'weapon_petrolcan.png', unique = true, useable = false, description = 'A robust liquid container made from pressed steel' },
    weapon_fireextinguisher      = { name = 'weapon_fireextinguisher', label = 'Fire Extinguisher', weight = 1000, type = 'weapon', ammotype = nil, image = 'weapon_fireextinguisher.png', unique = true, useable = false, description = 'A portable device that discharges a jet of water, foam, gas, or other material to extinguish a fire' },
    weapon_hazardcan             = { name = 'weapon_hazardcan', label = 'Hazardous Jerry Can', weight = 1000, type = 'weapon', ammotype = 'AMMO_PETROLCAN', image = 'weapon_hazardcan.png', unique = true, useable = true, description = 'Weapon Hazardcan' },
    weapon_c4                    = { name = 'weapon_c4', label = 'weapon_c4', weight = 1000, type = 'weapon', ammotype = nil, image = 'weapon_c4.png', unique = true, useable = false, description = 'A small pyrotechnic devices used for illumination and signalling' },

    -- Weapon Attachments
    clip_attachment              = { name = 'clip_attachment', label = 'Clip', weight = 1000, type = 'item', image = 'clip_attachment.png', unique = false, useable = true, shouldClose = true, description = 'A clip for a weapon' },
    drum_attachment              = { name = 'drum_attachment', label = 'Drum', weight = 1000, type = 'item', image = 'drum_attachment.png', unique = false, useable = true, shouldClose = true, description = 'A drum for a weapon' },
    flashlight_attachment        = { name = 'flashlight_attachment', label = 'Flashlight', weight = 1000, type = 'item', image = 'flashlight_attachment.png', unique = false, useable = true, shouldClose = true, description = 'A flashlight for a weapon' },
    uv_flashlight                = { name = 'uv_flashlight', label = 'UV Flashlight', weight = 1000, type = 'item', image = 'uv_flashlight.png', unique = false, useable = true, shouldClose = true, description = 'A handheld UV flashlight for scanning evidence' },
    suppressor_attachment        = { name = 'suppressor_attachment', label = 'Suppressor', weight = 1000, type = 'item', image = 'suppressor_attachment.png', unique = false, useable = true, shouldClose = true, description = 'A suppressor for a weapon' },
    smallscope_attachment        = { name = 'smallscope_attachment', label = 'Small Scope', weight = 1000, type = 'item', image = 'smallscope_attachment.png', unique = false, useable = true, shouldClose = true, description = 'A small scope for a weapon' },
    medscope_attachment          = { name = 'medscope_attachment', label = 'Medium Scope', weight = 1000, type = 'item', image = 'medscope_attachment.png', unique = false, useable = true, shouldClose = true, description = 'A medium scope for a weapon' },
    largescope_attachment        = { name = 'largescope_attachment', label = 'Large Scope', weight = 1000, type = 'item', image = 'largescope_attachment.png', unique = false, useable = true, shouldClose = true, description = 'A large scope for a weapon' },
    holoscope_attachment         = { name = 'holoscope_attachment', label = 'Holo Scope', weight = 1000, type = 'item', image = 'holoscope_attachment.png', unique = false, useable = true, shouldClose = true, description = 'A holo scope for a weapon' },
    advscope_attachment          = { name = 'advscope_attachment', label = 'Advanced Scope', weight = 1000, type = 'item', image = 'advscope_attachment.png', unique = false, useable = true, shouldClose = true, description = 'An advanced scope for a weapon' },
    nvscope_attachment           = { name = 'nvscope_attachment', label = 'Night Vision Scope', weight = 1000, type = 'item', image = 'nvscope_attachment.png', unique = false, useable = true, shouldClose = true, description = 'A night vision scope for a weapon' },
    thermalscope_attachment      = { name = 'thermalscope_attachment', label = 'Thermal Scope', weight = 1000, type = 'item', image = 'thermalscope_attachment.png', unique = false, useable = true, shouldClose = true, description = 'A thermal scope for a weapon' },
    flat_muzzle_brake            = { name = 'flat_muzzle_brake', label = 'Flat Muzzle Brake', weight = 1000, type = 'item', image = 'flat_muzzle_brake.png', unique = false, useable = true, shouldClose = true, description = 'A muzzle brake for a weapon' },
    tactical_muzzle_brake        = { name = 'tactical_muzzle_brake', label = 'Tactical Muzzle Brake', weight = 1000, type = 'item', image = 'tactical_muzzle_brake.png', unique = false, useable = true, shouldClose = true, description = 'A muzzle brakee for a weapon' },
    fat_end_muzzle_brake         = { name = 'fat_end_muzzle_brake', label = 'Fat End Muzzle Brake', weight = 1000, type = 'item', image = 'fat_end_muzzle_brake.png', unique = false, useable = true, shouldClose = true, description = 'A muzzle brake for a weapon' },
    precision_muzzle_brake       = { name = 'precision_muzzle_brake', label = 'Precision Muzzle Brake', weight = 1000, type = 'item', image = 'precision_muzzle_brake.png', unique = false, useable = true, shouldClose = true, description = 'A muzzle brake for a weapon' },
    heavy_duty_muzzle_brake      = { name = 'heavy_duty_muzzle_brake', label = 'HD Muzzle Brake', weight = 1000, type = 'item', image = 'heavy_duty_muzzle_brake.png', unique = false, useable = true, shouldClose = true, description = 'A muzzle brake for a weapon' },
    slanted_muzzle_brake         = { name = 'slanted_muzzle_brake', label = 'Slanted Muzzle Brake', weight = 1000, type = 'item', image = 'slanted_muzzle_brake.png', unique = false, useable = true, shouldClose = true, description = 'A muzzle brake for a weapon' },
    split_end_muzzle_brake       = { name = 'split_end_muzzle_brake', label = 'Split End Muzzle Brake', weight = 1000, type = 'item', image = 'split_end_muzzle_brake.png', unique = false, useable = true, shouldClose = true, description = 'A muzzle brake for a weapon' },
    squared_muzzle_brake         = { name = 'squared_muzzle_brake', label = 'Squared Muzzle Brake', weight = 1000, type = 'item', image = 'squared_muzzle_brake.png', unique = false, useable = true, shouldClose = true, description = 'A muzzle brake for a weapon' },
    bellend_muzzle_brake         = { name = 'bellend_muzzle_brake', label = 'Bellend Muzzle Brake', weight = 1000, type = 'item', image = 'bellend_muzzle_brake.png', unique = false, useable = true, shouldClose = true, description = 'A muzzle brake for a weapon' },
    barrel_attachment            = { name = 'barrel_attachment', label = 'Barrel', weight = 1000, type = 'item', image = 'barrel_attachment.png', unique = false, useable = true, shouldClose = true, description = 'A barrel for a weapon' },
    grip_attachment              = { name = 'grip_attachment', label = 'Grip', weight = 1000, type = 'item', image = 'grip_attachment.png', unique = false, useable = true, shouldClose = true, description = 'A grip for a weapon' },
    comp_attachment              = { name = 'comp_attachment', label = 'Compensator', weight = 1000, type = 'item', image = 'comp_attachment.png', unique = false, useable = true, shouldClose = true, description = 'A compensator for a weapon' },
    luxuryfinish_attachment      = { name = 'luxuryfinish_attachment', label = 'Luxury Finish', weight = 1000, type = 'item', image = 'luxuryfinish_attachment.png', unique = false, useable = true, shouldClose = true, description = 'A luxury finish for a weapon' },
    digicamo_attachment          = { name = 'digicamo_attachment', label = 'Digital Camo', weight = 1000, type = 'item', image = 'digicamo_attachment.png', unique = false, useable = true, shouldClose = true, description = 'A digital camo for a weapon' },
    brushcamo_attachment         = { name = 'brushcamo_attachment', label = 'Brushstroke Camo', weight = 1000, type = 'item', image = 'brushcamo_attachment.png', unique = false, useable = true, shouldClose = true, description = 'A brushstroke camo for a weapon' },
    woodcamo_attachment          = { name = 'woodcamo_attachment', label = 'Woodland Camo', weight = 1000, type = 'item', image = 'woodcamo_attachment.png', unique = false, useable = true, shouldClose = true, description = 'A woodland camo for a weapon' },
    skullcamo_attachment         = { name = 'skullcamo_attachment', label = 'Skull Camo', weight = 1000, type = 'item', image = 'skullcamo_attachment.png', unique = false, useable = true, shouldClose = true, description = 'A skull camo for a weapon' },
    sessantacamo_attachment      = { name = 'sessantacamo_attachment', label = 'Sessanta Nove Camo', weight = 1000, type = 'item', image = 'sessantacamo_attachment.png', unique = false, useable = true, shouldClose = true, description = 'A sessanta nove camo for a weapon' },
    perseuscamo_attachment       = { name = 'perseuscamo_attachment', label = 'Perseus Camo', weight = 1000, type = 'item', image = 'perseuscamo_attachment.png', unique = false, useable = true, shouldClose = true, description = 'A perseus camo for a weapon' },
    leopardcamo_attachment       = { name = 'leopardcamo_attachment', label = 'Leopard Camo', weight = 1000, type = 'item', image = 'leopardcamo_attachment.png', unique = false, useable = true, shouldClose = true, description = 'A leopard camo for a weapon' },
    zebracamo_attachment         = { name = 'zebracamo_attachment', label = 'Zebra Camo', weight = 1000, type = 'item', image = 'zebracamo_attachment.png', unique = false, useable = true, shouldClose = true, description = 'A zebra camo for a weapon' },
    geocamo_attachment           = { name = 'geocamo_attachment', label = 'Geometric Camo', weight = 1000, type = 'item', image = 'geocamo_attachment.png', unique = false, useable = true, shouldClose = true, description = 'A geometric camo for a weapon' },
    boomcamo_attachment          = { name = 'boomcamo_attachment', label = 'Boom Camo', weight = 1000, type = 'item', image = 'boomcamo_attachment.png', unique = false, useable = true, shouldClose = true, description = 'A boom camo for a weapon' },
    patriotcamo_attachment       = { name = 'patriotcamo_attachment', label = 'Patriot Camo', weight = 1000, type = 'item', image = 'patriotcamo_attachment.png', unique = false, useable = true, shouldClose = true, description = 'A patriot camo for a weapon' },

    -- Weapon Tints
    weapontint_0                 = { name = 'weapontint_0', label = 'Default Tint', weight = 1000, type = 'item', image = 'weapontint_black.png', unique = false, useable = true, shouldClose = true, description = 'Default/Black Weapon Tint' },
    weapontint_1                 = { name = 'weapontint_1', label = 'Green Tint', weight = 1000, type = 'item', image = 'weapontint_green.png', unique = false, useable = true, shouldClose = true, description = 'Green Weapon Tint' },
    weapontint_2                 = { name = 'weapontint_2', label = 'Gold Tint', weight = 1000, type = 'item', image = 'weapontint_gold.png', unique = false, useable = true, shouldClose = true, description = 'Gold Weapon Tint' },
    weapontint_3                 = { name = 'weapontint_3', label = 'Pink Tint', weight = 1000, type = 'item', image = 'weapontint_pink.png', unique = false, useable = true, shouldClose = true, description = 'Pink Weapon Tint' },
    weapontint_4                 = { name = 'weapontint_4', label = 'Army Tint', weight = 1000, type = 'item', image = 'weapontint_army.png', unique = false, useable = true, shouldClose = true, description = 'Army Weapon Tint' },
    weapontint_5                 = { name = 'weapontint_5', label = 'LSPD Tint', weight = 1000, type = 'item', image = 'weapontint_lspd.png', unique = false, useable = true, shouldClose = true, description = 'LSPD Weapon Tint' },
    weapontint_6                 = { name = 'weapontint_6', label = 'Orange Tint', weight = 1000, type = 'item', image = 'weapontint_orange.png', unique = false, useable = true, shouldClose = true, description = 'Orange Weapon Tint' },
    weapontint_7                 = { name = 'weapontint_7', label = 'Platinum Tint', weight = 1000, type = 'item', image = 'weapontint_plat.png', unique = false, useable = true, shouldClose = true, description = 'Platinum Weapon Tint' },
    weapontint_mk2_0             = { name = 'weapontint_mk2_0', label = 'Classic Black Tint', weight = 1000, type = 'item', image = 'weapontint_black.png', unique = false, useable = true, shouldClose = true, description = 'Classic Black Weapon Tint for MK2 Weapons' },
    weapontint_mk2_1             = { name = 'weapontint_mk2_1', label = 'Classic Gray Tint', weight = 1000, type = 'item', image = 'weapontint_black.png', unique = false, useable = true, shouldClose = true, description = 'Classic Gray Weapon Tint for MK2 Weapons' },
    weapontint_mk2_2             = { name = 'weapontint_mk2_2', label = 'Classic Two-Tone Tint', weight = 1000, type = 'item', image = 'weapontint_black.png', unique = false, useable = true, shouldClose = true, description = 'Classic Two-Tone Weapon Tint for MK2 Weapons' },
    weapontint_mk2_3             = { name = 'weapontint_mk2_3', label = 'Classic White Tint', weight = 1000, type = 'item', image = 'weapontint_black.png', unique = false, useable = true, shouldClose = true, description = 'Classic White Weapon Tint for MK2 Weapons' },
    weapontint_mk2_4             = { name = 'weapontint_mk2_4', label = 'Classic Beige Tint', weight = 1000, type = 'item', image = 'weapontint_black.png', unique = false, useable = true, shouldClose = true, description = 'Classic Beige Weapon Tint for MK2 Weapons' },
    weapontint_mk2_5             = { name = 'weapontint_mk2_5', label = 'Classic Green Tint', weight = 1000, type = 'item', image = 'weapontint_black.png', unique = false, useable = true, shouldClose = true, description = 'Classic Green Weapon Tint for MK2 Weapons' },
    weapontint_mk2_6             = { name = 'weapontint_mk2_6', label = 'Classic Blue Tint', weight = 1000, type = 'item', image = 'weapontint_black.png', unique = false, useable = true, shouldClose = true, description = 'Classic Blue Weapon Tint for MK2 Weapons' },
    weapontint_mk2_7             = { name = 'weapontint_mk2_7', label = 'Classic Earth Tint', weight = 1000, type = 'item', image = 'weapontint_black.png', unique = false, useable = true, shouldClose = true, description = 'Classic Earth Weapon Tint for MK2 Weapons' },
    weapontint_mk2_8             = { name = 'weapontint_mk2_8', label = 'Classic Brown & Black Tint', weight = 1000, type = 'item', image = 'weapontint_black.png', unique = false, useable = true, shouldClose = true, description = 'Classic Brown & Black Weapon Tint for MK2 Weapons' },
    weapontint_mk2_9             = { name = 'weapontint_mk2_9', label = 'Red Contrast Tint', weight = 1000, type = 'item', image = 'weapontint_black.png', unique = false, useable = true, shouldClose = true, description = 'Red Contrast Weapon Tint for MK2 Weapons' },
    weapontint_mk2_10            = { name = 'weapontint_mk2_10', label = 'Blue Contrast Tint', weight = 1000, type = 'item', image = 'weapontint_black.png', unique = false, useable = true, shouldClose = true, description = 'Blue Contrast Weapon Tint for MK2 Weapons' },
    weapontint_mk2_11            = { name = 'weapontint_mk2_11', label = 'Yellow Contrast Tint', weight = 1000, type = 'item', image = 'weapontint_black.png', unique = false, useable = true, shouldClose = true, description = 'Yellow Contrast Weapon Tint for MK2 Weapons' },
    weapontint_mk2_12            = { name = 'weapontint_mk2_12', label = 'Orange Contrast Tint', weight = 1000, type = 'item', image = 'weapontint_black.png', unique = false, useable = true, shouldClose = true, description = 'Orange Contrast Weapon Tint for MK2 Weapons' },
    weapontint_mk2_13            = { name = 'weapontint_mk2_13', label = 'Bold Pink Tint', weight = 1000, type = 'item', image = 'weapontint_black.png', unique = false, useable = true, shouldClose = true, description = 'Bold Pink Weapon Tint for MK2 Weapons' },
    weapontint_mk2_14            = { name = 'weapontint_mk2_14', label = 'Bold Purple & Yellow Tint', weight = 1000, type = 'item', image = 'weapontint_black.png', unique = false, useable = true, shouldClose = true, description = 'Bold Purple & Yellow Weapon Tint for MK2 Weapons' },
    weapontint_mk2_15            = { name = 'weapontint_mk2_15', label = 'Bold Orange Tint', weight = 1000, type = 'item', image = 'weapontint_black.png', unique = false, useable = true, shouldClose = true, description = 'Bold Orange Weapon Tint for MK2 Weapons' },
    weapontint_mk2_16            = { name = 'weapontint_mk2_16', label = 'Bold Green & Purple Tint', weight = 1000, type = 'item', image = 'weapontint_black.png', unique = false, useable = true, shouldClose = true, description = 'Bold Green & Purple Weapon Tint for MK2 Weapons' },
    weapontint_mk2_17            = { name = 'weapontint_mk2_17', label = 'Bold Red Features Tint', weight = 1000, type = 'item', image = 'weapontint_black.png', unique = false, useable = true, shouldClose = true, description = 'Bold Red Features Weapon Tint for MK2 Weapons' },
    weapontint_mk2_18            = { name = 'weapontint_mk2_18', label = 'Bold Green Features Tint', weight = 1000, type = 'item', image = 'weapontint_black.png', unique = false, useable = true, shouldClose = true, description = 'Bold Green Features Weapon Tint for MK2 Weapons' },
    weapontint_mk2_19            = { name = 'weapontint_mk2_19', label = 'Bold Cyan Features Tint', weight = 1000, type = 'item', image = 'weapontint_black.png', unique = false, useable = true, shouldClose = true, description = 'Bold Cyan Features Weapon Tint for MK2 Weapons' },
    weapontint_mk2_20            = { name = 'weapontint_mk2_20', label = 'Bold Yellow Features Tint', weight = 1000, type = 'item', image = 'weapontint_black.png', unique = false, useable = true, shouldClose = true, description = 'Bold Yellow Features Weapon Tint for MK2 Weapons' },
    weapontint_mk2_21            = { name = 'weapontint_mk2_21', label = 'Bold Red & White Tint', weight = 1000, type = 'item', image = 'weapontint_black.png', unique = false, useable = true, shouldClose = true, description = 'Bold Red & White Weapon Tint for MK2 Weapons' },
    weapontint_mk2_22            = { name = 'weapontint_mk2_22', label = 'Bold Blue & White Tint', weight = 1000, type = 'item', image = 'weapontint_black.png', unique = false, useable = true, shouldClose = true, description = 'Bold Blue & White Weapon Tint for MK2 Weapons' },
    weapontint_mk2_23            = { name = 'weapontint_mk2_23', label = 'Metallic Gold Tint', weight = 1000, type = 'item', image = 'weapontint_black.png', unique = false, useable = true, shouldClose = true, description = 'Metallic Gold Weapon Tint for MK2 Weapons' },
    weapontint_mk2_24            = { name = 'weapontint_mk2_24', label = 'Metallic Platinum Tint', weight = 1000, type = 'item', image = 'weapontint_black.png', unique = false, useable = true, shouldClose = true, description = 'Metallic Platinum Weapon Tint for MK2 Weapons' },
    weapontint_mk2_25            = { name = 'weapontint_mk2_25', label = 'Metallic Gray & Lilac Tint', weight = 1000, type = 'item', image = 'weapontint_black.png', unique = false, useable = true, shouldClose = true, description = 'Metallic Gray & Lilac Weapon Tint for MK2 Weapons' },
    weapontint_mk2_26            = { name = 'weapontint_mk2_26', label = 'Metallic Purple & Lime Tint', weight = 1000, type = 'item', image = 'weapontint_black.png', unique = false, useable = true, shouldClose = true, description = 'Metallic Purple & Lime Weapon Tint for MK2 Weapons' },
    weapontint_mk2_27            = { name = 'weapontint_mk2_27', label = 'Metallic Red Tint', weight = 1000, type = 'item', image = 'weapontint_black.png', unique = false, useable = true, shouldClose = true, description = 'Metallic Red Weapon Tint for MK2 Weapons' },
    weapontint_mk2_28            = { name = 'weapontint_mk2_28', label = 'Metallic Green Tint', weight = 1000, type = 'item', image = 'weapontint_black.png', unique = false, useable = true, shouldClose = true, description = 'Metallic Green Weapon Tint for MK2 Weapons' },
    weapontint_mk2_29            = { name = 'weapontint_mk2_29', label = 'Metallic Blue Tint', weight = 1000, type = 'item', image = 'weapontint_black.png', unique = false, useable = true, shouldClose = true, description = 'Metallic Blue Weapon Tint for MK2 Weapons' },
    weapontint_mk2_30            = { name = 'weapontint_mk2_30', label = 'Metallic White & Aqua Tint', weight = 1000, type = 'item', image = 'weapontint_black.png', unique = false, useable = true, shouldClose = true, description = 'Metallic White & Aqua Weapon Tint for MK2 Weapons' },
    weapontint_mk2_31            = { name = 'weapontint_mk2_31', label = 'Metallic Orange & Yellow Tint', weight = 1000, type = 'item', image = 'weapontint_black.png', unique = false, useable = true, shouldClose = true, description = 'Metallic Orange & Yellow Weapon Tint for MK2 Weapons' },
    weapontint_mk2_32            = { name = 'weapontint_mk2_32', label = 'Metallic Red and Yellow Tint', weight = 1000, type = 'item', image = 'weapontint_black.png', unique = false, useable = true, shouldClose = true, description = 'Metallic Red and Yellow Weapon Tint for MK2 Weapons' },
    -- ITEMS

    -- Ammo ITEMS (Loose Rounds)
    pistol_ammo                  = { name = 'pistol_ammo', label = 'Pistol Rounds (10)', weight = 200, type = 'item', image = 'pistol_ammo.png', unique = false, useable = true, shouldClose = true, description = 'Loose pistol rounds (10)' },
    rifle_ammo                   = { name = 'rifle_ammo', label = 'Rifle Rounds (10)', weight = 200, type = 'item', image = 'rifle_ammo.png', unique = false, useable = true, shouldClose = true, description = 'Loose rifle rounds (10)' },
    smg_ammo                     = { name = 'smg_ammo', label = 'SMG Rounds (10)', weight = 200, type = 'item', image = 'smg_ammo.png', unique = false, useable = true, shouldClose = true, description = 'Loose SMG rounds (10)' },
    shotgun_ammo                 = { name = 'shotgun_ammo', label = 'Shotgun Shells (10)', weight = 200, type = 'item', image = 'shotgun_ammo.png', unique = false, useable = true, shouldClose = true, description = 'Loose shotgun shells (10)' },
    mg_ammo                      = { name = 'mg_ammo', label = 'MG Rounds (10)', weight = 200, type = 'item', image = 'mg_ammo.png', unique = false, useable = true, shouldClose = true, description = 'Loose MG rounds (10)' },
    snp_ammo                     = { name = 'snp_ammo', label = 'Sniper Rounds (10)', weight = 200, type = 'item', image = 'rifle_ammo.png', unique = false, useable = true, shouldClose = true, description = 'Loose sniper rounds (10)' },
    emp_ammo                     = { name = 'emp_ammo', label = 'EMP Ammo (10)', weight = 200, type = 'item', image = 'emp_ammo.png', unique = false, useable = true, shouldClose = true, description = 'EMP rounds (10)' },

    -- Loaded Magazines
    pistol_mag_10                = { name = 'pistol_mag_10', label = 'Pistol Mag (10)', weight = 200, type = 'item', image = 'pistol_ammo.png', unique = false, useable = true, shouldClose = true, description = 'Loaded 10-round pistol magazine' },
    pistol_mag_30                = { name = 'pistol_mag_30', label = 'Pistol Mag (30)', weight = 200, type = 'item', image = 'pistol_ammo.png', unique = false, useable = true, shouldClose = true, description = 'Loaded 30-round pistol magazine' },
    pistol_mag_50                = { name = 'pistol_mag_50', label = 'Pistol Mag (50)', weight = 200, type = 'item', image = 'pistol_ammo.png', unique = false, useable = true, shouldClose = true, description = 'Loaded 50-round pistol magazine' },
    pistol_mag_60                = { name = 'pistol_mag_60', label = 'Pistol Mag (60)', weight = 200, type = 'item', image = 'pistol_ammo.png', unique = false, useable = true, shouldClose = true, description = 'Loaded 60-round pistol magazine' },
    pistol_mag_100               = { name = 'pistol_mag_100', label = 'Pistol Mag (100)', weight = 200, type = 'item', image = 'pistol_ammo.png', unique = false, useable = true, shouldClose = true, description = 'Loaded 100-round pistol magazine' },

    rifle_mag_10                 = { name = 'rifle_mag_10', label = 'Rifle Mag (10)', weight = 200, type = 'item', image = 'rifle_ammo.png', unique = false, useable = true, shouldClose = true, description = 'Loaded 10-round rifle magazine' },
    rifle_mag_30                 = { name = 'rifle_mag_30', label = 'Rifle Mag (30)', weight = 200, type = 'item', image = 'rifle_ammo.png', unique = false, useable = true, shouldClose = true, description = 'Loaded 30-round rifle magazine' },
    rifle_mag_50                 = { name = 'rifle_mag_50', label = 'Rifle Mag (50)', weight = 200, type = 'item', image = 'rifle_ammo.png', unique = false, useable = true, shouldClose = true, description = 'Loaded 50-round rifle magazine' },
    rifle_mag_60                 = { name = 'rifle_mag_60', label = 'Rifle Mag (60)', weight = 200, type = 'item', image = 'rifle_ammo.png', unique = false, useable = true, shouldClose = true, description = 'Loaded 60-round rifle magazine' },
    rifle_mag_100                = { name = 'rifle_mag_100', label = 'Rifle Mag (100)', weight = 200, type = 'item', image = 'rifle_ammo.png', unique = false, useable = true, shouldClose = true, description = 'Loaded 100-round rifle magazine' },

    smg_mag_10                   = { name = 'smg_mag_10', label = 'SMG Mag (10)', weight = 200, type = 'item', image = 'smg_ammo.png', unique = false, useable = true, shouldClose = true, description = 'Loaded 10-round SMG magazine' },
    smg_mag_30                   = { name = 'smg_mag_30', label = 'SMG Mag (30)', weight = 200, type = 'item', image = 'smg_ammo.png', unique = false, useable = true, shouldClose = true, description = 'Loaded 30-round SMG magazine' },
    smg_mag_50                   = { name = 'smg_mag_50', label = 'SMG Mag (50)', weight = 200, type = 'item', image = 'smg_ammo.png', unique = false, useable = true, shouldClose = true, description = 'Loaded 50-round SMG magazine' },
    smg_mag_60                   = { name = 'smg_mag_60', label = 'SMG Mag (60)', weight = 200, type = 'item', image = 'smg_ammo.png', unique = false, useable = true, shouldClose = true, description = 'Loaded 60-round SMG magazine' },
    smg_mag_100                  = { name = 'smg_mag_100', label = 'SMG Mag (100)', weight = 200, type = 'item', image = 'smg_ammo.png', unique = false, useable = true, shouldClose = true, description = 'Loaded 100-round SMG magazine' },

    shotgun_mag_10               = { name = 'shotgun_mag_10', label = 'Shotgun Mag (10)', weight = 200, type = 'item', image = 'shotgun_ammo.png', unique = false, useable = true, shouldClose = true, description = 'Loaded 10-shell shotgun magazine' },

    mg_mag_100                   = { name = 'mg_mag_100', label = 'MG Mag (100)', weight = 200, type = 'item', image = 'mg_ammo.png', unique = false, useable = true, shouldClose = true, description = 'Loaded 100-round MG magazine' },
    mg_mag_200                   = { name = 'mg_mag_200', label = 'MG Mag (200)', weight = 200, type = 'item', image = 'mg_ammo.png', unique = false, useable = true, shouldClose = true, description = 'Loaded 200-round MG magazine' },

    snp_mag_10                   = { name = 'snp_mag_10', label = 'Sniper Mag (10)', weight = 200, type = 'item', image = 'rifle_ammo.png', unique = false, useable = true, shouldClose = true, description = 'Loaded 10-round sniper magazine' },

    -- Empty Magazines
    pistol_mag_empty_10          = { name = 'pistol_mag_empty_10', label = 'Empty Pistol Mag (10)', weight = 200, type = 'item', image = 'pistol_ammo.png', unique = false, useable = true, shouldClose = true, combinable = {accept = {'pistol_ammo'}, reward = 'pistol_mag_10'}, description = 'Empty 10-round pistol magazine' },
    pistol_mag_empty_30          = { name = 'pistol_mag_empty_30', label = 'Empty Pistol Mag (30)', weight = 200, type = 'item', image = 'pistol_ammo.png', unique = false, useable = true, shouldClose = true, combinable = {accept = {'pistol_ammo'}, reward = 'pistol_mag_30'}, description = 'Empty 30-round pistol magazine' },
    pistol_mag_empty_50          = { name = 'pistol_mag_empty_50', label = 'Empty Pistol Mag (50)', weight = 200, type = 'item', image = 'pistol_ammo.png', unique = false, useable = true, shouldClose = true, combinable = {accept = {'pistol_ammo'}, reward = 'pistol_mag_50'}, description = 'Empty 50-round pistol magazine' },
    pistol_mag_empty_60          = { name = 'pistol_mag_empty_60', label = 'Empty Pistol Mag (60)', weight = 200, type = 'item', image = 'pistol_ammo.png', unique = false, useable = true, shouldClose = true, combinable = {accept = {'pistol_ammo'}, reward = 'pistol_mag_60'}, description = 'Empty 60-round pistol magazine' },
    pistol_mag_empty_100          = { name = 'pistol_mag_empty_100', label = 'Empty Pistol Mag (100)', weight = 200, type = 'item', image = 'pistol_ammo.png', unique = false, useable = true, shouldClose = true, combinable = {accept = {'pistol_ammo'}, reward = 'pistol_mag_100'}, description = 'Empty 100-round pistol magazine' },

    rifle_mag_empty_10           = { name = 'rifle_mag_empty_10', label = 'Empty Rifle Mag (10)', weight = 200, type = 'item', image = 'rifle_ammo.png', unique = false, useable = true, shouldClose = true, combinable = {accept = {'rifle_ammo'}, reward = 'rifle_mag_10'}, description = 'Empty 10-round rifle magazine' },
    rifle_mag_empty_30           = { name = 'rifle_mag_empty_30', label = 'Empty Rifle Mag (30)', weight = 200, type = 'item', image = 'rifle_ammo.png', unique = false, useable = true, shouldClose = true, combinable = {accept = {'rifle_ammo'}, reward = 'rifle_mag_30'}, description = 'Empty 30-round rifle magazine' },
    rifle_mag_empty_50           = { name = 'rifle_mag_empty_50', label = 'Empty Rifle Mag (50)', weight = 200, type = 'item', image = 'rifle_ammo.png', unique = false, useable = true, shouldClose = true, combinable = {accept = {'rifle_ammo'}, reward = 'rifle_mag_50'}, description = 'Empty 50-round rifle magazine' },
    rifle_mag_empty_60           = { name = 'rifle_mag_empty_60', label = 'Empty Rifle Mag (60)', weight = 200, type = 'item', image = 'rifle_ammo.png', unique = false, useable = true, shouldClose = true, combinable = {accept = {'rifle_ammo'}, reward = 'rifle_mag_60'}, description = 'Empty 60-round rifle magazine' },
    rifle_mag_empty_100           = { name = 'rifle_mag_empty_100', label = 'Empty Rifle Mag (100)', weight = 200, type = 'item', image = 'rifle_ammo.png', unique = false, useable = true, shouldClose = true, combinable = {accept = {'rifle_ammo'}, reward = 'rifle_mag_100'}, description = 'Empty 100-round rifle magazine' },

    smg_mag_empty_10             = { name = 'smg_mag_empty_10', label = 'Empty SMG Mag (10)', weight = 200, type = 'item', image = 'smg_ammo.png', unique = false, useable = true, shouldClose = true, combinable = {accept = {'smg_ammo'}, reward = 'smg_mag_10'}, description = 'Empty 10-round SMG magazine' },
    smg_mag_empty_30             = { name = 'smg_mag_empty_30', label = 'Empty SMG Mag (30)', weight = 200, type = 'item', image = 'smg_ammo.png', unique = false, useable = true, shouldClose = true, combinable = {accept = {'smg_ammo'}, reward = 'smg_mag_30'}, description = 'Empty 30-round SMG magazine' },
    smg_mag_empty_50             = { name = 'smg_mag_empty_50', label = 'Empty SMG Mag (50)', weight = 200, type = 'item', image = 'smg_ammo.png', unique = false, useable = true, shouldClose = true, combinable = {accept = {'smg_ammo'}, reward = 'smg_mag_50'}, description = 'Empty 50-round SMG magazine' },
    smg_mag_empty_60             = { name = 'smg_mag_empty_60', label = 'Empty SMG Mag (60)', weight = 200, type = 'item', image = 'smg_ammo.png', unique = false, useable = true, shouldClose = true, combinable = {accept = {'smg_ammo'}, reward = 'smg_mag_60'}, description = 'Empty 60-round SMG magazine' },
    smg_mag_empty_100             = { name = 'smg_mag_empty_100', label = 'Empty SMG Mag (100)', weight = 200, type = 'item', image = 'smg_ammo.png', unique = false, useable = true, shouldClose = true, combinable = {accept = {'smg_ammo'}, reward = 'smg_mag_100'}, description = 'Empty 10-round SMG magazine' },

    shotgun_mag_empty_10         = { name = 'shotgun_mag_empty_10', label = 'Empty Shotgun Mag (10)', weight = 200, type = 'item', image = 'shotgun_ammo.png', unique = false, useable = true, shouldClose = true, combinable = {accept = {'shotgun_ammo'}, reward = 'shotgun_mag_10'}, description = 'Empty 10-shell shotgun magazine' },

    mg_mag_empty_100             = { name = 'mg_mag_empty_100', label = 'Empty MG Mag (100)', weight = 200, type = 'item', image = 'mg_ammo.png', unique = false, useable = true, shouldClose = true, combinable = {accept = {'mg_ammo'}, reward = 'mg_mag_100'}, description = 'Empty 100-round MG magazine' },
    mg_mag_empty_200             = { name = 'mg_mag_empty_200', label = 'Empty MG Mag (200)', weight = 200, type = 'item', image = 'mg_ammo.png', unique = false, useable = true, shouldClose = true, combinable = {accept = {'mg_ammo'}, reward = 'mg_mag_200'}, description = 'Empty 200-round MG magazine' },

    snp_mag_empty_10             = { name = 'snp_mag_empty_10', label = 'Empty Sniper Mag (10)', weight = 200, type = 'item', image = 'rifle_ammo.png', unique = false, useable = true, shouldClose = true, combinable = {accept = {'snp_ammo'}, reward = 'snp_mag_10'}, description = 'Empty 10-round sniper magazine' },

    -- Mag Blueprints
    blueprint_pistol_mag_30      = {name = 'blueprint_pistol_mag_30', label = 'Pistol Mag (30) Blueprint', weight = 100, type = 'item', image = 'pure_blueprint.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = 'Pistol 30-round mag blueprint'},
    blueprint_pistol_mag_50      = {name = 'blueprint_pistol_mag_50', label = 'Pistol Mag (50) Blueprint', weight = 100, type = 'item', image = 'pure_blueprint.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = 'Pistol 50-round mag blueprint'},
    blueprint_pistol_mag_60      = {name = 'blueprint_pistol_mag_60', label = 'Pistol Mag (60) Blueprint', weight = 100, type = 'item', image = 'pure_blueprint.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = 'Pistol 60-round mag blueprint'},
    blueprint_pistol_mag_100     = {name = 'blueprint_pistol_mag_100', label = 'Pistol Mag (100) Blueprint', weight = 100, type = 'item', image = 'pure_blueprint.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = 'Pistol 100-round mag blueprint'},

    blueprint_smg_mag_30         = {name = 'blueprint_smg_mag_30', label = 'SMG Mag (30) Blueprint', weight = 100, type = 'item', image = 'pure_blueprint.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = 'SMG 30-round mag blueprint'},
    blueprint_smg_mag_50         = {name = 'blueprint_smg_mag_50', label = 'SMG Mag (50) Blueprint', weight = 100, type = 'item', image = 'pure_blueprint.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = 'SMG 50-round mag blueprint'},
    blueprint_smg_mag_60         = {name = 'blueprint_smg_mag_60', label = 'SMG Mag (60) Blueprint', weight = 100, type = 'item', image = 'pure_blueprint.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = 'SMG 60-round mag blueprint'},
    blueprint_smg_mag_100        = {name = 'blueprint_smg_mag_100', label = 'SMG Mag (100) Blueprint', weight = 100, type = 'item', image = 'pure_blueprint.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = 'SMG 100-round mag blueprint'},


    blueprint_rifle_mag_30       = {name = 'blueprint_rifle_mag_30', label = 'Rifle Mag (30) Blueprint', weight = 100, type = 'item', image = 'pure_blueprint.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = 'Rifle 30-round mag blueprint'},
    blueprint_rifle_mag_50       = {name = 'blueprint_rifle_mag_50', label = 'Rifle Mag (50) Blueprint', weight = 100, type = 'item', image = 'pure_blueprint.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = 'Rifle 50-round mag blueprint'},
    blueprint_rifle_mag_60       = {name = 'blueprint_rifle_mag_60', label = 'Rifle Mag (60) Blueprint', weight = 100, type = 'item', image = 'pure_blueprint.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = 'Rifle 60-round mag blueprint'},
    blueprint_rifle_mag_100      = {name = 'blueprint_rifle_mag_100', label = 'Rifle Mag (100) Blueprint', weight = 100, type = 'item', image = 'pure_blueprint.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = 'Rifle 100-round mag blueprint'},

    blueprint_mg_mag_100         = {name = 'blueprint_mg_mag_100', label = 'MG Mag (100) Blueprint', weight = 100, type = 'item', image = 'pure_blueprint.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = 'MG 100-round mag blueprint'},
    blueprint_mg_mag_200         = {name = 'blueprint_mg_mag_200', label = 'MG Mag (200) Blueprint', weight = 100, type = 'item', image = 'pure_blueprint.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = 'MG 200-round mag blueprint'},

    blueprint_snp_mag_10         = {name = 'blueprint_snp_mag_10', label = 'Sniper Mag (10) Blueprint', weight = 100, type = 'item', image = 'pure_blueprint.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = 'Sniper 10-round mag blueprint'},

    -- Card ITEMS
    id_card                      = { name = 'id_card', label = 'ID Card', weight = 0, type = 'item', image = 'id_card.png', unique = true, useable = true, shouldClose = true, description = 'A card containing all your information to identify yourself' },
    driver_license               = { name = 'driver_license', label = 'Drivers License', weight = 0, type = 'item', image = 'driver_license.png', unique = true, useable = true, shouldClose = true, description = 'Permit to show you can drive a vehicle' },
    truck_license                = { name = 'truck_license', label = 'Truck License', weight = 0, type = 'item', image = 'driver_license.png', unique = true, useable = true, shouldClose = true, description = 'Permit to operate commercial trucks' },
    bike_license                 = { name = 'bike_license', label = 'Motorcycle License', weight = 0, type = 'item', image = 'driver_license.png', unique = true, useable = true, shouldClose = true, description = 'Permit to operate motorcycles' },
    business_license             = { name = 'business_license', label = 'Business License', weight = 0, type = 'item', image = 'id_card.png', unique = true, useable = true, shouldClose = true, description = 'Permit to operate a registered business' },
    medical_weed_card            = { name = 'medical_weed_card', label = 'Medical Marijuana Card', weight = 0, type = 'item', image = 'id_card.png', unique = true, useable = true, shouldClose = true, description = 'Permit for legal medical cannabis use' },
    lawyerpass                   = { name = 'lawyerpass', label = 'Lawyer Pass', weight = 0, type = 'item', image = 'lawyerpass.png', unique = true, useable = true, shouldClose = false, description = 'Pass exclusive to lawyers to show they can represent a suspect' },
    weaponlicense                = { name = 'weaponlicense', label = 'Weapon License', weight = 0, type = 'item', image = 'weapon_license.png', unique = true, useable = true, shouldClose = true, description = 'Weapon License' },
    bank_card                    = { name = 'bank_card', label = 'Bank Card', weight = 0, type = 'item', image = 'bank_card.png', unique = true, useable = true, shouldClose = true, description = 'Used to access ATM' },
    security_card_01             = { name = 'security_card_01', label = 'Security Card A', weight = 0, type = 'item', image = 'security_card_01.png', unique = false, useable = true, shouldClose = true, description = 'A security card... I wonder what it goes to' },
    security_card_02             = { name = 'security_card_02', label = 'Security Card B', weight = 0, type = 'item', image = 'security_card_02.png', unique = false, useable = true, shouldClose = true, description = 'A security card... I wonder what it goes to' },

    -- Eat ITEMS
    tosti                        = { name = 'tosti', label = 'Grilled Cheese Sandwich', weight = 200, type = 'item', image = 'tosti.png', unique = false, useable = true, shouldClose = true, description = 'Nice to eat' },
    twerks_candy                 = { name = 'twerks_candy', label = 'Twerks', weight = 100, type = 'item', image = 'twerks_candy.png', unique = false, useable = true, shouldClose = true, description = 'Some delicious candy :O' },
    snikkel_candy                = { name = 'snikkel_candy', label = 'Snikkel', weight = 100, type = 'item', image = 'snikkel_candy.png', unique = false, useable = true, shouldClose = true, description = 'Some delicious candy :O' },
    sandwich                     = { name = 'sandwich', label = 'Sandwich', weight = 200, type = 'item', image = 'sandwich.png', unique = false, useable = true, shouldClose = true, description = 'Nice bread for your stomach' },

    -- Drink ITEMS
    water_bottle                 = { name = 'water_bottle', label = 'Bottle of Water', weight = 500, type = 'item', image = 'water_bottle.png', unique = false, useable = true, shouldClose = true, description = 'For all the thirsty out there' },
    coffee                       = { name = 'coffee', label = 'Coffee', weight = 200, type = 'item', image = 'coffee.png', unique = false, useable = true, shouldClose = true, description = 'Pump 4 Caffeine' },
    kurkakola                    = { name = 'kurkakola', label = 'Cola', weight = 500, type = 'item', image = 'cola.png', unique = false, useable = true, shouldClose = true, description = 'For all the thirsty out there' },

    -- Alcohol
    beer                         = { name = 'beer', label = 'Beer', weight = 500, type = 'item', image = 'beer.png', unique = false, useable = true, shouldClose = true, description = 'Nothing like a good cold beer!' },
    whiskey                      = { name = 'whiskey', label = 'Whiskey', weight = 500, type = 'item', image = 'whiskey.png', unique = false, useable = true, shouldClose = true, description = 'For all the thirsty out there' },
    vodka                        = { name = 'vodka', label = 'Vodka', weight = 500, type = 'item', image = 'vodka.png', unique = false, useable = true, shouldClose = true, description = 'For all the thirsty out there' },
    grape                        = { name = 'grape', label = 'Grape', weight = 100, type = 'item', image = 'grape.png', unique = false, useable = true, shouldClose = false, description = 'Mmmmh yummie, grapes' },
    wine                         = { name = 'wine', label = 'Wine', weight = 300, type = 'item', image = 'wine.png', unique = false, useable = true, shouldClose = false, description = 'Some good wine to drink on a fine evening' },
    grapejuice                   = { name = 'grapejuice', label = 'Grape Juice', weight = 200, type = 'item', image = 'grapejuice.png', unique = false, useable = true, shouldClose = false, description = 'Grape juice is said to be healthy' },

    -- Drugs
    joint                        = { name = 'joint', label = 'Joint', weight = 10, type = 'item', image = 'joint.png', unique = true, useable = true, shouldClose = true, description = 'Metadata-driven HH cannabis joint' },
    cokebaggy                    = { name = 'cokebaggy', label = 'Bag of Coke', weight = 550, type = 'item', image = 'cocaine_baggy.png', unique = false, useable = true, shouldClose = true, description = 'To get happy real quick' },
    crack_baggy                  = { name = 'crack_baggy', label = 'Bag of Crack', weight = 180, type = 'item', image = 'crack_baggy.png', unique = false, useable = true, shouldClose = true, description = 'To get happy faster' },
    xtcbaggy                     = { name = 'xtcbaggy', label = 'Bag of XTC', weight = 275, type = 'item', image = 'xtc_baggy.png', unique = false, useable = true, shouldClose = true, description = 'Pop those pills baby' },
    coke_brick                   = { name = 'coke_brick', label = 'Coke Brick', weight = 5000, type = 'item', image = 'coke_brick.png', unique = true, useable = false, shouldClose = true, description = 'Heavy package of cocaine, mostly used for deals and takes a lot of space' },
    weed_brick                   = { name = 'weed_brick', label = 'Weed Brick', weight = 4000, type = 'item', image = 'weed_brick.png', unique = true, useable = false, shouldClose = true, description = 'Legacy metadata-driven cannabis brick' },
    weed_wax                     = { name = 'weed_wax', label = 'Cannabis Wax', weight = 100, type = 'item', image = 'marijuana.png', unique = true, useable = false, shouldClose = true, description = 'Metadata-driven cannabis wax from the HH Weed Wax Press' },
    weed_bag                     = { name = 'weed_bag', label = 'Weed Bag', weight = 2000, type = 'item', image = 'marijuana.png', unique = true, useable = false, shouldClose = true, description = 'Metadata-driven cannabis baggie' },
    canna_eighth_bag             = { name = 'canna_eighth_bag', label = 'Cannabis Bag (1/8 oz)', weight = 350, type = 'item', image = 'marijuana.png', unique = false, useable = false, shouldClose = true, description = 'Dispensary-packed eighth ounce of cannabis flower' },
    canna_quarter_bag            = { name = 'canna_quarter_bag', label = 'Cannabis Bag (1/4 oz)', weight = 700, type = 'item', image = 'marijuana.png', unique = false, useable = false, shouldClose = true, description = 'Dispensary-packed quarter ounce of cannabis flower' },
    canna_half_oz_bag            = { name = 'canna_half_oz_bag', label = 'Cannabis Bag (1/2 oz)', weight = 1400, type = 'item', image = 'marijuana.png', unique = false, useable = false, shouldClose = true, description = 'Dispensary-packed half ounce of cannabis flower' },
    canna_oz_bag                 = { name = 'canna_oz_bag', label = 'Cannabis Bag (1 oz)', weight = 2800, type = 'item', image = 'marijuana.png', unique = false, useable = false, shouldClose = true, description = 'Dispensary-packed full ounce of cannabis flower' },
    thc_gummies_100mg            = { name = 'thc_gummies_100mg', label = 'THC Gummies (100mg)', weight = 150, type = 'item', image = 'twerks_candy.png', unique = false, useable = false, shouldClose = true, description = 'Standard dispensary gummy pack' },
    thc_chocolate_100mg          = { name = 'thc_chocolate_100mg', label = 'THC Chocolate (100mg)', weight = 150, type = 'item', image = 'snikkel_candy.png', unique = false, useable = false, shouldClose = true, description = 'Standard dispensary chocolate pack' },
    thc_gummy_single_10mg        = { name = 'thc_gummy_single_10mg', label = 'THC Gummy (10mg)', weight = 25, type = 'item', image = 'twerks_candy.png', unique = false, useable = false, shouldClose = true, description = 'Single-dose edible gummy' },
    coke_small_brick             = { name = 'coke_small_brick', label = 'Coke Package', weight = 2000, type = 'item', image = 'coke_small_brick.png', unique = true, useable = false, shouldClose = true, description = 'Small package of cocaine, mostly used for deals and takes a lot of space' },
    oxy                          = { name = 'oxy', label = 'Prescription Oxy', weight = 2000, type = 'item', image = 'oxy.png', unique = false, useable = true, shouldClose = true, description = 'The Label Has Been Ripped Off' },
    meth                         = { name = 'meth', label = 'Meth', weight = 2000, type = 'item', image = 'meth_baggy.png', unique = false, useable = true, shouldClose = true, description = 'A baggie of Meth' },
    rolling_paper                = { name = 'rolling_paper', label = 'Rolling Paper', weight = 5, type = 'item', image = 'rolling_paper.png', unique = false, useable = false, shouldClose = true, description = 'Paper made specifically for encasing and smoking tobacco or cannabis.' },
    joint_roller                 = { name = 'joint_roller', label = 'Joint Roller', weight = 1000, type = 'item', image = 'joint_roller.png', unique = false, useable = true, shouldClose = true, description = 'A roller used to craft custom joints and blunts.' },
    blunt_wrap                   = { name = 'blunt_wrap', label = 'Blunt Wrap', weight = 300, type = 'item', image = 'rolling_paper.png', unique = false, useable = false, shouldClose = true, description = 'Offbrand blunt wraps for rolling blunts.' },
    cannagar_wrap                = { name = 'cannagar_wrap', label = 'Cannagar Wrap', weight = 400, type = 'item', image = 'cigar_wrap.png', unique = false, useable = false, shouldClose = true, description = 'Wrap for crafting a cannagar.' },
    challenge_cone_wrap          = { name = 'challenge_cone_wrap', label = 'Challenge Cone Wrap', weight = 400, type = 'item', image = 'rolling_paper.png', unique = false, useable = false, shouldClose = true, description = 'Large cone wrap for challenge rolls.' },

    -- Drug Processing Materials (Hallowed Hills)

    -- Hallowed Hills poppy / shrooms / LSD chain
    poppy_seed                   = { name = 'poppy_seed', label = 'Poppy Seeds', weight = 100, type = 'item', image = 'poppy_seed.png', unique = false, useable = false, shouldClose = true, combinable = nil, description = 'Fictional in-game crop seeds for Hallowed Hills.' },
    poppy_pod                    = { name = 'poppy_pod', label = 'Poppy Pods', weight = 100, type = 'item', image = 'poppy_pod.png', unique = false, useable = false, shouldClose = true, combinable = nil, description = 'Fictional in-game poppy harvest item.' },
    poppy_extract                = { name = 'poppy_extract', label = 'Poppy Extract', weight = 100, type = 'item', image = 'poppy_extract.png', unique = false, useable = false, shouldClose = true, combinable = nil, description = 'Fictional gameplay processing base.' },
    morphine_vial                = { name = 'morphine_vial', label = 'Morphine Vial', weight = 100, type = 'item', image = 'morphine_vial.png', unique = false, useable = false, shouldClose = true, combinable = nil, description = 'Fictional gameplay item.' },
    codeine_syrup                = { name = 'codeine_syrup', label = 'Codeine Syrup', weight = 100, type = 'item', image = 'codeine_syrup.png', unique = false, useable = false, shouldClose = true, combinable = nil, description = 'Fictional gameplay item.' },
    shrooms_raw                  = { name = 'shrooms_raw', label = 'Raw Shrooms', weight = 100, type = 'item', image = 'shrooms_raw.png', unique = false, useable = false, shouldClose = true, combinable = nil, description = 'Raw in-game shrooms.' },
    shroom_baggy                 = { name = 'shroom_baggy', label = 'Shroom Baggy', weight = 100, type = 'item', image = 'shroom_baggy.png', unique = false, useable = false, shouldClose = true, combinable = nil, description = 'Packaged in-game shrooms.' },
    lsd_precursor                = { name = 'lsd_precursor', label = 'LSD Lab Supplies', weight = 100, type = 'item', image = 'lsd_precursor.png', unique = false, useable = false, shouldClose = true, combinable = nil, description = 'Fictional gameplay lab supplies.' },
    cocaine_unprocessed          = { name = 'cocaine_unprocessed', label = 'Unprocessed Cocaine', weight = 100, type = 'item', image = 'cocaine_unprocessed.png', unique = false, useable = false, shouldClose = false, description = 'Unprocessed cocaine leaves' },
    heroin_unprocessed           = { name = 'heroin_unprocessed', label = 'Unprocessed Heroin', weight = 100, type = 'item', image = 'heroin_unprocessed.png', unique = false, useable = false, shouldClose = false, description = 'Unprocessed poppy resin' },
    crack_unprocessed            = { name = 'crack_unprocessed', label = 'Unprocessed Crack Base', weight = 100, type = 'item', image = 'crack_unprocessed.png', unique = false, useable = false, shouldClose = false, description = 'Raw crack precursor material' },
    fentanyl_unprocessed         = { name = 'fentanyl_unprocessed', label = 'Unprocessed Fentanyl', weight = 100, type = 'item', image = 'fentanyl_unprocessed.png', unique = false, useable = false, shouldClose = false, description = 'Raw fentanyl precursor material' },
    cannabis0                    = { name = 'cannabis0', label = 'Raw Cannabis', weight = 100, type = 'item', image = 'cannabis0.png', unique = false, useable = false, shouldClose = false, description = 'Fresh cannabis ready for processing' },
    mash                         = { name = 'mash', label = 'Mash', weight = 100, type = 'item', image = 'mash.png', unique = false, useable = false, shouldClose = false, description = 'Fermented mash for distilling' },
    processed_cocaine            = { name = 'processed_cocaine', label = 'Processed Cocaine', weight = 100, type = 'item', image = 'processed_cocaine.png', unique = false, useable = false, shouldClose = false, description = 'Processed cocaine ready for packaging' },
    heroin_processed             = { name = 'heroin_processed', label = 'Processed Heroin', weight = 100, type = 'item', image = 'heroin_processed.png', unique = false, useable = false, shouldClose = true, combinable = nil, description = 'Fictional gameplay item.' },
    marijuana                    = { name = 'marijuana', label = 'Marijuana', weight = 10, type = 'item', image = 'marijuana.png', unique = true, useable = false, shouldClose = false, description = 'Metadata-driven cannabis strain' },
    hh_wax                       = { name = 'hh_wax', label = 'Cannabis Wax', weight = 100, type = 'item', image = 'marijuana.png', unique = true, useable = false, shouldClose = true, description = 'Legacy alias for HH cannabis wax' },
    lsd                          = { name = 'lsd', label = 'Processed LSD', weight = 2000, type = 'item', image = 'lsd.png', unique = false, useable = false, shouldClose = true, combinable = nil, description = 'Fictional gameplay item.' },
    moonshine                    = { name = 'moonshine', label = 'Moonshine', weight = 4000, type = 'item', image = 'moonshine.png', unique = false, useable = false, shouldClose = false, description = 'Strong homemade liquor' },
    heroine_brick                = { name = 'heroine_brick', label = 'Heroin Brick', weight = 3000, type = 'item', image = 'heroine_brick.png', unique = true, useable = false, shouldClose = true, description = 'Compressed heroin brick' },

    -- Seed And Weed
    weed_seeds                   = { name = 'weed_seeds', label = 'Weed Seeds', weight = 10, type = 'item', image = 'weed_seeds.png', unique = false, useable = true, shouldClose = true, description = 'Seeds for qb-weed growing' },
    fertilizer                   = { name = 'fertilizer', label = 'Fertilizer', weight = 100, type = 'item', image = 'fertilizer.png', unique = false, useable = false, shouldClose = false, description = 'Nutrient-rich fertilizer for plants' },
    empty_weed_bag               = { name = 'empty_weed_bag', label = 'Empty Weed Bag', weight = 1, type = 'item', image = 'weed_baggy_empty.png', unique = false, useable = true, shouldClose = true, description = 'A small empty bag' },
    weed_nutrition               = { name = 'weed_nutrition', label = 'Plant Fertilizer', weight = 2000, type = 'item', image = 'weed_nutrition.png', unique = false, useable = true, shouldClose = true, description = 'Plant nutrition' },

    -- HH Weed Grow Anywhere - strain seeds and harvest items
    weed_ogkush_seed            = { name = 'weed_ogkush_seed', label = 'OG Kush Seed', weight = 10, type = 'item', image = 'weed_ogkush_seed.png', unique = false, useable = true, shouldClose = true, description = 'A seed for growing OG Kush' },
    weed_amnesia_seed           = { name = 'weed_amnesia_seed', label = 'Amnesia Seed', weight = 10, type = 'item', image = 'weed_amnesia_seed.png', unique = false, useable = true, shouldClose = true, description = 'A seed for growing Amnesia' },
    weed_skunk_seed             = { name = 'weed_skunk_seed', label = 'Skunk Seed', weight = 10, type = 'item', image = 'weed_skunk_seed.png', unique = false, useable = true, shouldClose = true, description = 'A seed for growing Skunk' },
    weed_ak47_seed              = { name = 'weed_ak47_seed', label = 'AK47 Seed', weight = 10, type = 'item', image = 'weed_ak47_seed.png', unique = false, useable = true, shouldClose = true, description = 'A seed for growing AK47' },
    weed_purplehaze_seed        = { name = 'weed_purplehaze_seed', label = 'Purple Haze Seed', weight = 10, type = 'item', image = 'weed_purplehaze_seed.png', unique = false, useable = true, shouldClose = true, description = 'A seed for growing Purple Haze' },
    weed_whitewidow_seed        = { name = 'weed_whitewidow_seed', label = 'White Widow Seed', weight = 10, type = 'item', image = 'weed_whitewidow_seed.png', unique = false, useable = true, shouldClose = true, description = 'A seed for growing White Widow' },

    weed_ogkush                 = { name = 'weed_ogkush', label = 'OG Kush', weight = 100, type = 'item', image = 'weed_ogkush.png', unique = false, useable = false, shouldClose = true, description = 'Harvested OG Kush' },
    weed_amnesia                = { name = 'weed_amnesia', label = 'Amnesia', weight = 100, type = 'item', image = 'weed_amnesia.png', unique = false, useable = false, shouldClose = true, description = 'Harvested Amnesia' },
    weed_skunk                  = { name = 'weed_skunk', label = 'Skunk', weight = 100, type = 'item', image = 'weed_skunk.png', unique = false, useable = false, shouldClose = true, description = 'Harvested Skunk' },
    weed_ak47                   = { name = 'weed_ak47', label = 'AK47', weight = 100, type = 'item', image = 'weed_ak47.png', unique = false, useable = false, shouldClose = true, description = 'Harvested AK47' },
    weed_purplehaze             = { name = 'weed_purplehaze', label = 'Purple Haze', weight = 100, type = 'item', image = 'weed_purplehaze.png', unique = false, useable = false, shouldClose = true, description = 'Harvested Purple Haze' },
    weed_whitewidow             = { name = 'weed_whitewidow', label = 'White Widow', weight = 100, type = 'item', image = 'weed_whitewidow.png', unique = false, useable = false, shouldClose = true, description = 'Harvested White Widow' },

    -- HH/qb-weed legacy dash aliases. HH normalizes these to no-dash metadata keys.
    ['weed_og-kush_seed']        = { name = 'weed_og-kush_seed', label = 'OG Kush Seed', weight = 10, type = 'item', image = 'weed_ogkush_seed.png', unique = false, useable = true, shouldClose = true, description = 'A seed for growing OG Kush' },
    ['weed_purple-haze_seed']    = { name = 'weed_purple-haze_seed', label = 'Purple Haze Seed', weight = 10, type = 'item', image = 'weed_purplehaze_seed.png', unique = false, useable = true, shouldClose = true, description = 'A seed for growing Purple Haze' },
    ['weed_white-widow_seed']    = { name = 'weed_white-widow_seed', label = 'White Widow Seed', weight = 10, type = 'item', image = 'weed_whitewidow_seed.png', unique = false, useable = true, shouldClose = true, description = 'A seed for growing White Widow' },
    ['weed_og-kush']             = { name = 'weed_og-kush', label = 'OG Kush', weight = 100, type = 'item', image = 'weed_ogkush.png', unique = false, useable = false, shouldClose = true, description = 'Harvested OG Kush' },
    ['weed_purple-haze']         = { name = 'weed_purple-haze', label = 'Purple Haze', weight = 100, type = 'item', image = 'weed_purplehaze.png', unique = false, useable = false, shouldClose = true, description = 'Harvested Purple Haze' },
    ['weed_white-widow']         = { name = 'weed_white-widow', label = 'White Widow', weight = 100, type = 'item', image = 'weed_whitewidow.png', unique = false, useable = false, shouldClose = true, description = 'Harvested White Widow' },

    -- HH/qb-weed named hybrid pollination items - required so hybrid harvests can add seeds/flower
    -- These are static qb-core entries for named crosses generated by qb-weed. Do not remove unless hybrid pollination is disabled.
    weed_amnesiakush_seed         = { name = 'weed_amnesiakush_seed', label = 'Amnesia Kush Seed', weight = 10, type = 'item', image = 'weed_amnesia_seed.png', unique = false, useable = true, shouldClose = true, description = 'Hybrid cannabis seed: Amnesia Kush' },
    weed_amnesiakush              = { name = 'weed_amnesiakush', label = 'Amnesia Kush 1oz', weight = 280, type = 'item', image = 'weed_amnesia.png', unique = false, useable = false, shouldClose = true, description = 'Harvested hybrid flower: Amnesia Kush' },
    weed_ogskunk_seed             = { name = 'weed_ogskunk_seed', label = 'OG Skunk Seed', weight = 10, type = 'item', image = 'weed_skunk_seed.png', unique = false, useable = true, shouldClose = true, description = 'Hybrid cannabis seed: OG Skunk' },
    weed_ogskunk                  = { name = 'weed_ogskunk', label = 'OG Skunk 1oz', weight = 280, type = 'item', image = 'weed_skunk.png', unique = false, useable = false, shouldClose = true, description = 'Harvested hybrid flower: OG Skunk' },
    weed_akogkush_seed            = { name = 'weed_akogkush_seed', label = 'AK-OG Kush Seed', weight = 10, type = 'item', image = 'weed_ak47_seed.png', unique = false, useable = true, shouldClose = true, description = 'Hybrid cannabis seed: AK-OG Kush' },
    weed_akogkush                 = { name = 'weed_akogkush', label = 'AK-OG Kush 1oz', weight = 280, type = 'item', image = 'weed_ak47.png', unique = false, useable = false, shouldClose = true, description = 'Harvested hybrid flower: AK-OG Kush' },
    weed_purpleogkush_seed        = { name = 'weed_purpleogkush_seed', label = 'Purple OG Kush Seed', weight = 10, type = 'item', image = 'weed_purplehaze_seed.png', unique = false, useable = true, shouldClose = true, description = 'Hybrid cannabis seed: Purple OG Kush' },
    weed_purpleogkush             = { name = 'weed_purpleogkush', label = 'Purple OG Kush 1oz', weight = 280, type = 'item', image = 'weed_purplehaze.png', unique = false, useable = false, shouldClose = true, description = 'Harvested hybrid flower: Purple OG Kush' },
    weed_whiteog_seed             = { name = 'weed_whiteog_seed', label = 'White OG Seed', weight = 10, type = 'item', image = 'weed_whitewidow_seed.png', unique = false, useable = true, shouldClose = true, description = 'Hybrid cannabis seed: White OG' },
    weed_whiteog                  = { name = 'weed_whiteog', label = 'White OG 1oz', weight = 280, type = 'item', image = 'weed_whitewidow.png', unique = false, useable = false, shouldClose = true, description = 'Harvested hybrid flower: White OG' },
    weed_russianog_seed           = { name = 'weed_russianog_seed', label = 'Russian OG Seed', weight = 10, type = 'item', image = 'weed_whitewidow_seed.png', unique = false, useable = true, shouldClose = true, description = 'Hybrid cannabis seed: Russian OG' },
    weed_russianog                = { name = 'weed_russianog', label = 'Russian OG 1oz', weight = 280, type = 'item', image = 'weed_whitewidow.png', unique = false, useable = false, shouldClose = true, description = 'Harvested hybrid flower: Russian OG' },
    weed_whiteskunkog_seed        = { name = 'weed_whiteskunkog_seed', label = 'White Skunk OG Seed', weight = 10, type = 'item', image = 'weed_whitewidow_seed.png', unique = false, useable = true, shouldClose = true, description = 'Hybrid cannabis seed: White Skunk OG' },
    weed_whiteskunkog             = { name = 'weed_whiteskunkog', label = 'White Skunk OG 1oz', weight = 280, type = 'item', image = 'weed_whitewidow.png', unique = false, useable = false, shouldClose = true, description = 'Harvested hybrid flower: White Skunk OG' },
    weed_whiteamnesiakush_seed    = { name = 'weed_whiteamnesiakush_seed', label = 'White Amnesia Kush Seed', weight = 10, type = 'item', image = 'weed_whitewidow_seed.png', unique = false, useable = true, shouldClose = true, description = 'Hybrid cannabis seed: White Amnesia Kush' },
    weed_whiteamnesiakush         = { name = 'weed_whiteamnesiakush', label = 'White Amnesia Kush 1oz', weight = 280, type = 'item', image = 'weed_whitewidow.png', unique = false, useable = false, shouldClose = true, description = 'Harvested hybrid flower: White Amnesia Kush' },
    weed_purplewidowog_seed       = { name = 'weed_purplewidowog_seed', label = 'Purple Widow OG Seed', weight = 10, type = 'item', image = 'weed_purplehaze_seed.png', unique = false, useable = true, shouldClose = true, description = 'Hybrid cannabis seed: Purple Widow OG' },
    weed_purplewidowog            = { name = 'weed_purplewidowog', label = 'Purple Widow OG 1oz', weight = 280, type = 'item', image = 'weed_purplehaze.png', unique = false, useable = false, shouldClose = true, description = 'Harvested hybrid flower: Purple Widow OG' },
    weed_ogskunk47_seed           = { name = 'weed_ogskunk47_seed', label = 'OG Skunk 47 Seed', weight = 10, type = 'item', image = 'weed_skunk_seed.png', unique = false, useable = true, shouldClose = true, description = 'Hybrid cannabis seed: OG Skunk 47' },
    weed_ogskunk47                = { name = 'weed_ogskunk47', label = 'OG Skunk 47 1oz', weight = 280, type = 'item', image = 'weed_skunk.png', unique = false, useable = false, shouldClose = true, description = 'Harvested hybrid flower: OG Skunk 47' },
    weed_amnesiaakog_seed         = { name = 'weed_amnesiaakog_seed', label = 'Amnesia AK OG Seed', weight = 10, type = 'item', image = 'weed_amnesia_seed.png', unique = false, useable = true, shouldClose = true, description = 'Hybrid cannabis seed: Amnesia AK OG' },
    weed_amnesiaakog              = { name = 'weed_amnesiaakog', label = 'Amnesia AK OG 1oz', weight = 280, type = 'item', image = 'weed_amnesia.png', unique = false, useable = false, shouldClose = true, description = 'Harvested hybrid flower: Amnesia AK OG' },
    weed_purpleakog_seed          = { name = 'weed_purpleakog_seed', label = 'Purple AK OG Seed', weight = 10, type = 'item', image = 'weed_purplehaze_seed.png', unique = false, useable = true, shouldClose = true, description = 'Hybrid cannabis seed: Purple AK OG' },
    weed_purpleakog               = { name = 'weed_purpleakog', label = 'Purple AK OG 1oz', weight = 280, type = 'item', image = 'weed_purplehaze.png', unique = false, useable = false, shouldClose = true, description = 'Harvested hybrid flower: Purple AK OG' },
    weed_amnesiaskunkkush_seed    = { name = 'weed_amnesiaskunkkush_seed', label = 'Amnesia Skunk Kush Seed', weight = 10, type = 'item', image = 'weed_amnesia_seed.png', unique = false, useable = true, shouldClose = true, description = 'Hybrid cannabis seed: Amnesia Skunk Kush' },
    weed_amnesiaskunkkush         = { name = 'weed_amnesiaskunkkush', label = 'Amnesia Skunk Kush 1oz', weight = 280, type = 'item', image = 'weed_amnesia.png', unique = false, useable = false, shouldClose = true, description = 'Harvested hybrid flower: Amnesia Skunk Kush' },
    weed_purpleogskunk_seed       = { name = 'weed_purpleogskunk_seed', label = 'Purple OG Skunk Seed', weight = 10, type = 'item', image = 'weed_purplehaze_seed.png', unique = false, useable = true, shouldClose = true, description = 'Hybrid cannabis seed: Purple OG Skunk' },
    weed_purpleogskunk            = { name = 'weed_purpleogskunk', label = 'Purple OG Skunk 1oz', weight = 280, type = 'item', image = 'weed_purplehaze.png', unique = false, useable = false, shouldClose = true, description = 'Harvested hybrid flower: Purple OG Skunk' },
    weed_purpleamnesiakush_seed   = { name = 'weed_purpleamnesiakush_seed', label = 'Purple Amnesia Kush Seed', weight = 10, type = 'item', image = 'weed_purplehaze_seed.png', unique = false, useable = true, shouldClose = true, description = 'Hybrid cannabis seed: Purple Amnesia Kush' },
    weed_purpleamnesiakush        = { name = 'weed_purpleamnesiakush', label = 'Purple Amnesia Kush 1oz', weight = 280, type = 'item', image = 'weed_purplehaze.png', unique = false, useable = false, shouldClose = true, description = 'Harvested hybrid flower: Purple Amnesia Kush' },
    weed_amnesiaskunk_seed        = { name = 'weed_amnesiaskunk_seed', label = 'Amnesia Skunk Seed', weight = 10, type = 'item', image = 'weed_amnesia_seed.png', unique = false, useable = true, shouldClose = true, description = 'Hybrid cannabis seed: Amnesia Skunk' },
    weed_amnesiaskunk             = { name = 'weed_amnesiaskunk', label = 'Amnesia Skunk 1oz', weight = 280, type = 'item', image = 'weed_amnesia.png', unique = false, useable = false, shouldClose = true, description = 'Harvested hybrid flower: Amnesia Skunk' },
    weed_amnesiaak47_seed         = { name = 'weed_amnesiaak47_seed', label = 'Amnesia AK-47 Seed', weight = 10, type = 'item', image = 'weed_amnesia_seed.png', unique = false, useable = true, shouldClose = true, description = 'Hybrid cannabis seed: Amnesia AK-47' },
    weed_amnesiaak47              = { name = 'weed_amnesiaak47', label = 'Amnesia AK-47 1oz', weight = 280, type = 'item', image = 'weed_amnesia.png', unique = false, useable = false, shouldClose = true, description = 'Harvested hybrid flower: Amnesia AK-47' },
    weed_purpleamnesia_seed       = { name = 'weed_purpleamnesia_seed', label = 'Purple Amnesia Seed', weight = 10, type = 'item', image = 'weed_purplehaze_seed.png', unique = false, useable = true, shouldClose = true, description = 'Hybrid cannabis seed: Purple Amnesia' },
    weed_purpleamnesia            = { name = 'weed_purpleamnesia', label = 'Purple Amnesia 1oz', weight = 280, type = 'item', image = 'weed_purplehaze.png', unique = false, useable = false, shouldClose = true, description = 'Harvested hybrid flower: Purple Amnesia' },
    weed_whiteamnesia_seed        = { name = 'weed_whiteamnesia_seed', label = 'White Amnesia Seed', weight = 10, type = 'item', image = 'weed_whitewidow_seed.png', unique = false, useable = true, shouldClose = true, description = 'Hybrid cannabis seed: White Amnesia' },
    weed_whiteamnesia             = { name = 'weed_whiteamnesia', label = 'White Amnesia 1oz', weight = 280, type = 'item', image = 'weed_whitewidow.png', unique = false, useable = false, shouldClose = true, description = 'Harvested hybrid flower: White Amnesia' },
    weed_whiteamnesiaog_seed      = { name = 'weed_whiteamnesiaog_seed', label = 'White Amnesia OG Seed', weight = 10, type = 'item', image = 'weed_whitewidow_seed.png', unique = false, useable = true, shouldClose = true, description = 'Hybrid cannabis seed: White Amnesia OG' },
    weed_whiteamnesiaog           = { name = 'weed_whiteamnesiaog', label = 'White Amnesia OG 1oz', weight = 280, type = 'item', image = 'weed_whitewidow.png', unique = false, useable = false, shouldClose = true, description = 'Harvested hybrid flower: White Amnesia OG' },
    weed_amnesiarussian_seed      = { name = 'weed_amnesiarussian_seed', label = 'Amnesia Russian Seed', weight = 10, type = 'item', image = 'weed_whitewidow_seed.png', unique = false, useable = true, shouldClose = true, description = 'Hybrid cannabis seed: Amnesia Russian' },
    weed_amnesiarussian           = { name = 'weed_amnesiarussian', label = 'Amnesia Russian 1oz', weight = 280, type = 'item', image = 'weed_whitewidow.png', unique = false, useable = false, shouldClose = true, description = 'Harvested hybrid flower: Amnesia Russian' },
    weed_purplewidowamnesia_seed  = { name = 'weed_purplewidowamnesia_seed', label = 'Purple Widow Amnesia Seed', weight = 10, type = 'item', image = 'weed_purplehaze_seed.png', unique = false, useable = true, shouldClose = true, description = 'Hybrid cannabis seed: Purple Widow Amnesia' },
    weed_purplewidowamnesia       = { name = 'weed_purplewidowamnesia', label = 'Purple Widow Amnesia 1oz', weight = 280, type = 'item', image = 'weed_purplehaze.png', unique = false, useable = false, shouldClose = true, description = 'Harvested hybrid flower: Purple Widow Amnesia' },
    weed_amnesiaogskunk_seed      = { name = 'weed_amnesiaogskunk_seed', label = 'Amnesia OG Skunk Seed', weight = 10, type = 'item', image = 'weed_amnesia_seed.png', unique = false, useable = true, shouldClose = true, description = 'Hybrid cannabis seed: Amnesia OG Skunk' },
    weed_amnesiaogskunk           = { name = 'weed_amnesiaogskunk', label = 'Amnesia OG Skunk 1oz', weight = 280, type = 'item', image = 'weed_amnesia.png', unique = false, useable = false, shouldClose = true, description = 'Harvested hybrid flower: Amnesia OG Skunk' },
    weed_amnesiaskunk47_seed      = { name = 'weed_amnesiaskunk47_seed', label = 'Amnesia Skunk 47 Seed', weight = 10, type = 'item', image = 'weed_amnesia_seed.png', unique = false, useable = true, shouldClose = true, description = 'Hybrid cannabis seed: Amnesia Skunk 47' },
    weed_amnesiaskunk47           = { name = 'weed_amnesiaskunk47', label = 'Amnesia Skunk 47 1oz', weight = 280, type = 'item', image = 'weed_amnesia.png', unique = false, useable = false, shouldClose = true, description = 'Harvested hybrid flower: Amnesia Skunk 47' },
    weed_purpleamnesia47_seed     = { name = 'weed_purpleamnesia47_seed', label = 'Purple Amnesia 47 Seed', weight = 10, type = 'item', image = 'weed_purplehaze_seed.png', unique = false, useable = true, shouldClose = true, description = 'Hybrid cannabis seed: Purple Amnesia 47' },
    weed_purpleamnesia47          = { name = 'weed_purpleamnesia47', label = 'Purple Amnesia 47 1oz', weight = 280, type = 'item', image = 'weed_purplehaze.png', unique = false, useable = false, shouldClose = true, description = 'Harvested hybrid flower: Purple Amnesia 47' },
    weed_purpleamnesiaskunk_seed  = { name = 'weed_purpleamnesiaskunk_seed', label = 'Purple Amnesia Skunk Seed', weight = 10, type = 'item', image = 'weed_purplehaze_seed.png', unique = false, useable = true, shouldClose = true, description = 'Hybrid cannabis seed: Purple Amnesia Skunk' },
    weed_purpleamnesiaskunk       = { name = 'weed_purpleamnesiaskunk', label = 'Purple Amnesia Skunk 1oz', weight = 280, type = 'item', image = 'weed_purplehaze.png', unique = false, useable = false, shouldClose = true, description = 'Harvested hybrid flower: Purple Amnesia Skunk' },
    weed_skunk47_seed             = { name = 'weed_skunk47_seed', label = 'Skunk 47 Seed', weight = 10, type = 'item', image = 'weed_skunk_seed.png', unique = false, useable = true, shouldClose = true, description = 'Hybrid cannabis seed: Skunk 47' },
    weed_skunk47                  = { name = 'weed_skunk47', label = 'Skunk 47 1oz', weight = 280, type = 'item', image = 'weed_skunk.png', unique = false, useable = false, shouldClose = true, description = 'Harvested hybrid flower: Skunk 47' },
    weed_purpleskunk_seed         = { name = 'weed_purpleskunk_seed', label = 'Purple Skunk Seed', weight = 10, type = 'item', image = 'weed_purplehaze_seed.png', unique = false, useable = true, shouldClose = true, description = 'Hybrid cannabis seed: Purple Skunk' },
    weed_purpleskunk              = { name = 'weed_purpleskunk', label = 'Purple Skunk 1oz', weight = 280, type = 'item', image = 'weed_purplehaze.png', unique = false, useable = false, shouldClose = true, description = 'Harvested hybrid flower: Purple Skunk' },
    weed_whiteskunk_seed          = { name = 'weed_whiteskunk_seed', label = 'White Skunk Seed', weight = 10, type = 'item', image = 'weed_whitewidow_seed.png', unique = false, useable = true, shouldClose = true, description = 'Hybrid cannabis seed: White Skunk' },
    weed_whiteskunk               = { name = 'weed_whiteskunk', label = 'White Skunk 1oz', weight = 280, type = 'item', image = 'weed_whitewidow.png', unique = false, useable = false, shouldClose = true, description = 'Harvested hybrid flower: White Skunk' },
    weed_russianskunk_seed        = { name = 'weed_russianskunk_seed', label = 'Russian Skunk Seed', weight = 10, type = 'item', image = 'weed_whitewidow_seed.png', unique = false, useable = true, shouldClose = true, description = 'Hybrid cannabis seed: Russian Skunk' },
    weed_russianskunk             = { name = 'weed_russianskunk', label = 'Russian Skunk 1oz', weight = 280, type = 'item', image = 'weed_whitewidow.png', unique = false, useable = false, shouldClose = true, description = 'Harvested hybrid flower: Russian Skunk' },
    weed_purplewidowskunk_seed    = { name = 'weed_purplewidowskunk_seed', label = 'Purple Widow Skunk Seed', weight = 10, type = 'item', image = 'weed_purplehaze_seed.png', unique = false, useable = true, shouldClose = true, description = 'Hybrid cannabis seed: Purple Widow Skunk' },
    weed_purplewidowskunk         = { name = 'weed_purplewidowskunk', label = 'Purple Widow Skunk 1oz', weight = 280, type = 'item', image = 'weed_purplehaze.png', unique = false, useable = false, shouldClose = true, description = 'Harvested hybrid flower: Purple Widow Skunk' },
    weed_skunkakog_seed           = { name = 'weed_skunkakog_seed', label = 'Skunk AK OG Seed', weight = 10, type = 'item', image = 'weed_skunk_seed.png', unique = false, useable = true, shouldClose = true, description = 'Hybrid cannabis seed: Skunk AK OG' },
    weed_skunkakog                = { name = 'weed_skunkakog', label = 'Skunk AK OG 1oz', weight = 280, type = 'item', image = 'weed_skunk.png', unique = false, useable = false, shouldClose = true, description = 'Harvested hybrid flower: Skunk AK OG' },
    weed_purpleskunk47_seed       = { name = 'weed_purpleskunk47_seed', label = 'Purple Skunk 47 Seed', weight = 10, type = 'item', image = 'weed_purplehaze_seed.png', unique = false, useable = true, shouldClose = true, description = 'Hybrid cannabis seed: Purple Skunk 47' },
    weed_purpleskunk47            = { name = 'weed_purpleskunk47', label = 'Purple Skunk 47 1oz', weight = 280, type = 'item', image = 'weed_purplehaze.png', unique = false, useable = false, shouldClose = true, description = 'Harvested hybrid flower: Purple Skunk 47' },
    weed_purpleak47_seed          = { name = 'weed_purpleak47_seed', label = 'Purple AK-47 Seed', weight = 10, type = 'item', image = 'weed_purplehaze_seed.png', unique = false, useable = true, shouldClose = true, description = 'Hybrid cannabis seed: Purple AK-47' },
    weed_purpleak47               = { name = 'weed_purpleak47', label = 'Purple AK-47 1oz', weight = 280, type = 'item', image = 'weed_purplehaze.png', unique = false, useable = false, shouldClose = true, description = 'Harvested hybrid flower: Purple AK-47' },
    weed_whiterussian_seed        = { name = 'weed_whiterussian_seed', label = 'White Russian Seed', weight = 10, type = 'item', image = 'weed_whitewidow_seed.png', unique = false, useable = true, shouldClose = true, description = 'Hybrid cannabis seed: White Russian' },
    weed_whiterussian             = { name = 'weed_whiterussian', label = 'White Russian 1oz', weight = 280, type = 'item', image = 'weed_whitewidow.png', unique = false, useable = false, shouldClose = true, description = 'Harvested hybrid flower: White Russian' },
    weed_whiteakog_seed           = { name = 'weed_whiteakog_seed', label = 'White AK OG Seed', weight = 10, type = 'item', image = 'weed_whitewidow_seed.png', unique = false, useable = true, shouldClose = true, description = 'Hybrid cannabis seed: White AK OG' },
    weed_whiteakog                = { name = 'weed_whiteakog', label = 'White AK OG 1oz', weight = 280, type = 'item', image = 'weed_whitewidow.png', unique = false, useable = false, shouldClose = true, description = 'Harvested hybrid flower: White AK OG' },
    weed_whiteskunk47_seed        = { name = 'weed_whiteskunk47_seed', label = 'White Skunk 47 Seed', weight = 10, type = 'item', image = 'weed_whitewidow_seed.png', unique = false, useable = true, shouldClose = true, description = 'Hybrid cannabis seed: White Skunk 47' },
    weed_whiteskunk47             = { name = 'weed_whiteskunk47', label = 'White Skunk 47 1oz', weight = 280, type = 'item', image = 'weed_whitewidow.png', unique = false, useable = false, shouldClose = true, description = 'Harvested hybrid flower: White Skunk 47' },
    weed_whiteamnesia47_seed      = { name = 'weed_whiteamnesia47_seed', label = 'White Amnesia 47 Seed', weight = 10, type = 'item', image = 'weed_whitewidow_seed.png', unique = false, useable = true, shouldClose = true, description = 'Hybrid cannabis seed: White Amnesia 47' },
    weed_whiteamnesia47           = { name = 'weed_whiteamnesia47', label = 'White Amnesia 47 1oz', weight = 280, type = 'item', image = 'weed_whitewidow.png', unique = false, useable = false, shouldClose = true, description = 'Harvested hybrid flower: White Amnesia 47' },
    weed_purplerussian_seed       = { name = 'weed_purplerussian_seed', label = 'Purple Russian Seed', weight = 10, type = 'item', image = 'weed_purplehaze_seed.png', unique = false, useable = true, shouldClose = true, description = 'Hybrid cannabis seed: Purple Russian' },
    weed_purplerussian            = { name = 'weed_purplerussian', label = 'Purple Russian 1oz', weight = 280, type = 'item', image = 'weed_purplehaze.png', unique = false, useable = false, shouldClose = true, description = 'Harvested hybrid flower: Purple Russian' },
    weed_purplewidow_seed         = { name = 'weed_purplewidow_seed', label = 'Purple Widow Seed', weight = 10, type = 'item', image = 'weed_purplehaze_seed.png', unique = false, useable = true, shouldClose = true, description = 'Hybrid cannabis seed: Purple Widow' },
    weed_purplewidow              = { name = 'weed_purplewidow', label = 'Purple Widow 1oz', weight = 280, type = 'item', image = 'weed_purplehaze.png', unique = false, useable = false, shouldClose = true, description = 'Harvested hybrid flower: Purple Widow' },
    weed_purplewhiteog_seed       = { name = 'weed_purplewhiteog_seed', label = 'Purple White OG Seed', weight = 10, type = 'item', image = 'weed_purplehaze_seed.png', unique = false, useable = true, shouldClose = true, description = 'Hybrid cannabis seed: Purple White OG' },
    weed_purplewhiteog            = { name = 'weed_purplewhiteog', label = 'Purple White OG 1oz', weight = 280, type = 'item', image = 'weed_purplehaze.png', unique = false, useable = false, shouldClose = true, description = 'Harvested hybrid flower: Purple White OG' },
    weed_purplewhiteskunk_seed    = { name = 'weed_purplewhiteskunk_seed', label = 'Purple White Skunk Seed', weight = 10, type = 'item', image = 'weed_purplehaze_seed.png', unique = false, useable = true, shouldClose = true, description = 'Hybrid cannabis seed: Purple White Skunk' },
    weed_purplewhiteskunk         = { name = 'weed_purplewhiteskunk', label = 'Purple White Skunk 1oz', weight = 280, type = 'item', image = 'weed_purplehaze.png', unique = false, useable = false, shouldClose = true, description = 'Harvested hybrid flower: Purple White Skunk' },
    weed_purplewhiteamnesia_seed  = { name = 'weed_purplewhiteamnesia_seed', label = 'Purple White Amnesia Seed', weight = 10, type = 'item', image = 'weed_purplehaze_seed.png', unique = false, useable = true, shouldClose = true, description = 'Hybrid cannabis seed: Purple White Amnesia' },
    weed_purplewhiteamnesia       = { name = 'weed_purplewhiteamnesia', label = 'Purple White Amnesia 1oz', weight = 280, type = 'item', image = 'weed_purplehaze.png', unique = false, useable = false, shouldClose = true, description = 'Harvested hybrid flower: Purple White Amnesia' },
    weed_whiteamnesiaskunk_seed   = { name = 'weed_whiteamnesiaskunk_seed', label = 'White Amnesia Skunk Seed', weight = 10, type = 'item', image = 'weed_whitewidow_seed.png', unique = false, useable = true, shouldClose = true, description = 'Hybrid cannabis seed: White Amnesia Skunk' },
    weed_whiteamnesiaskunk        = { name = 'weed_whiteamnesiaskunk', label = 'White Amnesia Skunk 1oz', weight = 280, type = 'item', image = 'weed_whitewidow.png', unique = false, useable = false, shouldClose = true, description = 'Harvested hybrid flower: White Amnesia Skunk' },
    weed_whiterussianog_seed      = { name = 'weed_whiterussianog_seed', label = 'White Russian OG Seed', weight = 10, type = 'item', image = 'weed_whitewidow_seed.png', unique = false, useable = true, shouldClose = true, description = 'Hybrid cannabis seed: White Russian OG' },
    weed_whiterussianog           = { name = 'weed_whiterussianog', label = 'White Russian OG 1oz', weight = 280, type = 'item', image = 'weed_whitewidow.png', unique = false, useable = false, shouldClose = true, description = 'Harvested hybrid flower: White Russian OG' },
    weed_purplerussianog_seed     = { name = 'weed_purplerussianog_seed', label = 'Purple Russian OG Seed', weight = 10, type = 'item', image = 'weed_purplehaze_seed.png', unique = false, useable = true, shouldClose = true, description = 'Hybrid cannabis seed: Purple Russian OG' },
    weed_purplerussianog          = { name = 'weed_purplerussianog', label = 'Purple Russian OG 1oz', weight = 280, type = 'item', image = 'weed_purplehaze.png', unique = false, useable = false, shouldClose = true, description = 'Harvested hybrid flower: Purple Russian OG' },
    weed_purplewidowkush_seed     = { name = 'weed_purplewidowkush_seed', label = 'Purple Widow Kush Seed', weight = 10, type = 'item', image = 'weed_purplehaze_seed.png', unique = false, useable = true, shouldClose = true, description = 'Hybrid cannabis seed: Purple Widow Kush' },
    weed_purplewidowkush          = { name = 'weed_purplewidowkush', label = 'Purple Widow Kush 1oz', weight = 280, type = 'item', image = 'weed_purplehaze.png', unique = false, useable = false, shouldClose = true, description = 'Harvested hybrid flower: Purple Widow Kush' },
    weed_purpleogskunk47_seed     = { name = 'weed_purpleogskunk47_seed', label = 'Purple OG Skunk 47 Seed', weight = 10, type = 'item', image = 'weed_purplehaze_seed.png', unique = false, useable = true, shouldClose = true, description = 'Hybrid cannabis seed: Purple OG Skunk 47' },
    weed_purpleogskunk47          = { name = 'weed_purpleogskunk47', label = 'Purple OG Skunk 47 1oz', weight = 280, type = 'item', image = 'weed_purplehaze.png', unique = false, useable = false, shouldClose = true, description = 'Harvested hybrid flower: Purple OG Skunk 47' },

    -- Material
    plastic                      = { name = 'plastic', label = 'Plastic', weight = 1000, type = 'item', image = 'plastic.png', unique = false, useable = false, shouldClose = false, description = 'RECYCLE! - Greta Thunberg 2019' },
    metalscrap                   = { name = 'metalscrap', label = 'Metal Scrap', weight = 2000, type = 'item', image = 'metalscrap.png', unique = false, useable = false, shouldClose = false, description = 'You can probably make something nice out of this' },
    copper                       = { name = 'copper', label = 'Copper', weight = 2000, type = 'item', image = 'copper.png', unique = false, useable = false, shouldClose = false, description = 'Nice piece of metal that you can probably use for something' },
    aluminum                     = { name = 'aluminum', label = 'Aluminium', weight = 2000, type = 'item', image = 'aluminum.png', unique = false, useable = false, shouldClose = false, description = 'Nice piece of metal that you can probably use for something' },
    aluminumoxide                = { name = 'aluminumoxide', label = 'Aluminium Powder', weight = 1000, type = 'item', image = 'aluminumoxide.png', unique = false, useable = false, shouldClose = false, description = 'Some powder to mix with' },
    iron                         = { name = 'iron', label = 'Iron', weight = 2000, type = 'item', image = 'iron.png', unique = false, useable = false, shouldClose = false, description = 'Handy piece of metal that you can probably use for something' },
    ironoxide                    = { name = 'ironoxide', label = 'Iron Powder', weight = 1000, type = 'item', image = 'ironoxide.png', unique = false, useable = false, shouldClose = false, description = 'Some powder to mix with.' },
    steel                        = { name = 'steel', label = 'Steel', weight = 1000, type = 'item', image = 'steel.png', unique = false, useable = false, shouldClose = false, description = 'Nice piece of metal that you can probably use for something' },
    rubber                       = { name = 'rubber', label = 'Rubber', weight = 1000, type = 'item', image = 'rubber.png', unique = false, useable = false, shouldClose = false, description = 'Rubber, I believe you can make your own rubber ducky with it :D' },
    glass                        = { name = 'glass', label = 'Glass', weight = 1000, type = 'item', image = 'glass.png', unique = false, useable = false, shouldClose = false, description = 'It is very fragile, watch out' },

    -- Hallowed Hills Resources
    ruby_unprocessed             = { name = 'ruby_unprocessed', label = 'Unprocessed Ruby', weight = 100, type = 'item', image = 'ruby_unprocessed.png', unique = false, useable = false, shouldClose = false, description = 'Raw ruby ore' },
    uranium_unprocessed          = { name = 'uranium_unprocessed', label = 'Unprocessed Uranium', weight = 100, type = 'item', image = 'uranium_unprocessed.png', unique = false, useable = false, shouldClose = false, description = 'Raw uranium ore' },
    oil_unprocessed              = { name = 'oil_unprocessed', label = 'Unprocessed Oil', weight = 100, type = 'item', image = 'oil_unprocessed.png', unique = false, useable = false, shouldClose = false, description = 'Crude oil' },
    naturalgas_unprocessed       = { name = 'naturalgas_unprocessed', label = 'Unprocessed Natural Gas', weight = 100, type = 'item', image = 'naturalgas_unprocessed.png', unique = false, useable = false, shouldClose = false, description = 'Raw natural gas' },
    steel_unprocessed            = { name = 'steel_unprocessed', label = 'Unprocessed Steel', weight = 100, type = 'item', image = 'steel_unprocessed.png', unique = false, useable = false, shouldClose = false, description = 'Unrefined steel' },
    iron_ore                     = { name = 'iron_ore', label = 'Iron Ore', weight = 100, type = 'item', image = 'ironore.png', unique = false, useable = false, shouldClose = false, description = 'Raw iron ore' },
    unprocessed_diamond          = { name = 'unprocessed_diamond', label = 'Unprocessed Diamond', weight = 100, type = 'item', image = 'unprocessed_diamond.png', unique = false, useable = false, shouldClose = false, description = 'Uncut diamond' },
    coal_ore                     = { name = 'coal_ore', label = 'Coal Ore', weight = 100, type = 'item', image = 'coal_ore.png', unique = false, useable = false, shouldClose = false, description = 'Raw coal ore' },
    earth_unprocessed            = { name = 'earth_unprocessed', label = 'Unprocessed Earth', weight = 100, type = 'item', image = 'earth_unprocessed.png', unique = false, useable = false, shouldClose = false, description = 'Unrefined earth material' },
    sulfur                       = { name = 'sulfur', label = 'Sulfur', weight = 100, type = 'item', image = 'sulfur.png', unique = false, useable = false, shouldClose = false, description = 'Raw sulfur' },
    timber                       = { name = 'timber', label = 'Timber', weight = 100, type = 'item', image = 'timber.png', unique = false, useable = false, shouldClose = false, description = 'Freshly cut timber' },
    rubber_unprocessed           = { name = 'rubber_unprocessed', label = 'Unprocessed Rubber', weight = 100, type = 'item', image = 'rubber_unprocessed.png', unique = false, useable = false, shouldClose = false, description = 'Raw rubber' },
    empty_water_bottle           = { name = 'empty_water_bottle', label = 'Empty Water Bottle', weight = 100, type = 'item', image = 'empty_water_bottle.png', unique = false, useable = false, shouldClose = false, description = 'An empty plastic bottle' },

    -- Hallowed Hills Processed Materials
    oil_processed                = { name = 'oil_processed', label = 'Processed Oil', weight = 100, type = 'item', image = 'oil_processed.png', unique = false, useable = false, shouldClose = false, description = 'Refined oil' },
    naturalgas_processed         = { name = 'naturalgas_processed', label = 'Processed Natural Gas', weight = 100, type = 'item', image = 'naturalgas_processed.png', unique = false, useable = false, shouldClose = false, description = 'Refined natural gas' },
    steelp                       = { name = 'steelp', label = 'Processed Steel', weight = 100, type = 'item', image = 'steelp.png', unique = false, useable = false, shouldClose = false, description = 'Processed steel' },
    metal                        = { name = 'metal', label = 'Metal', weight = 100, type = 'item', image = 'metal.png', unique = false, useable = false, shouldClose = false, description = 'Refined metal' },
    nplate                       = { name = 'nplate', label = 'Metal Plate', weight = 100, type = 'item', image = 'nplate.png', unique = false, useable = false, shouldClose = false, description = 'Pressed metal plate' },
    coal                         = { name = 'coal', label = 'Processed Coal', weight = 100, type = 'item', image = 'coal.png', unique = false, useable = false, shouldClose = false, description = 'Processed coal' },
    pbdiamond                    = { name = 'pbdiamond', label = 'Processed Blood Diamond', weight = 100, type = 'item', image = 'pbdiamond.png', unique = false, useable = false, shouldClose = false, description = 'Processed blood diamond' },
    rubyc                        = { name = 'rubyc', label = 'Processed Ruby', weight = 100, type = 'item', image = 'rubyc.png', unique = false, useable = false, shouldClose = false, description = 'Processed ruby' },
    uranium                      = { name = 'uranium', label = 'Processed Uranium', weight = 100, type = 'item', image = 'uranium.png', unique = false, useable = false, shouldClose = false, description = 'Processed uranium' },
    earthp                       = { name = 'earthp', label = 'Processed Earth', weight = 100, type = 'item', image = 'earthp.png', unique = false, useable = false, shouldClose = false, description = 'Processed earth' },
    cloth                        = { name = 'cloth', label = 'Cotton Cloth', weight = 100, type = 'item', image = 'cloth.png', unique = false, useable = false, shouldClose = false, description = 'Processed cotton cloth' },
    cotton                       = { name = 'cotton', label = 'Cotton', weight = 100, type = 'item', image = 'cloth.png', unique = false, useable = false, shouldClose = false, description = 'Raw cotton for crafting and textiles' },

    -- Tools
    lockpick                     = { name = 'lockpick', label = 'Lockpick', weight = 4000, type = 'item', image = 'lockpick.png', unique = false, useable = true, shouldClose = true, description = 'Very useful if you lose your keys a lot.. or if you want to use it for something else...' },
    advancedlockpick             = { name = 'advancedlockpick', label = 'Advanced Lockpick', weight = 5000, type = 'item', image = 'advancedlockpick.png', unique = false, useable = true, shouldClose = true, description = 'If you lose your keys a lot this is very useful... Also useful to open your beers' },
    blackout_capsule             = { name = 'blackout_capsule', label = 'Blackout Capsule', weight = 100, type = 'item', image = 'default.png', unique = false, useable = true, shouldClose = true, description = 'An unmarked capsule with odds you should not trust' },
    burglary_gloves              = { name = 'burglary_gloves', label = 'Burglary Gloves', weight = 500, type = 'item', image = 'default.png', unique = false, useable = false, shouldClose = true, description = 'Grip gloves that help keep burglary jobs quiet and clean' },
    duffle1                      = { name = 'duffle1', label = 'Basic Duffle Bag', weight = 500, type = 'item', image = 'duffle1.png', unique = false, useable = true, shouldClose = true, description = 'Equippable backpack tier 1 with 100kg carry capacity' },
    duffle2                      = { name = 'duffle2', label = 'Leather Duffle Bag', weight = 750, type = 'item', image = 'duffle2.png', unique = false, useable = true, shouldClose = true, description = 'Equippable backpack tier 2 with 105kg carry capacity' },
    duffle3                      = { name = 'duffle3', label = 'Reinforced Leather Duffle Bag', weight = 1000, type = 'item', image = 'duffle1.png', unique = false, useable = true, shouldClose = true, description = 'Equippable backpack tier 3 with 115kg carry capacity' },
    duffle4                      = { name = 'duffle4', label = 'Premium Leather Duffle Bag', weight = 1250, type = 'item', image = 'duffle2.png', unique = false, useable = true, shouldClose = true, description = 'Equippable backpack tier 4 with 120kg carry capacity' },
    duffle5                      = { name = 'duffle5', label = 'Mastercrafted Leather Duffle Bag', weight = 1500, type = 'item', image = 'duffle1.png', unique = false, useable = true, shouldClose = true, description = 'Equippable backpack tier 5 with 125kg carry capacity' },
    duffle6                      = { name = 'duffle6', label = 'Legendary Leather Duffle Bag', weight = 1750, type = 'item', image = 'duffle2.png', unique = false, useable = true, shouldClose = true, description = 'Equippable backpack tier 6 with 135kg carry capacity' },
    secure_backpack              = { name = 'secure_backpack', label = 'Secure Backpack', weight = 1500, type = 'item', image = 'duffle2.png', unique = true, useable = false, shouldClose = true, description = 'Legacy backpack item (unused)' },
    backpack_lock_fob            = { name = 'backpack_lock_fob', label = 'Backpack Lock Fob', weight = 100, type = 'item', image = 'lockpick.png', unique = true, useable = true, shouldClose = true, description = 'Use to lock/unlock your backpack while downed/dead' },
    electronickit                = { name = 'electronickit', label = 'Electronic Kit', weight = 1000, type = 'item', image = 'electronickit.png', unique = false, useable = true, shouldClose = true, description = 'If you\'ve always wanted to build a robot you can maybe start here. Maybe you\'ll be the new Elon Musk?' },
    gatecrack                    = { name = 'gatecrack', label = 'Gatecrack', weight = 1000, type = 'item', image = 'usb_device.png', unique = false, useable = false, shouldClose = true, description = 'Handy software to tear down some fences' },
    thermite                     = { name = 'thermite', label = 'Thermite', weight = 7000, type = 'item', image = 'thermite.png', unique = false, useable = true, shouldClose = true, description = 'Sometimes you\'d wish for everything to burn' },
    trojan_usb                   = { name = 'trojan_usb', label = 'Trojan USB', weight = 5000, type = 'item', image = 'usb_device.png', unique = false, useable = false, shouldClose = true, description = 'Handy software to shut down some systems' },
    screwdriverset               = { name = 'screwdriverset', label = 'Toolkit', weight = 1000, type = 'item', image = 'screwdriverset.png', unique = false, useable = false, shouldClose = false, description = 'Very useful to screw... screws...' },
    drill                        = { name = 'drill', label = 'Drill', weight = 20000, type = 'item', image = 'drill.png', unique = false, useable = false, shouldClose = false, description = 'The real deal...' },
    plasma_drill                 = { name = 'plasma_drill', label = 'Plasma Drill', weight = 15000, type = 'item', image = 'plasma_drill.png', unique = false, useable = true, shouldClose = true, description = 'High-tech plasma drill for breaking into vaults' },

    -- Vehicle Tools
    nitrous                      = { name = 'nitrous', label = 'Nitrous', weight = 1000, type = 'item', image = 'nitrous.png', unique = false, useable = false, shouldClose = true, description = 'Speed up, gas pedal! :D' },
    repairkit                    = { name = 'repairkit', label = 'Repairkit', weight = 4000, type = 'item', image = 'repairkit.png', unique = false, useable = true, shouldClose = true, description = 'A nice toolbox with stuff to repair your vehicle' },
    advancedrepairkit            = { name = 'advancedrepairkit', label = 'Advanced Repairkit', weight = 4000, type = 'item', image = 'advancedkit.png', unique = false, useable = true, shouldClose = true, description = 'A nice toolbox with stuff to repair your vehicle' },
    cleaningkit                  = { name = 'cleaningkit', label = 'Cleaning Kit', weight = 2000, type = 'item', image = 'cleaningkit.png', unique = false, useable = true, shouldClose = true, description = 'A microfiber cloth with some soap will let your car sparkle again!' },
    tunerlaptop                  = { name = 'tunerlaptop', label = 'Tunerchip', weight = 2000, type = 'item', image = 'tunerchip.png', unique = true, useable = true, shouldClose = true, description = 'With this tunerchip you can get your car on steroids... If you know what you\'re doing' },
    harness                      = { name = 'harness', label = 'Race Harness', weight = 1000, type = 'item', image = 'harness.png', unique = true, useable = false, shouldClose = true, description = 'Racing Harness so no matter what you stay in the car' },
    portable_lightbar            = { name = 'portable_lightbar', label = 'Portable Lightbar', weight = 1500, type = 'item', image = 'harness.png', unique = true, useable = true, shouldClose = true, description = 'Installable emergency lightbar for any vehicle (with siren).' },
    jerry_can                    = { name = 'jerry_can', label = 'Jerrycan 20L', weight = 5000, type = 'item', image = 'jerry_can.png', unique = false, useable = true, shouldClose = true, description = 'A can full of Fuel' },
    tirerepairkit                = { name = 'tirerepairkit', label = 'Tire Repair Kit', weight = 1000, type = 'item', image = 'tirerepairkit.png', unique = false, useable = true, shouldClose = true, description = 'A kit to repair your tires' },

    -- Mechanic Parts
    veh_toolbox                  = { name = 'veh_toolbox', label = 'Toolbox', weight = 10000, type = 'item', image = 'veh_toolbox.png', unique = false, useable = true, shouldClose = true, description = 'Check vehicle status' },
    veh_armor                    = { name = 'veh_armor', label = 'Armor', weight = 10000, type = 'item', image = 'veh_armor.png', unique = false, useable = true, shouldClose = true, description = 'Upgrade vehicle armor' },
    veh_brakes                   = { name = 'veh_brakes', label = 'Brakes', weight = 10000, type = 'item', image = 'veh_brakes.png', unique = false, useable = true, shouldClose = true, description = 'Upgrade vehicle brakes' },
    veh_engine                   = { name = 'veh_engine', label = 'Engine', weight = 10000, type = 'item', image = 'veh_engine.png', unique = false, useable = true, shouldClose = true, description = 'Upgrade vehicle engine' },
    veh_suspension               = { name = 'veh_suspension', label = 'Suspension', weight = 10000, type = 'item', image = 'veh_suspension.png', unique = false, useable = true, shouldClose = true, description = 'Upgrade vehicle suspension' },
    veh_transmission             = { name = 'veh_transmission', label = 'Transmission', weight = 10000, type = 'item', image = 'veh_transmission.png', unique = false, useable = true, shouldClose = true, description = 'Upgrade vehicle transmission' },
    veh_turbo                    = { name = 'veh_turbo', label = 'Turbo', weight = 10000, type = 'item', image = 'veh_turbo.png', unique = false, useable = true, shouldClose = true, description = 'Install vehicle turbo' },
    veh_interior                 = { name = 'veh_interior', label = 'Interior', weight = 10000, type = 'item', image = 'veh_interior.png', unique = false, useable = true, shouldClose = true, description = 'Upgrade vehicle interior' },
    veh_exterior                 = { name = 'veh_exterior', label = 'Exterior', weight = 10000, type = 'item', image = 'veh_exterior.png', unique = false, useable = true, shouldClose = true, description = 'Upgrade vehicle exterior' },
    veh_wheels                   = { name = 'veh_wheels', label = 'Wheels', weight = 10000, type = 'item', image = 'veh_wheels.png', unique = false, useable = true, shouldClose = true, description = 'Upgrade vehicle wheels' },
    veh_neons                    = { name = 'veh_neons', label = 'Neons', weight = 10000, type = 'item', image = 'veh_neons.png', unique = false, useable = true, shouldClose = true, description = 'Upgrade vehicle neons' },
    veh_xenons                   = { name = 'veh_xenons', label = 'Xenons', weight = 10000, type = 'item', image = 'veh_xenons.png', unique = false, useable = true, shouldClose = true, description = 'Upgrade vehicle xenons' },
    veh_tint                     = { name = 'veh_tint', label = 'Tints', weight = 10000, type = 'item', image = 'veh_tint.png', unique = false, useable = true, shouldClose = true, description = 'Install vehicle tint' },
    veh_plates                   = { name = 'veh_plates', label = 'Plates', weight = 10000, type = 'item', image = 'veh_plates.png', unique = false, useable = true, shouldClose = true, description = 'Install vehicle plates' },

    -- Medication
    firstaid                     = { name = 'firstaid', label = 'First Aid', weight = 2000, type = 'item', image = 'firstaid.png', unique = false, useable = true, shouldClose = true, description = 'You can use this First Aid kit to get people back on their feet' },
    bandage                      = { name = 'bandage', label = 'Bandage', weight = 1000, type = 'item', image = 'bandage.png', unique = false, useable = true, shouldClose = true, description = 'A bandage works every time' },
    narcan                       = { name = 'narcan', label = 'Narcan', weight = 500, type = 'item', image = 'default.png', unique = false, useable = true, shouldClose = true, description = 'Emergency naloxone used to bring overdosed patients back' },
    ifaks                        = { name = 'ifaks', label = 'ifaks', weight = 2000, type = 'item', image = 'ifaks.png', unique = false, useable = true, shouldClose = true, description = 'ifaks for healing and a complete stress remover.' },
    painkillers                  = { name = 'painkillers', label = 'Painkillers', weight = 1000, type = 'item', image = 'painkillers.png', unique = false, useable = true, shouldClose = true, description = 'For pain you can\'t stand anymore, take this pill that\'d make you feel great again' },
    walkstick                    = { name = 'walkstick', label = 'Walking Stick', weight = 1000, type = 'item', image = 'walkstick.png', unique = false, useable = true, shouldClose = true, description = 'Walking stick for ya\'ll grannies out there.. HAHA' },

    -- Communication
    phone                        = { name = 'phone', label = 'Phone', weight = 2000, type = 'item', image = 'phone.png', unique = true, useable = true, shouldClose = false, description = 'A customizable phone with app management capabilities' },
    iphone                       = { name = 'iphone', label = 'iPhone', weight = 1000, type = 'item', image = 'iphone.png', unique = false, useable = false, shouldClose = true, description = 'Very expensive phone' },
    samsungphone                 = { name = 'samsungphone', label = 'Samsung S10', weight = 1000, type = 'item', image = 'samsungphone.png', unique = false, useable = false, shouldClose = true, description = 'Very expensive phone' },
    laptop                       = { name = 'laptop', label = 'Laptop', weight = 5000, type = 'item', image = 'laptop.png', unique = false, useable = false, shouldClose = true, description = 'Expensive laptop' },
    carboosting_laptop           = { name = 'carboosting_laptop', label = 'Car Boosting Laptop', weight = 5000, type = 'item', image = 'laptop.png', unique = false, useable = false, shouldClose = true, description = 'Used to access boosting contracts and hacks' },
    tablet                       = { name = 'tablet', label = 'Tablet', weight = 3000, type = 'item', image = 'tablet.png', unique = false, useable = false, shouldClose = true, description = 'Expensive tablet' },
    fitbit                       = { name = 'fitbit', label = 'Fitbit', weight = 5000, type = 'item', image = 'fitbit.png', unique = true, useable = true, shouldClose = true, description = 'I like fitbit' },
    radioscanner                 = { name = 'radioscanner', label = 'Radio Scanner', weight = 1000, type = 'item', image = 'radioscanner.png', unique = false, useable = true, shouldClose = true, description = 'With this you can get some police alerts. Not 100% effective however' },
    pinger                       = { name = 'pinger', label = 'Pinger', weight = 1000, type = 'item', image = 'pinger.png', unique = false, useable = false, shouldClose = true, description = 'With a pinger and your phone you can send out your location' },
    cryptostick                  = { name = 'cryptostick', label = 'Crypto Stick', weight = 2000, type = 'item', image = 'cryptostick.png', unique = true, useable = true, shouldClose = true, description = 'Why would someone ever buy money that doesn\'t exist.. How many would it contain..?' },

    -- Theft and Jewelry
    rolex                        = { name = 'rolex', label = 'Golden Watch', weight = 2000, type = 'item', image = 'rolex.png', unique = false, useable = false, shouldClose = true, description = 'A golden watch seems like the jackpot to me!' },
    diamond_ring                 = { name = 'diamond_ring', label = 'Diamond Ring', weight = 4000, type = 'item', image = 'diamond_ring.png', unique = false, useable = false, shouldClose = true, description = 'A diamond ring seems like the jackpot to me!' },
    diamond                      = { name = 'diamond', label = 'Diamond', weight = 2000, type = 'item', image = 'diamond.png', unique = false, useable = false, shouldClose = true, description = 'A diamond seems like the jackpot to me!' },
    goldchain                    = { name = 'goldchain', label = 'Golden Chain', weight = 2000, type = 'item', image = 'goldchain.png', unique = false, useable = false, shouldClose = true, description = 'A golden chain seems like the jackpot to me!' },
    tenkgoldchain                = { name = 'tenkgoldchain', label = '10k Gold Chain', weight = 2000, type = 'item', image = '10kgoldchain.png', unique = false, useable = false, shouldClose = true, description = '10 carat golden chain' },
    hh_jewel_necklace            = { name = 'hh_jewel_necklace', label = 'Royal Necklace', weight = 2000, type = 'item', image = 'goldchain.png', unique = false, useable = false, shouldClose = true, description = 'Custom Vangelico necklace with high resale value' },
    hh_jewel_watch               = { name = 'hh_jewel_watch', label = 'Prismatic Watch', weight = 2000, type = 'item', image = 'rolex.png', unique = false, useable = false, shouldClose = true, description = 'Custom limited watch from Vangelico' },
    hh_jewel_bracelet            = { name = 'hh_jewel_bracelet', label = 'Crown Bracelet', weight = 2000, type = 'item', image = 'goldchain.png', unique = false, useable = false, shouldClose = true, description = 'Designer bracelet from a private collection' },
    hh_jewel_ring                = { name = 'hh_jewel_ring', label = 'Heirloom Ring', weight = 2000, type = 'item', image = 'diamond_ring.png', unique = false, useable = false, shouldClose = true, description = 'Custom heirloom ring stolen from Vangelico' },

    -- Money Items
    black_money                  = { name = 'black_money', label = 'Dirty Money', weight = 0, type = 'item', image = 'black_money.png', unique = false, useable = false, shouldClose = false, description = 'Dirty money that needs to be laundered' },
    

    -- Cops Tools
    armor                        = { name = 'armor', label = 'Armor', weight = 5000, type = 'item', image = 'armor.png', unique = false, useable = true, shouldClose = true, description = 'Some protection won\'t hurt... right?' },
    heavyarmor                   = { name = 'heavyarmor', label = 'Heavy Armor', weight = 5000, type = 'item', image = 'armor.png', unique = false, useable = true, shouldClose = true, description = 'Some protection won\'t hurt... right?' },
    handcuffs                    = { name = 'handcuffs', label = 'Handcuffs', weight = 1000, type = 'item', image = 'handcuffs.png', unique = false, useable = true, shouldClose = true, description = 'Comes in handy when people misbehave. Maybe it can be used for something else?' },
    police_stormram              = { name = 'police_stormram', label = 'Stormram', weight = 10000, type = 'item', image = 'police_stormram.png', unique = false, useable = true, shouldClose = true, description = 'A nice tool to break into doors' },
    empty_evidence_bag           = { name = 'empty_evidence_bag', label = 'Empty Evidence Bag', weight = 1000, type = 'item', image = 'evidence.png', unique = false, useable = false, shouldClose = false, description = 'Used a lot to keep DNA from blood, bullet shells and more' },
    filled_evidence_bag          = { name = 'filled_evidence_bag', label = 'Evidence Bag', weight = 2000, type = 'item', image = 'evidence.png', unique = true, useable = false, shouldClose = false, description = 'A filled evidence bag to see who committed the crime >:(' },

    -- Firework Tools
    firework1                    = { name = 'firework1', label = '2Brothers', weight = 1000, type = 'item', image = 'firework1.png', unique = false, useable = true, shouldClose = true, description = 'Fireworks' },
    firework2                    = { name = 'firework2', label = 'Poppelers', weight = 1000, type = 'item', image = 'firework2.png', unique = false, useable = true, shouldClose = true, description = 'Fireworks' },
    firework3                    = { name = 'firework3', label = 'WipeOut', weight = 1000, type = 'item', image = 'firework3.png', unique = false, useable = true, shouldClose = true, description = 'Fireworks' },
    firework4                    = { name = 'firework4', label = 'Weeping Willow', weight = 1000, type = 'item', image = 'firework4.png', unique = false, useable = true, shouldClose = true, description = 'Fireworks' },

    -- Sea Tools
    dendrogyra_coral             = { name = 'dendrogyra_coral', label = 'Dendrogyra', weight = 1000, type = 'item', image = 'dendrogyra_coral.png', unique = false, useable = false, shouldClose = true, description = 'Its also known as pillar coral' },
    antipatharia_coral           = { name = 'antipatharia_coral', label = 'Antipatharia', weight = 1000, type = 'item', image = 'antipatharia_coral.png', unique = false, useable = false, shouldClose = true, description = 'Its also known as black corals or thorn corals' },
    diving_gear                  = { name = 'diving_gear', label = 'Diving Gear', weight = 30000, type = 'item', image = 'diving_gear.png', unique = true, useable = true, shouldClose = true, description = 'An oxygen tank and a rebreather' },
    oxygentube                   = { name = 'oxygentube', label = 'Oxygen Tube', weight = 3000, type = 'item', image = 'diving_tube.png', unique = true, useable = true, shouldClose = true, description = 'An oxygen tube for diving gear' },
    diving_fill                  = { name = 'diving_fill', label = 'Diving Tube', weight = 3000, type = 'item', image = 'diving_tube.png', unique = true, useable = true, shouldClose = true, description = 'An oxygen tube and a rebreather' },

    -- Other Tools
    casinochips                  = { name = 'casinochips', label = 'Casino Chips', weight = 0, type = 'item', image = 'casinochips.png', unique = false, useable = false, shouldClose = false, description = 'Chips For Casino Gambling' },
    stickynote                   = { name = 'stickynote', label = 'Sticky note', weight = 1000, type = 'item', image = 'stickynote.png', unique = true, useable = false, shouldClose = false, description = 'Sometimes handy to remember something :)' },
    moneybag                     = { name = 'moneybag', label = 'Money Bag', weight = 5000, type = 'item', image = 'moneybag.png', unique = true, useable = true, shouldClose = true, description = 'A bag with cash' },
    parachute                    = { name = 'parachute', label = 'Parachute', weight = 30000, type = 'item', image = 'parachute.png', unique = true, useable = true, shouldClose = true, description = 'The sky is the limit! Woohoo!' },
    binoculars                   = { name = 'binoculars', label = 'Binoculars', weight = 2000, type = 'item', image = 'binoculars.png', unique = false, useable = true, shouldClose = true, description = 'Sneaky Breaky...' },
    lighter                      = { name = 'lighter', label = 'Lighter', weight = 1000, type = 'item', image = 'lighter.png', unique = false, useable = false, shouldClose = true, description = 'On new years eve a nice fire to stand next to' },
    certificate                  = { name = 'certificate', label = 'Certificate', weight = 1000, type = 'item', image = 'certificate.png', unique = false, useable = false, shouldClose = true, description = 'Certificate that proves you own certain stuff' },
    markedbills                  = { name = 'markedbills', label = 'Marked Money', weight = 1000, type = 'item', image = 'markedbills.png', unique = true, useable = false, shouldClose = true, description = 'Money?' },
    labkey                       = { name = 'labkey', label = 'Key', weight = 5000, type = 'item', image = 'labkey.png', unique = true, useable = true, shouldClose = true, description = 'Key for a lock...?' },
    printerdocument              = { name = 'printerdocument', label = 'Document', weight = 5000, type = 'item', image = 'printerdocument.png', unique = true, useable = true, shouldClose = true, description = 'A nice document' },
    newscam                      = { name = 'newscam', label = 'News Camera', weight = 1000, type = 'item', image = 'newscam.png', unique = true, useable = true, shouldClose = true, description = 'A camera for the news' },
    newsmic                      = { name = 'newsmic', label = 'News Microphone', weight = 1000, type = 'item', image = 'newsmic.png', unique = true, useable = true, shouldClose = true, description = 'A microphone for the news' },
    newsbmic                     = { name = 'newsbmic', label = 'Boom Microphone', weight = 1000, type = 'item', image = 'newsbmic.png', unique = true, useable = true, shouldClose = true, description = 'A Useable BoomMic' },

        -- Crafting table's
    item_bench = {name = 'item_bench', label = 'Workbench', weight = 10000, type = 'item', image = 'workbench.png', unique = true, useable = true, shouldClose = false, combinable = nil, description = 'A workbench to craft items.'},
    attachment_bench = {name = 'attachment_bench', label = 'Attachment Workbench', weight = 10000, type = 'item', image = 'attworkbench.png', unique = true, useable = true, shouldClose = false, combinable = nil, description = 'A workbench for crafting attachments.'},

    -- Meth Lab Ingredients and Products
    acetone = { name = 'acetone', label = 'Acetone', weight = 3000, type = 'item', image = 'acetone.png', unique = false, useable = false, shouldClose = true, combinable = nil, description = 'Used in meth production' },
    lithium = { name = 'lithium', label = 'Lithium', weight = 3000, type = 'item', image = 'lithium.png', unique = false, useable = false, shouldClose = true, combinable = nil, description = 'Used in meth production' },
    phosphoric_acid = { name = 'phosphoric_acid', label = 'Phosphoric Acid', weight = 3000, type = 'item', image = 'phosphoric-acid.png', unique = false, useable = false, shouldClose = true, combinable = nil, description = 'Used in meth production' },
    sudafed = { name = 'sudafed', label = 'Sudafed', weight = 3000, type = 'item', image = 'sudafed.png', unique = false, useable = false, shouldClose = true, combinable = nil, description = 'Cold medicine... or something more?' },
    cutting_agent = { name = 'cutting_agent', label = 'Cutting Agent', weight = 2500, type = 'item', image = 'default.png', unique = false, useable = false, shouldClose = true, combinable = nil, description = 'Powder additive used in illicit processing.' },
    pill_binding_agent = { name = 'pill_binding_agent', label = 'Pill Binding Agent', weight = 2500, type = 'item', image = 'pill_binding_agent.png', unique = false, useable = false, shouldClose = true, combinable = nil, description = 'Fictional gameplay supply used by Hallowed Hills processing.' },
    
    -- Creative Hybrid Brick Types

    -- Hallowed Hills Harvest Strains

    -- Hallowed Hills Mixed Strains (pre-brick)

    -- Hallowed Hills Rolled Joints (Solos + Pickle)

    -- Mushrooms
    mushrooms = { name = 'mushrooms', label = 'Mushrooms', weight = 100, type = 'item', image = 'mushrooms.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = 'Psychedelic mushrooms' },
    methlab = { name = 'methlab', label = 'Meth Lab Kit', weight = 10000, type = 'item', image = 'methlab.png', unique = false, useable = false, shouldClose = true, combinable = nil, description = 'Portable meth lab setup kit' },
    meth_baggy = { name = 'meth_baggy', label = 'oz baggie of meth', weight = 325, type = 'item', image = 'meth_baggy.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = 'Crystal clear.' },

    -- Missing items from hd_drug_lacing system
    tobacco_leaf = { name = 'tobacco_leaf', label = 'Tobacco Leaf', weight = 7000, type = 'item', image = 'tobacco_leaf.png', unique = false, useable = false, shouldClose = true, combinable = nil, description = 'Fresh tobacco leaf for cigar making' },
    processed_tobacco = { name = 'processed_tobacco', label = 'Processed Tobacco', weight = 6000, type = 'item', image = 'processed_tobacco.png', unique = false, useable = false, shouldClose = true, combinable = nil, description = 'Processed tobacco ready for cigar blanks' },
    cigar_wrap = { name = 'cigar_wrap', label = 'Cigar Wrap', weight = 5000, type = 'item', image = 'cigar_wrap.png', unique = false, useable = false, shouldClose = true, combinable = nil, description = 'Tobacco leaf wrap for cigars' },
    graded_cigar = { name = 'graded_cigar', label = 'Graded Cigar', weight = 5000, type = 'item', image = 'cigar_graded.png', unique = false, useable = false, shouldClose = true, combinable = nil, description = 'A high-quality graded cigar ready for use' },
    point_baggie = { name = 'point_baggie', label = 'Point Baggie', weight = 1000, type = 'item', image = 'point_baggie.png', unique = false, useable = false, shouldClose = true, combinable = nil, description = 'A small point baggie for drug combinations' },

    -- Laced Cigars and Joints
    laced_cigar_meth = { name = 'laced_cigar_meth', label = 'Meth Laced Cigar', weight = 375, type = 'item', image = 'laced_cigar_meth.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = 'A cigar laced with meth' },
    laced_cigar_coke = { name = 'laced_cigar_coke', label = 'Coke Laced Cigar', weight = 625, type = 'item', image = 'laced_cigar_coke.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = 'A cigar laced with cocaine' },
    laced_cigar_crack = { name = 'laced_cigar_crack', label = 'Crack Laced Cigar', weight = 210, type = 'item', image = 'laced_cigar_crack.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = 'A cigar laced with crack' },
    laced_cigar_xtc = { name = 'laced_cigar_xtc', label = 'XTC Laced Cigar', weight = 315, type = 'item', image = 'laced_cigar_xtc.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = 'A cigar laced with XTC' },
    laced_cigar_heroine = { name = 'laced_cigar_heroine', label = 'Heroin Laced Cigar', weight = 335, type = 'item', image = 'laced_cigar_heroine.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = 'A cigar laced with heroin' },
    laced_cigar_fentanyl = { name = 'laced_cigar_fentanyl', label = 'Fentanyl Laced Cigar', weight = 250, type = 'item', image = 'laced_cigar_fentanyl.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = 'A cigar laced with fentanyl' },
    laced_joint_meth = { name = 'laced_joint_meth', label = 'Meth Laced Joint', weight = 1500, type = 'item', image = 'laced_joint.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = 'A joint laced with meth' },
    laced_joint_coke = { name = 'laced_joint_coke', label = 'Coke Laced Joint', weight = 1500, type = 'item', image = 'laced_joint.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = 'A joint laced with cocaine' },
    laced_joint_crack = { name = 'laced_joint_crack', label = 'Crack Laced Joint', weight = 1500, type = 'item', image = 'laced_joint.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = 'A joint laced with crack' },
    laced_joint_xtc = { name = 'laced_joint_xtc', label = 'XTC Laced Joint', weight = 1500, type = 'item', image = 'laced_joint.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = 'A joint laced with XTC' },
    laced_joint_heroine = { name = 'laced_joint_heroine', label = 'Heroin Laced Joint', weight = 1500, type = 'item', image = 'laced_joint.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = 'A joint laced with heroin' },
    laced_joint_fentanyl = { name = 'laced_joint_fentanyl', label = 'Fentanyl Laced Joint', weight = 1500, type = 'item', image = 'laced_joint.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = 'A joint laced with fentanyl' },

    -- Heroin and Fentanyl Items
    heroine_baggy = { name = 'heroine_baggy', label = 'Heroin Baggie', weight = 290, type = 'item', image = 'heroine_baggy.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = 'A baggie of Heroin' },
    fentanyl_dose = { name = 'fentanyl_dose', label = 'Fentanyl Dose', weight = 220, type = 'item', image = 'fentanyl_dose.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = 'Fictional gameplay item.' },
    heroine_brick = { name = 'heroine_brick', label = 'Heroine ounce', weight = 2000, type = 'item', image = 'heroine_brick.png', unique = true, useable = false, shouldClose = true, combinable = nil, description = 'Compressed heroine brick' },
    fentanyl_brick = { name = 'fentanyl_brick', label = 'Fentanyl ounce', weight = 2000, type = 'item', image = 'fentanyl_brick.png', unique = true, useable = false, shouldClose = true, combinable = nil, description = 'Compressed fentanyl brick' },


    -- Weed Strains for lacing

    -- Additional meth and cocaine processing items
    muriatic_acid = { name = 'muriatic_acid', label = 'Muriatic Acid', weight = 1000, type = 'item', image = 'muriatic_acid.png', unique = false, useable = false, shouldClose = true, combinable = nil, description = 'Used in meth production' },
    empty_weed_bag = { name = 'empty_weed_bag', label = 'Empty Weed Bag', weight = 1, type = 'item', image = 'weed_baggy_empty.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = 'A small empty bag' },
    -- Gang Radio (roleplay communication device)
    gang_radio = { name = 'gang_radio', label = 'Gang Radio', weight = 1000, type = 'item', image = 'gang_radio.png', unique = false, useable = true, shouldClose = true, description = 'Use this radio to communicate with your gang members' },

    -- Pure Crafting Items
   
    

    -- Custom Black Market Items
    gang_radio      = { name = 'gang_radio', label = 'Gang Radio', weight = 1000, type = 'item', image = 'radio.png', unique = true, useable = true, description = 'Encrypted gang communication device' },
    radio           = { name = 'police_radio', label = 'Police Radio', weight = 1000, type = 'item', image = 'radio.png', unique = true, useable = true, description = 'Encrypted police communication device' },
    pistol_ammo     = { name = 'pistol_ammo', label = 'Pistol Ammo', weight = 200, type = 'item', image = 'pistol_ammo.png', unique = false, useable = false, description = 'Box of 9mm rounds' },
    rifle_ammo      = { name = 'rifle_ammo', label = 'Rifle Ammo', weight = 200, type = 'item', image = 'rifle_ammo.png', unique = false, useable = false, description = 'Box of 5.56mm rounds' },
    shotgun_ammo    = { name = 'shotgun_ammo', label = 'Shotgun Shells', weight = 200, type = 'item', image = 'shotgun_ammo.png', unique = false, useable = false, description = 'Box of 12-gauge shells' },
    meth_brick_70p  = { name = 'meth_brick_70p', label = '70% Pure ounce of meth', weight = 2000, type = 'item', image = 'meth_brick.png', unique = false, useable = false, description = 'High-quality compressed meth brick' },
    meth_brick_99   = { name = 'meth_brick_99', label = '99% Pure ounce of meth', weight = 2000, type = 'item', image = 'meth_brick.png', unique = false, useable = false, description = 'Ultra-pure compressed meth brick' },
    gemstone        = { name = 'gemstone', label = 'Gemstone', weight = 5000, type = 'item', image = 'gemstone.png', unique = true, useable = false, description = 'Rare precious gem' },
    diamond         = { name = 'diamond', label = 'Diamond', weight = 5000, type = 'item', image = 'diamond.png', unique = true, useable = false, description = 'Flawless diamond' },
    goldbar         = { name = 'goldbar', label = 'Gold Bar', weight = 7000, type = 'item', image = 'goldbar.png', unique = true, useable = false, description = 'Refined gold ingot' },
    rolex           = { name = 'rolex', label = 'Rolex Watch', weight = 3000, type = 'item', image = 'rolex.png', unique = true, useable = false, description = 'Prestige timepiece' },
    diamond_ring    = { name = 'diamond_ring', label = 'Diamond Ring', weight = 2000, type = 'item', image = 'diamond_ring.png', unique = true, useable = false, description = 'Exquisite jewelry' },
    acetone         = { name = 'acetone', label = 'Acetone', weight = 2000, type = 'item', image = 'acetone.png', unique = false, useable = false, description = 'Essential chemical' },
    sudafed         = { name = 'sudafed', label = 'Sudafed', weight = 2000, type = 'item', image = 'sudafed.png', unique = false, useable = false, description = 'Cold medicine used in meth production' },

    -- Half Bricks for Drug Lacing System
    meth_brick_35p      = { name = 'meth_brick_35p', label = '35%half ounce of crystal', weight = 2000, type = 'item', image = 'meth_brick.png', unique = false, useable = false, description = 'Half meth brick from processing' },
    coke_brick_half     = { name = 'coke_brick_half', label = 'Half ounce of columbian booger sugar', weight = 5000, type = 'item', image = 'coke_brick.png', unique = false, useable = false, description = 'Half cocaine brick from processing' },
    heroine_brick_half  = { name = 'heroine_brick_half', label = 'Half ounce of Heroine', weight = 2000, type = 'item', image = 'heroine_brick_half.png', unique = false, useable = false, description = 'Half heroine brick from processing' },
    fentanyl_brick_half = { name = 'fentanyl_brick_half', label = 'Half ounce of Fentanyl', weight = 2000, type = 'item', image = 'fentanyl_brick_half.png', unique = false, useable = false, description = 'Half fentanyl brick from processing' },


-- Vehicle registration

    ['vehicle_reg'] 				 	 = {['name'] = 'vehicle_reg', 						['label'] = 'Vehicle Registration', 				['weight'] = 0, 		['type'] = 'item', 		['image'] = 'vehicle_reg.png', 					['unique'] = true, 		['useable'] = true,  	['shouldClose'] = true,    ['combinable'] = nil,   ['description'] = 'Vehicle Registration'},

    ['vehicle_ins'] 				 	 = {['name'] = 'vehicle_ins', 						['label'] = 'Vehicle Insurance', 				['weight'] = 0, 		['type'] = 'item', 		['image'] = 'vehicle_ins.png', 					['unique'] = true, 		['useable'] = true,  	['shouldClose'] = true,    ['combinable'] = nil,   ['description'] = 'Vehicle Insurance'},


-- HH-ems Ambulance Job

 
	['medikit'] 			 		 = {['name'] = 'medikit', 						['label'] = 'Medikit', 				['weight'] = 2500, 		['type'] = 'item', 		['image'] = 'medikit.png', 			['unique'] = false, 	['useable'] = true, 	['shouldClose'] = true,	   ['combinable'] = true,   ['description'] = 'You can use this medikit to treat your patients'},
    ['medbag'] 			 		 = {['name'] = 'medbag', 						['label'] = 'Medical Bag', 				['weight'] = 2500, 		['type'] = 'item', 		['image'] = 'medbag.png', 			['unique'] = false, 	['useable'] = true, 	['shouldClose'] = true,	   ['combinable'] = nil,   ['description'] = 'A bag of medic tools'},
	['tweezers'] 			 		 = {['name'] = 'tweezers', 						['label'] = 'Tweezers', 				['weight'] = 50, 		['type'] = 'item', 		['image'] = 'tweezers.png', 			['unique'] = false, 	['useable'] = true, 	['shouldClose'] = true,	   ['combinable'] = nil,   ['description'] = 'For picking out bullets'},
	['suturekit'] 			 		 = {['name'] = 'suturekit', 						['label'] = 'Suture Kit', 				['weight'] = 60, 		['type'] = 'item', 		['image'] = 'suturekit.png', 			['unique'] = false, 	['useable'] = true, 	['shouldClose'] = true,	   ['combinable'] = nil,   ['description'] = 'For stitching your patients'},
	['icepack'] 			 		 = {['name'] = 'icepack', 						['label'] = 'Ice Pack', 				['weight'] = 110, 		['type'] = 'item', 		['image'] = 'icepack.png', 			['unique'] = false, 	['useable'] = true, 	['shouldClose'] = true,	   ['combinable'] = nil,   ['description'] = 'To help reduce swelling'},
	['burncream'] 			 		 = {['name'] = 'burncream', 						['label'] = 'Burn Cream', 				['weight'] = 125, 		['type'] = 'item', 		['image'] = 'burncream.png', 			['unique'] = false, 	['useable'] = true, 	['shouldClose'] = true,	   ['combinable'] = nil,   ['description'] = 'To help with burns'},
	['defib'] 			 		 = {['name'] = 'defib', 						['label'] = 'Defibrillator', 				['weight'] = 1120, 		['type'] = 'item', 		['image'] = 'defib.png', 			['unique'] = false, 	['useable'] = true, 	['shouldClose'] = true,	   ['combinable'] = nil,   ['description'] = 'Used to revive patients'},
	['sedative'] 			 		 = {['name'] = 'sedative', 						['label'] = 'Sedative', 				['weight'] = 20, 		['type'] = 'item', 		['image'] = 'sedative.png', 			['unique'] = false, 	['useable'] = true, 	['shouldClose'] = true,	   ['combinable'] = nil,   ['description'] = 'If needed, this will sedate patient'},
	['morphine30'] 			 		 = {['name'] = 'morphine30', 						['label'] = 'Morphine 30MG', 				['weight'] = 2, 		['type'] = 'item', 		['image'] = 'morphine30.png', 			['unique'] = false, 	['useable'] = true, 	['shouldClose'] = true,	   ['combinable'] = true,   ['description'] = 'A controlled substance to control pain'},
	['morphine15'] 			 		 = {['name'] = 'morphine15', 						['label'] = 'Morphine 15MG', 				['weight'] = 2, 		['type'] = 'item', 		['image'] = 'morphine15.png', 			['unique'] = false, 	['useable'] = true, 	['shouldClose'] = true,	   ['combinable'] = true,   ['description'] = 'A controlled substance to control pain'},
	['perc30'] 			 		 = {['name'] = 'perc30', 						['label'] = 'Percocet 30MG', 				['weight'] = 2, 		['type'] = 'item', 		['image'] = 'perc30.png', 			['unique'] = false, 	['useable'] = true, 	['shouldClose'] = true,	   ['combinable'] = true,   ['description'] = 'A controlled substance to control pain'},
	['perc10'] 			 		 = {['name'] = 'perc10', 						['label'] = 'Percocet 10MG', 				['weight'] = 2, 		['type'] = 'item', 		['image'] = 'perc10.png', 			['unique'] = false, 	['useable'] = true, 	['shouldClose'] = true,	   ['combinable'] = true,   ['description'] = 'A controlled substance to control pain'},
	['perc5'] 			 		 = {['name'] = 'perc5', 						['label'] = 'Percocet 5MG', 				['weight'] = 2, 		['type'] = 'item', 		['image'] = 'perc5.png', 			['unique'] = false, 	['useable'] = true, 	['shouldClose'] = true,	   ['combinable'] = true,   ['description'] = 'A controlled substance to control pain'},
	['vic10'] 			 		 = {['name'] = 'vic10', 						['label'] = 'Vicodin 10MG', 				['weight'] = 2, 		['type'] = 'item', 		['image'] = 'vic10.png', 			['unique'] = false, 	['useable'] = true, 	['shouldClose'] = true,	   ['combinable'] = true,   ['description'] = 'A controlled substance to control pain'},
	['vic5'] 			 		 = {['name'] = 'vic5', 						['label'] = 'Vicodin 5MG', 				['weight'] = 2, 		['type'] = 'item', 		['image'] = 'vic5.png', 			['unique'] = false, 	['useable'] = true, 	['shouldClose'] = true,	   ['combinable'] = true,   ['description'] = 'A controlled substance to control pain'},

    -- Breathalyzer and Drug Testing Items
    ['alcoholmeter'] = {['name'] = 'alcoholmeter', ['label'] = 'Breathalyzer', ['weight'] = 500, ['type'] = 'item', ['image'] = 'alcoholmeter.png', ['unique'] = true, ['useable'] = true, ['shouldClose'] = true, ['combinable'] = nil, ['description'] = 'Portable breathalyzer for detecting alcohol levels'},
    ['drugtestkit'] = {['name'] = 'drugtestkit', ['label'] = 'Drug Test Kit', ['weight'] = 300, ['type'] = 'item', ['image'] = 'drugtestkit.png', ['unique'] = true, ['useable'] = true, ['shouldClose'] = true, ['combinable'] = nil, ['description'] = 'Portable drug testing kit for detecting narcotics'},



    -- builder items
    ['pipes'] = { name = 'pipes', label = 'Pipes', weight = 2000, type = 'item', image = 'pipes.png', description = 'Construction pipes for sewer lines' },
    ['concrete'] = { name = 'concrete', label = 'Concrete', weight = 2000, type = 'item', image = 'concrete.png', description = 'Wet concrete mix for pouring' },
    ['wall_parts'] = { name = 'wall_parts', label = 'Wall Parts', weight = 2000, type = 'item', image = 'wall_parts.png', description = 'Pre-fabricated wall sections' },
    ['welding_kit'] = { name = 'welding_kit', label = 'Welding Kit', weight = 2000, type = 'item', image = 'welding_kit.png', description = 'Tools for metal welding' },


    -- Fishing Items
    fishing_rod                  = { name = 'fishing_rod', label = 'Fishing Rod', weight = 1000, type = 'item', image = 'FISHING_ROD.png', unique = false, useable = true, shouldClose = true, description = 'A fishing rod for catching fish' },
    fishing_bait                 = { name = 'fishing_bait', label = 'Fishing Bait', weight = 100, type = 'item', image = 'FISHING_BAIT.png', unique = false, useable = true, shouldClose = true, description = 'Bait used for fishing' },
    fishing_rope                 = { name = 'fishing_rope', label = 'Fishing Rope', weight = 500, type = 'item', image = 'FISHING_ROPE.png', unique = false, useable = true, shouldClose = true, description = 'Strong rope for fishing' },
    fishing_hook                 = { name = 'fishing_hook', label = 'Fishing Hook', weight = 100, type = 'item', image = 'FISHING_HOOK.png', unique = false, useable = true, shouldClose = true, description = 'Sharp hook for catching fish' },

    -- Fish Items
    snapper_fish                 = { name = 'snapper_fish', label = 'Snapper Fish', weight = 2000, type = 'item', image = 'snapper_fish.png', unique = false, useable = true, shouldClose = true, description = 'A fresh snapper fish' },
    catfish_fish                 = { name = 'catfish_fish', label = 'Catfish', weight = 3000, type = 'item', image = 'catfish_fish.png', unique = false, useable = true, shouldClose = true, description = 'A fresh catfish' },
    trout_fish                   = { name = 'trout_fish', label = 'Trout', weight = 1500, type = 'item', image = 'fish.png', unique = false, useable = true, shouldClose = true, description = 'A fresh trout fish' },
    tuna_fish                    = { name = 'tuna_fish', label = 'Tuna', weight = 5000, type = 'item', image = 'fish.png', unique = false, useable = true, shouldClose = true, description = 'A fresh tuna fish' },

--Treasure hunting


['unopenedchest'] 				 		 = {['name'] = 'unopenedchest', 			  	  		['label'] = 'Unopened Chest', 				['weight'] = 200, 		['type'] = 'item', 		['image'] = 'unopenedchest.png', 				['unique'] = false, 	['useable'] = true, 	['shouldClose'] = true,   ['combinable'] = nil,   ['description'] = ''},
['oldsilvercoin'] 				 		 = {['name'] = 'oldsilvercoin', 			  	  		['label'] = 'Old Silver Coin', 				['weight'] = 200, 		['type'] = 'item', 		['image'] = 'oldsilvercoin.png', 				['unique'] = false, 	['useable'] = false, 	['shouldClose'] = true,   ['combinable'] = nil,   ['description'] = ''},
['oldgoldcoin'] 				 		 = {['name'] = 'oldgoldcoin', 			  	  		['label'] = 'Old Gold Coin', 				['weight'] = 200, 		['type'] = 'item', 		['image'] = 'oldgoldcoin.png', 				['unique'] = false, 	['useable'] = false, 	['shouldClose'] = true,   ['combinable'] = nil,   ['description'] = ''},
['waterloggedbook'] 				 		 = {['name'] = 'waterloggedbook', 			  	  		['label'] = 'Water Logged Book', 				['weight'] = 200, 		['type'] = 'item', 		['image'] = 'waterloggedbook.png', 				['unique'] = false, 	['useable'] = false, 	['shouldClose'] = true,   ['combinable'] = nil,   ['description'] = ''},
['diving_gear'] 			     = {['name'] = 'diving_gear', 					['label'] = 'Diving Gear', 				['weight'] = 30000, 	['type'] = 'item', 		['image'] = 'diving_gear.png', 			['unique'] = true, 	    ['useable'] = true, 	['shouldClose'] = true,    ['combinable'] = nil,   ['description'] = 'An oxygen tank and a rebreather'},

--outfitbag

['outfit_bag'] = 	{label = 'Outfit Bag',		weight = 450,			stack = false,			description = 'Outfit bag you can use to quickly change clothing',
},

weap_bench                 = {name = 'weap_bench', label = 'Weapons Bench', weight = 100, type = 'item', image = 'pure_bench.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = 'A Weapons Bench'},
misc_bench                   = {name = 'misc_bench', label = 'Misc Bench', weight = 100, type = 'item', image = 'pure_bench.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = 'A Misc Bench'},

-- Blueprints
 blueprint_molotov            = {name = 'blueprint_molotov', label = 'Molotov Blueprint', weight = 100, type = 'item', image = 'pure_blueprint.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = 'Molotov Blueprint'},
 blueprint_grip               = {name = 'blueprint_grip', label = 'Grip Blueprint', weight = 100, type = 'item', image = 'pure_blueprint.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = 'Grip Blueprint'},
 blueprint_suppressor         = {name = 'blueprint_suppressor', label = 'Suppressor Blueprint', weight = 100, type = 'item', image = 'pure_blueprint.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = 'Suppressor Blueprint'},
 blueprint_extendedclip       = {name = 'blueprint_extendedclip', label = 'Extended Clip Blueprint', weight = 100, type = 'item', image = 'pure_blueprint.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = 'Extended Clip Blueprint'},
 blueprint_scope              = {name = 'blueprint_scope', label = 'Scope Blueprint', weight = 100, type = 'item', image = 'pure_blueprint.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = 'Scope Blueprint'},
 blueprint_specialcarbine     = {name = 'blueprint_specialcarbine', label = 'Special Carbine Blueprint', weight = 100, type = 'item', image = 'pure_blueprint.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = 'Special Carbine Blueprint'},
 blueprint_assaultrifle       = {name = 'blueprint_assaultrifle', label = 'Assault Rifle Blueprint', weight = 100, type = 'item', image = 'pure_blueprint.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = 'Assault Rifle Blueprint'},
 blueprint_advancedrifle      = {name = 'blueprint_advancedrifle', label = 'Advanced Rifle Blueprint', weight = 100, type = 'item', image = 'pure_blueprint.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = 'Advanced Rifle Blueprint'},
 blueprint_sawnoffshotgun     = {name = 'blueprint_sawnoffshotgun', label = 'Sawn Off Shotgun Blueprint', weight = 100, type = 'item', image = 'pure_blueprint.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = 'Sawn Off Shotgun Blueprint'},
 blueprint_machinepistol      = {name = 'blueprint_machinepistol', label = 'Machine Pistol Blueprint', weight = 100, type = 'item', image = 'pure_blueprint.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = 'Machien Pistol Blueprint'},
 blueprint_microsmg           = {name = 'blueprint_microsmg', label = 'Microsmg Blueprint', weight = 100, type = 'item', image = 'pure_blueprint.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = 'Microsmg Blueprint'},



 -- Converted Junk Items (33ml)
npds_junk_green_33 = {name = 'npds_junk_green_33', label = 'Junk Green', weight = 350, type = 'item', image = 'npds_junk_green_33.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = '33 ML Bounch around with some wings.'},

npds_junk_blue_33 = {name = 'npds_junk_blue_33', label = 'Junk Blue', weight = 350, type = 'item', image = 'npds_junk_blue_33.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = '33 ML Bounch around with some wings.'},

npds_junk_red_33 = {name = 'npds_junk_red_33', label = 'Junk Red', weight = 350, type = 'item', image = 'npds_junk_red_33.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = '33 ML Bounch around with some wings.'},

-- Converted Junk Items (50ml)
npds_junk_red_50 = {name = 'npds_junk_red_50', label = 'Junk Red', weight = 350, type = 'item', image = 'npds_junk_red_50.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = '50 ML Bounch around with some wings.'},

npds_junk_green_50 = {name = 'npds_junk_green_50', label = 'Junk Green', weight = 350, type = 'item', image = 'npds_junk_green_50.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = '50 ML Bounch around with some wings.'},

npds_junk_blue_50 = {name = 'npds_junk_blue_50', label = 'Junk Blue', weight = 350, type = 'item', image = 'npds_junk_blue_50.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = '50 ML Bounch around with some wings.'},

-- Converted Slime Items (Closed/Cap)
npds_slime_01_cap = {name = 'npds_slime_01_cap', label = 'Sweet Pickle Closed', weight = 350, type = 'item', image = 'npds_slime_01_cap.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = 'Hydrate and Energize with Run it Up'},

npds_slime_02_cap = {name = 'npds_slime_02_cap', label = 'Blue Waffles Closed', weight = 350, type = 'item', image = 'npds_slime_02_cap.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = 'Hydrate and Energize with Run it Up'},

npds_slime_03_cap = {name = 'npds_slime_03_cap', label = 'Nuke Puked Closed', weight = 350, type = 'item', image = 'npds_slime_03_cap.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = 'Hydrate and Energize with Run it Up'},

npds_slime_04_cap = {name = 'npds_slime_04_cap', label = 'Blue Meth Closed', weight = 350, type = 'item', image = 'npds_slime_04_cap.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = 'Slime Original Hydrate and Energize'},

npds_slime_05_cap = {name = 'npds_slime_05_cap', label = 'Pink Sloth Closed', weight = 350, type = 'item', image = 'npds_slime_05_cap.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = 'Slime Original Hydrate and Energize'},

-- Converted Slime Items (Open)
npds_slime_01 = {name = 'npds_slime_01', label = 'Sweet Pickle', weight = 350, type = 'item', image = 'npds_slime_01.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = 'Hydrate and Energize with Run it Up'},

npds_slime_02 = {name = 'npds_slime_02', label = 'Blue Waffles', weight = 350, type = 'item', image = 'npds_slime_02.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = 'Hydrate and Energize with Run it Up'},

npds_slime_03 = {name = 'npds_slime_03', label = 'Nuke Puked', weight = 350, type = 'item', image = 'npds_slime_03.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = 'Hydrate and Energize with Run it Up'},

npds_slime_04 = {name = 'npds_slime_04', label = 'Blue Meth', weight = 350, type = 'item', image = 'npds_slime_04.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = 'Hydrate and Energize with Run it Up'},

npds_slime_05 = {name = 'npds_slime_05', label = 'Pink Sloth', weight = 350, type = 'item', image = 'npds_slime_05.png', unique = false, useable = true, shouldClose = true, combinable = nil, description = 'Hydrate and Energize with Run it Up'},

--atmfraud

['clone_card'] = {['name'] = 'clone_card', ['label'] = 'Clone Card', ['weight'] = 5, ['type'] = 'item', ['image'] = 'clone_card.png', ['unique'] = false, ['useable'] = false, ['shouldClose'] = true, ['combinable'] = nil, ['description'] = ''},
['fuelcan'] = {['name'] = 'fuelcan', ['label'] = 'Fuel Can', ['weight'] = 10, ['type'] = 'item', ['image'] = 'fuelcan.png', ['unique'] = false, ['useable'] = true, ['shouldClose'] = true, ['combinable'] = nil, ['description'] = ''},
['generator'] = {['name'] = 'generator', ['label'] = 'Generator', ['weight'] = 10, ['type'] = 'item', ['image'] = 'generator.png', ['unique'] = false, ['useable'] = true, ['shouldClose'] = true, ['combinable'] = nil, ['description'] = ''},
['printer'] = {['name'] = 'printer', ['label'] = 'Printer', ['weight'] = 10, ['type'] = 'item', ['image'] = 'printer.png', ['unique'] = false, ['useable'] = true, ['shouldClose'] = true, ['combinable'] = nil, ['description'] = ''},
['laptop'] = {['name'] = 'laptop', ['label'] = 'Laptop', ['weight'] = 10, ['type'] = 'item', ['image'] = 'laptop.png', ['unique'] = false, ['useable'] = true, ['shouldClose'] = true, ['combinable'] = nil, ['description'] = ''},
['carboosting_laptop'] = {['name'] = 'carboosting_laptop', ['label'] = 'Car Boosting Laptop', ['weight'] = 10, ['type'] = 'item', ['image'] = 'laptop.png', ['unique'] = false, ['useable'] = true, ['shouldClose'] = true, ['combinable'] = nil, ['description'] = 'Used to access boosting contracts and hacks'},


--badges

    ['bcso_badge'] = {['name'] = 'bcso_badge', ['label'] = 'BCSO Badge', ['weight'] = 10, ['type'] = 'item', ['image'] = 'BCSO.png', ['unique'] = false, ['useable'] = true, ['shouldClose'] = true, ['combinable'] = nil, ['description'] = 'BCSO Badge'},
    ['doa_badge'] = {['name'] = 'doa_badge', ['label'] = 'DOA Badge', ['weight'] = 10, ['type'] = 'item', ['image'] = 'DOA.png', ['unique'] = false, ['useable'] = true, ['shouldClose'] = true, ['combinable'] = nil, ['description'] = 'DOA Badge'},
    ['lspd_badge'] = {['name'] = 'lspd_badge', ['label'] = 'LSPD Badge', ['weight'] = 10, ['type'] = 'item', ['image'] = 'LSPD.png', ['unique'] = false, ['useable'] = true, ['shouldClose'] = true, ['combinable'] = nil, ['description'] = 'LSPD Badge'},
    ['sapr_badge'] = {['name'] = 'sapr_badge', ['label'] = 'SAPR Badge', ['weight'] = 10, ['type'] = 'item', ['image'] = 'SAPR.png', ['unique'] = false, ['useable'] = true, ['shouldClose'] = true, ['combinable'] = nil, ['description'] = 'SAPR Badge'},
    ['sasp_badge'] = {['name'] = 'sasp_badge', ['label'] = 'SASP Badge', ['weight'] = 10, ['type'] = 'item', ['image'] = 'SASP.png', ['unique'] = false, ['useable'] = true, ['shouldClose'] = true, ['combinable'] = nil, ['description'] = 'SASP Badge'},

--usb

usb_lockpick = { 
    name = 'usb_lockpick', 
    label = 'Lockpick', 
    weight = 1, 
    type = 'item', 
    image = 'usb_lockpick.png',
    unique = false, 
    useable = true, 
    shouldClose = true, 
    combinable = nil
},


usb_blue = { 
    name = 'usb_blue', 
    label = 'Usb Blue', 
    weight = 1, 
    type = 'item', 
    image = 'usb_blue.png',
    unique = false, 
    useable = true, 
    shouldClose = true, 
    combinable = nil
},


usb_green = { 
    name = 'usb_green', 
    label = 'Usb Green', 
    weight = 1, 
    type = 'item', 
    image = 'usb_green.png',
    unique = false, 
    useable = true, 
    shouldClose = true, 
    combinable = nil
},


usb_pink = { 
    name = 'usb_pink', 
    label = 'USB Pink', 
    weight = 1, 
    type = 'item', 
    image = 'usb_pink.png',
    unique = false, 
    useable = true, 
    shouldClose = true, 
    combinable = nil
},


usb_purple = { 
    name = 'usb_purple', 
    label = 'USB Purple', 
    weight = 1, 
    type = 'item', 
    image = 'usb_purple.png',
    unique = false, 
    useable = true, 
    shouldClose = true, 
    combinable = nil
},


usb_red = { 
    name = 'usb_red', 
    label = 'USB Red', 
    weight = 1, 
    type = 'item', 
    image = 'usb_red.png',
    unique = false, 
    useable = true, 
    shouldClose = true, 
    combinable = nil
},


usb_yellow = {
    name = 'usb_yellow',
    label = 'USB Yellow',
    weight = 1,
    type = 'item',
    image = 'usb_yellow.png',
    unique = false,
    useable = true,
    shouldClose = true,
    combinable = nil
},

animal_tracker = {
    name = 'animal_tracker',
    label = 'Animal Tracker',
    weight = 200,
    type = 'item',
    image = 'animal_tracker.png',
    unique = false,
    useable = true,
    shouldClose = true,
    combinable = nil,
    description = ''
},
campfire = {
    name = 'campfire',
    label = 'Campfire',
    weight = 200,
    type = 'item',
    image = 'campfire.png',
    unique = false,
    useable = true,
    shouldClose = true,
    combinable = nil,
    description = ''
},
huntingbait = {
    name = 'huntingbait',
    label = 'Hunting Bait',
    weight = 200,
    type = 'item',
    image = 'huntingbait.png',
    unique = false,
    useable = true,
    shouldClose = true,
    combinable = nil,
    description = ''
},

cooked_meat = {
    name = 'cooked_meat',
    label = 'Cooked Meat',
    weight = 200,
    type = 'item',
    image = 'cooked_meat.png',
    unique = false,
    useable = false,
    shouldClose = false,
    combinable = nil,
    description = ''
},
raw_meat = {
    name = 'raw_meat',
    label = 'Raw Meat',
    weight = 200,
    type = 'item',
    image = 'raw_meat.png',
    unique = false,
    useable = false,
    shouldClose = false,
    combinable = nil,
    description = ''
},
skin_deer_ruined = {
    name = 'skin_deer_ruined',
    label = 'Tattered Deer Pelt',
    weight = 200,
    type = 'item',
    image = 'skin_deer_ruined.png',
    unique = false,
    useable = false,
    shouldClose = false,
    combinable = nil,
    description = ''
},
skin_deer_low = {
    name = 'skin_deer_low',
    label = 'Worn Deer Pelt',
    weight = 200,
    type = 'item',
    image = 'skin_deer_low.png',
    unique = false,
    useable = false,
    shouldClose = false,
    combinable = nil,
    description = ''
},
skin_deer_medium = {
    name = 'skin_deer_medium',
    label = 'Supple Deer Pelt',
    weight = 200,
    type = 'item',
    image = 'skin_deer_medium.png',
    unique = false,
    useable = false,
    shouldClose = false,
    combinable = nil,
    description = ''
},
skin_deer_good = {
    name = 'skin_deer_good',
    label = 'Prime Deer Pelt',
    weight = 200,
    type = 'item',
    image = 'skin_deer_good.png',
    unique = false,
    useable = false,
    shouldClose = false,
    combinable = nil,
    description = ''
},
skin_deer_perfect = {
    name = 'skin_deer_perfect',
    label = 'Flawless Deer Pelt',
    weight = 200,
    type = 'item',
    image = 'skin_deer_perfect.png',
    unique = false,
    useable = false,
    shouldClose = false,
    combinable = nil,
    description = ''
},
deer_horn = {
    name = 'deer_horn',
    label = 'Deer Horn',
    weight = 200,
    type = 'item',
    image = 'deer_horn.png',
    unique = false,
    useable = false,
    shouldClose = false,
    combinable = nil,
    description = ''
},

-- Hallowed Hills EMS/Police Pack Items
tourniquet = {
    name = 'tourniquet',
    label = 'Tourniquet',
    weight = 150,
    type = 'item',
    image = 'tourniquet.png',
    unique = false,
    useable = true,
    shouldClose = true,
    combinable = nil,
    description = 'Stops severe bleeding for a limited time.'
},
breaching_kit = {
    name = 'breaching_kit',
    label = 'Breaching Kit',
    weight = 1200,
    type = 'item',
    image = 'breachingkit.png',
    unique = false,
    useable = true,
    shouldClose = true,
    combinable = nil,
    description = 'Entry tools for forced access operations.'
},
traffic_cone = {
    name = 'traffic_cone',
    label = 'Traffic Cone',
    weight = 400,
    type = 'item',
    image = 'traffic_cone.png',
    unique = false,
    useable = true,
    shouldClose = false,
    combinable = nil,
    description = 'Deployable cone for traffic or checkpoints.'
},
road_barrier = {
    name = 'road_barrier',
    label = 'Road Barrier',
    weight = 1000,
    type = 'item',
    image = 'road_barrier.png',
    unique = false,
    useable = true,
    shouldClose = false,
    combinable = nil,
    description = 'Deployable road barrier for scene control.'
},
caution_tape = {
    name = 'caution_tape',
    label = 'Caution Tape',
    weight = 250,
    type = 'item',
    image = 'caution_tape.png',
    unique = false,
    useable = true,
    shouldClose = false,
    combinable = nil,
    description = 'Marks hazardous or restricted scenes.'
},
riot_shield = {
    name = 'riot_shield',
    label = 'Riot Shield',
    weight = 1800,
    type = 'item',
    image = 'riot_shield.png',
    unique = false,
    useable = true,
    shouldClose = true,
    combinable = nil,
    description = 'Defensive shield for police operations.'
},
["money_ink"] = {
    name = "money_ink",
    label = "Money Ink",
    weight = 100,
    type = "item",
    image = "money_ink.png",
    unique = false,
    useable = false,
    shouldClose = true,
    description = "Special ink used for printing counterfeit currency"
},

["money_paper"] = {
    name = "money_paper",
    label = "Money Paper",
    weight = 100,
    type = "item",
    image = "money_paper.png",
    unique = false,
    useable = false,
    shouldClose = true,
    description = "Specialized paper used for printing bills"
},

["money_template"] = {
    name = "money_template",
    label = "Money Template",
    weight = 100,
    type = "item",
    image = "money_template.png",
    unique = false,
    useable = false,
    shouldClose = true,
    description = "Template used to print counterfeit bills"
},

["printed_money_sheet"] = {
    name = "printed_money_sheet",
    label = "Printed Money Sheet",
    weight = 100,
    type = "item",
    image = "printed_money_sheet.png",
    unique = false,
    useable = false,
    shouldClose = true,
    description = "Freshly printed counterfeit sheets ready to be cut"
},
["evidence_bag"] = {
    name = "evidence_bag",
    label = "Evidence Bag",
    weight = 100,
    type = "item",
    image = "evidence_bag.png",
    unique = true,
    useable = true,
    shouldClose = true,
    description = "Collected crime scene evidence"
},
carbon = {
    name = 'carbon',
    label = 'Carbon',
    weight = 200,
    type = 'item',
    image = 'carbon.png',
    unique = false,
    useable = false,
    shouldClose = true,
    combinable = nil,
    description = 'Refined carbon material.'
},
copperore = {
    name = 'copperore',
    label = 'Copper Ore',
    weight = 400,
    type = 'item',
    image = 'copperore.png',
    unique = false,
    useable = false,
    shouldClose = true,
    combinable = nil,
    description = 'Raw copper ore.'
},
ironore = {
    name = 'ironore',
    label = 'Iron Ore',
    weight = 500,
    type = 'item',
    image = 'ironore.png',
    unique = false,
    useable = false,
    shouldClose = true,
    combinable = nil,
    description = 'Raw iron ore.'
},
silverore = {
    name = 'silverore',
    label = 'Silver Ore',
    weight = 450,
    type = 'item',
    image = 'silverore.png',
    unique = false,
    useable = false,
    shouldClose = true,
    combinable = nil,
    description = 'Raw silver ore.'
},
goldore = {
    name = 'goldore',
    label = 'Gold Ore',
    weight = 500,
    type = 'item',
    image = 'goldore.png',
    unique = false,
    useable = false,
    shouldClose = true,
    combinable = nil,
    description = 'Raw gold ore.'
},
silveringot = {
    name = 'silveringot',
    label = 'Silver Ingot',
    weight = 300,
    type = 'item',
    image = 'silveringot.png',
    unique = false,
    useable = false,
    shouldClose = true,
    combinable = nil,
    description = 'Smelted silver bar.'
},
goldingot = {
    name = 'goldingot',
    label = 'Gold Ingot',
    weight = 300,
    type = 'item',
    image = 'goldingot.png',
    unique = false,
    useable = false,
    shouldClose = true,
    combinable = nil,
    description = 'Smelted gold bar.'
},
uncut_ruby = {
    name = 'uncut_ruby',
    label = 'Uncut Ruby',
    weight = 80,
    type = 'item',
    image = 'uncut_ruby.png',
    unique = false,
    useable = false,
    shouldClose = true,
    combinable = nil,
    description = 'A rough ruby waiting to be cut.'
},
uncut_emerald = {
    name = 'uncut_emerald',
    label = 'Uncut Emerald',
    weight = 80,
    type = 'item',
    image = 'uncut_emerald.png',
    unique = false,
    useable = false,
    shouldClose = true,
    combinable = nil,
    description = 'A rough emerald waiting to be cut.'
},
uncut_sapphire = {
    name = 'uncut_sapphire',
    label = 'Uncut Sapphire',
    weight = 80,
    type = 'item',
    image = 'uncut_sapphire.png',
    unique = false,
    useable = false,
    shouldClose = true,
    combinable = nil,
    description = 'A rough sapphire waiting to be cut.'
},
uncut_diamond = {
    name = 'uncut_diamond',
    label = 'Uncut Diamond',
    weight = 90,
    type = 'item',
    image = 'uncut_diamond.png',
    unique = false,
    useable = false,
    shouldClose = true,
    combinable = nil,
    description = 'A rough diamond waiting to be cut.'
},
ruby = {
    name = 'ruby',
    label = 'Ruby',
    weight = 40,
    type = 'item',
    image = 'ruby.png',
    unique = false,
    useable = false,
    shouldClose = true,
    combinable = nil,
    description = 'A cut ruby gemstone.'
},
emerald = {
    name = 'emerald',
    label = 'Emerald',
    weight = 40,
    type = 'item',
    image = 'emerald.png',
    unique = false,
    useable = false,
    shouldClose = true,
    combinable = nil,
    description = 'A cut emerald gemstone.'
},
sapphire = {
    name = 'sapphire',
    label = 'Sapphire',
    weight = 40,
    type = 'item',
    image = 'sapphire.png',
    unique = false,
    useable = false,
    shouldClose = true,
    combinable = nil,
    description = 'A cut sapphire gemstone.'
},
silverchain = {
    name = 'silverchain',
    label = 'Silver Chain',
    weight = 120,
    type = 'item',
    image = 'silverchain.png',
    unique = false,
    useable = false,
    shouldClose = true,
    combinable = nil,
    description = 'A crafted silver chain.'
},
goldearring = {
    name = 'goldearring',
    label = 'Gold Earring',
    weight = 100,
    type = 'item',
    image = 'goldearring.png',
    unique = false,
    useable = false,
    shouldClose = true,
    combinable = nil,
    description = 'A crafted gold earring.'
},
silverearring = {
    name = 'silverearring',
    label = 'Silver Earring',
    weight = 100,
    type = 'item',
    image = 'silverearring.png',
    unique = false,
    useable = false,
    shouldClose = true,
    combinable = nil,
    description = 'A crafted silver earring.'
},
ruby_earring = {
    name = 'ruby_earring',
    label = 'Ruby Earring',
    weight = 110,
    type = 'item',
    image = 'ruby_earring.png',
    unique = false,
    useable = false,
    shouldClose = true,
    combinable = nil,
    description = 'Gold earring set with ruby.'
},
ruby_earring_silver = {
    name = 'ruby_earring_silver',
    label = 'Ruby Earring (Silver)',
    weight = 110,
    type = 'item',
    image = 'ruby_earring_silver.png',
    unique = false,
    useable = false,
    shouldClose = true,
    combinable = nil,
    description = 'Silver earring set with ruby.'
},
emerald_earring = {
    name = 'emerald_earring',
    label = 'Emerald Earring',
    weight = 110,
    type = 'item',
    image = 'emerald_earring.png',
    unique = false,
    useable = false,
    shouldClose = true,
    combinable = nil,
    description = 'Gold earring set with emerald.'
},
emerald_earring_silver = {
    name = 'emerald_earring_silver',
    label = 'Emerald Earring (Silver)',
    weight = 110,
    type = 'item',
    image = 'emerald_earring_silver.png',
    unique = false,
    useable = false,
    shouldClose = true,
    combinable = nil,
    description = 'Silver earring set with emerald.'
},
sapphire_earring = {
    name = 'sapphire_earring',
    label = 'Sapphire Earring',
    weight = 110,
    type = 'item',
    image = 'sapphire_earring.png',
    unique = false,
    useable = false,
    shouldClose = true,
    combinable = nil,
    description = 'Gold earring set with sapphire.'
},
sapphire_earring_silver = {
    name = 'sapphire_earring_silver',
    label = 'Sapphire Earring (Silver)',
    weight = 110,
    type = 'item',
    image = 'sapphire_earring_silver.png',
    unique = false,
    useable = false,
    shouldClose = true,
    combinable = nil,
    description = 'Silver earring set with sapphire.'
},
diamond_earring = {
    name = 'diamond_earring',
    label = 'Diamond Earring',
    weight = 110,
    type = 'item',
    image = 'diamond_earring.png',
    unique = false,
    useable = false,
    shouldClose = true,
    combinable = nil,
    description = 'Gold earring set with diamond.'
},
diamond_earring_silver = {
    name = 'diamond_earring_silver',
    label = 'Diamond Earring (Silver)',
    weight = 110,
    type = 'item',
    image = 'diamond_earring_silver.png',
    unique = false,
    useable = false,
    shouldClose = true,
    combinable = nil,
    description = 'Silver earring set with diamond.'
},
gold_ring = {
    name = 'gold_ring',
    label = 'Gold Ring',
    weight = 90,
    type = 'item',
    image = 'gold_ring.png',
    unique = false,
    useable = false,
    shouldClose = true,
    combinable = nil,
    description = 'A crafted gold ring.'
},
silver_ring = {
    name = 'silver_ring',
    label = 'Silver Ring',
    weight = 90,
    type = 'item',
    image = 'silver_ring.png',
    unique = false,
    useable = false,
    shouldClose = true,
    combinable = nil,
    description = 'A crafted silver ring.'
},
ruby_ring = {
    name = 'ruby_ring',
    label = 'Ruby Ring',
    weight = 95,
    type = 'item',
    image = 'ruby_ring.png',
    unique = false,
    useable = false,
    shouldClose = true,
    combinable = nil,
    description = 'Gold ring set with ruby.'
},
ruby_ring_silver = {
    name = 'ruby_ring_silver',
    label = 'Ruby Ring (Silver)',
    weight = 95,
    type = 'item',
    image = 'ruby_ring_silver.png',
    unique = false,
    useable = false,
    shouldClose = true,
    combinable = nil,
    description = 'Silver ring set with ruby.'
},
emerald_ring = {
    name = 'emerald_ring',
    label = 'Emerald Ring',
    weight = 95,
    type = 'item',
    image = 'emerald_ring.png',
    unique = false,
    useable = false,
    shouldClose = true,
    combinable = nil,
    description = 'Gold ring set with emerald.'
},
emerald_ring_silver = {
    name = 'emerald_ring_silver',
    label = 'Emerald Ring (Silver)',
    weight = 95,
    type = 'item',
    image = 'emerald_ring_silver.png',
    unique = false,
    useable = false,
    shouldClose = true,
    combinable = nil,
    description = 'Silver ring set with emerald.'
},
sapphire_ring = {
    name = 'sapphire_ring',
    label = 'Sapphire Ring',
    weight = 95,
    type = 'item',
    image = 'sapphire_ring.png',
    unique = false,
    useable = false,
    shouldClose = true,
    combinable = nil,
    description = 'Gold ring set with sapphire.'
},
sapphire_ring_silver = {
    name = 'sapphire_ring_silver',
    label = 'Sapphire Ring (Silver)',
    weight = 95,
    type = 'item',
    image = 'sapphire_ring_silver.png',
    unique = false,
    useable = false,
    shouldClose = true,
    combinable = nil,
    description = 'Silver ring set with sapphire.'
},
diamond_ring_silver = {
    name = 'diamond_ring_silver',
    label = 'Diamond Ring (Silver)',
    weight = 95,
    type = 'item',
    image = 'diamond_ring_silver.png',
    unique = false,
    useable = false,
    shouldClose = true,
    combinable = nil,
    description = 'Silver ring set with diamond.'
},
ruby_necklace = {
    name = 'ruby_necklace',
    label = 'Ruby Necklace',
    weight = 150,
    type = 'item',
    image = 'ruby_necklace.png',
    unique = false,
    useable = false,
    shouldClose = true,
    combinable = nil,
    description = 'Gold necklace set with ruby.'
},
ruby_necklace_silver = {
    name = 'ruby_necklace_silver',
    label = 'Ruby Necklace (Silver)',
    weight = 150,
    type = 'item',
    image = 'ruby_necklace_silver.png',
    unique = false,
    useable = false,
    shouldClose = true,
    combinable = nil,
    description = 'Silver necklace set with ruby.'
},
emerald_necklace = {
    name = 'emerald_necklace',
    label = 'Emerald Necklace',
    weight = 150,
    type = 'item',
    image = 'emerald_necklace.png',
    unique = false,
    useable = false,
    shouldClose = true,
    combinable = nil,
    description = 'Gold necklace set with emerald.'
},
emerald_necklace_silver = {
    name = 'emerald_necklace_silver',
    label = 'Emerald Necklace (Silver)',
    weight = 150,
    type = 'item',
    image = 'emerald_necklace_silver.png',
    unique = false,
    useable = false,
    shouldClose = true,
    combinable = nil,
    description = 'Silver necklace set with emerald.'
},
sapphire_necklace = {
    name = 'sapphire_necklace',
    label = 'Sapphire Necklace',
    weight = 150,
    type = 'item',
    image = 'sapphire_necklace.png',
    unique = false,
    useable = false,
    shouldClose = true,
    combinable = nil,
    description = 'Gold necklace set with sapphire.'
},
sapphire_necklace_silver = {
    name = 'sapphire_necklace_silver',
    label = 'Sapphire Necklace (Silver)',
    weight = 150,
    type = 'item',
    image = 'sapphire_necklace_silver.png',
    unique = false,
    useable = false,
    shouldClose = true,
    combinable = nil,
    description = 'Silver necklace set with sapphire.'
},
diamond_necklace = {
    name = 'diamond_necklace',
    label = 'Diamond Necklace',
    weight = 150,
    type = 'item',
    image = 'diamond_necklace.png',
    unique = false,
    useable = false,
    shouldClose = true,
    combinable = nil,
    description = 'Gold necklace set with diamond.'
},
diamond_necklace_silver = {
    name = 'diamond_necklace_silver',
    label = 'Diamond Necklace (Silver)',
    weight = 150,
    type = 'item',
    image = 'diamond_necklace_silver.png',
    unique = false,
    useable = false,
    shouldClose = true,
    combinable = nil,
    description = 'Silver necklace set with diamond.'
},
can = {
    name = 'can',
    label = 'Metal Can',
    weight = 50,
    type = 'item',
    image = 'can.png',
    unique = false,
    useable = false,
    shouldClose = true,
    combinable = nil,
    description = 'A discarded can.'
},
bottle = {
    name = 'bottle',
    label = 'Glass Bottle',
    weight = 50,
    type = 'item',
    image = 'bottle.png',
    unique = false,
    useable = false,
    shouldClose = true,
    combinable = nil,
    description = 'A discarded bottle.'
},
stone = {
    name = 'stone',
    label = 'Stone',
    weight = 200,
    type = 'item',
    image = 'stone.png',
    unique = false,
    useable = false,
    shouldClose = true,
    combinable = nil,
    description = 'A common rock.'
},
goldpan = {
    name = 'goldpan',
    label = 'Gold Pan',
    weight = 400,
    type = 'item',
    image = 'goldpan.png',
    unique = false,
    useable = false,
    shouldClose = true,
    combinable = nil,
    description = 'Tool for panning streams.'
},
pickaxe = {
    name = 'pickaxe',
    label = 'Pickaxe',
    weight = 900,
    type = 'item',
    image = 'pickaxe.png',
    unique = false,
    useable = false,
    shouldClose = true,
    combinable = nil,
    description = 'Tool used for mining rock.'
},
miningdrill = {
    name = 'miningdrill',
    label = 'Mining Drill',
    weight = 1400,
    type = 'item',
    image = 'miningdrill.png',
    unique = false,
    useable = false,
    shouldClose = true,
    combinable = nil,
    description = 'A heavy drill for tougher veins.'
},
mininglaser = {
    name = 'mininglaser',
    label = 'Mining Laser',
    weight = 1200,
    type = 'item',
    image = 'mininglaser.png',
    unique = false,
    useable = false,
    shouldClose = true,
    combinable = nil,
    description = 'High-end laser mining tool.'
},
drillbit = {
    name = 'drillbit',
    label = 'Drill Bit',
    weight = 120,
    type = 'item',
    image = 'drillbit.png',
    unique = false,
    useable = false,
    shouldClose = true,
    combinable = nil,
    description = 'Consumable replacement drill bit.'
},
skateboard = {
    name = 'skateboard',
    label = 'Skateboard',
    weight = 1500,
    type = 'item',
    image = 'skateboard.png',
    unique = false,
    useable = true,
    shouldClose = true,
    combinable = nil,
    description = 'A portable skateboard.'
},
gun_switch = {
    name = 'gun_switch',
    label = 'Gun Switch',
    weight = 100,
    type = 'item',
    image = 'Switch-for-Glock.png',
    unique = true,
    useable = true,
    shouldClose = true,
    combinable = nil,
    description = 'A configurable switch that converts supported pistols to automatic fire.'
},
selectfire_kit = {
    name = 'selectfire_kit',
    label = 'Select-Fire Kit',
    weight = 150,
    type = 'item',
    image = 'default.png',
    unique = false,
    useable = true,
    shouldClose = true,
    combinable = nil,
    description = 'Installs select-fire on compatible firearms.'
},
spraycan_orange = {
    name = 'spraycan_orange',
    label = 'Orange Spray Can',
    weight = 150,
    type = 'item',
    image = 'default.png',
    unique = false,
    useable = true,
    shouldClose = true,
    combinable = nil,
    description = 'Applies an orange skin style to configured weapons.'
},
spraycan_pink = {
    name = 'spraycan_pink',
    label = 'Pink Spray Can',
    weight = 150,
    type = 'item',
    image = 'default.png',
    unique = false,
    useable = true,
    shouldClose = true,
    combinable = nil,
    description = 'Applies a pink skin style to configured weapons.'
},
spraycan_remover = {
    name = 'spraycan_remover',
    label = 'Skin Remover',
    weight = 150,
    type = 'item',
    image = 'default.png',
    unique = false,
    useable = true,
    shouldClose = true,
    combinable = nil,
    description = 'Strips spray-applied weapon skins and restores default look.'
},


}
