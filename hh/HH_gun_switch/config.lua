Config = {}

Config.SwitchItemName = 'gun_switch'
Config.Debug = false

Config.Progress = {
    Duration = 8000,
    LabelInstall = 'Installing switch...',
    LabelRemove = 'Removing switch...',
}

Config.Animation = {
    Dict = 'anim@amb@clubhouse@tutorial@bkr_tut_ig3@',
    Clip = 'machinic_loop_mechandplayer',
    Flag = 49,
}

Config.LimitedUses = {
    Enabled = false,
    DefaultUses = 10,
    ConsumeOnToggle = 1,
    RemoveWhenDepleted = true,
}

Config.AutoRevert = {
    Enabled = true,
    CheckIntervalMs = 15000,
    -- Legacy behavior: if true, switched weapons auto-revert when the player
    -- does not carry a gun_switch item. Keep false when switch items are
    -- consumed on install and refunded on manual removal.
    RequireSwitchItem = false,
}

Config.SwitchableWeapons = {
    weapon_combatpistol = {
        switchedWeapon = 'weapon_appistol',
        label = 'Combat Pistol -> Automatic Glock',
    },
}

Config.SelectFire = {
    Enabled = true,
    -- Any of these items can install select-fire on supported firearms.
    ItemNames = {
        'selectfire_kit',
    },
    -- Legacy fallback if ItemNames is omitted.
    ItemName = 'selectfire_kit',
    -- true = all compatible firearm classes; false = WeaponName/Weapons only.
    AllowAllWeapons = true,
    -- Legacy single-weapon fallback when AllowAllWeapons is false.
    WeaponName = 'weapon_carbinerifle_mk2',
    -- Optional explicit whitelist (used when AllowAllWeapons is false).
    Weapons = {},
    SupportedAmmoTypes = {
        'AMMO_PISTOL',
        'AMMO_SMG',
        'AMMO_RIFLE',
        'AMMO_MG',
        'AMMO_SHOTGUN',
        'AMMO_SNIPER',
    },
    -- Weapons in this list are ignored by select-fire logic even if they
    -- match a supported ammo class. Keep AP Pistol full-auto for gun switch.
    ExemptWeapons = {
        'weapon_appistol',
    },
    -- Default mode after install. Valid values: 'semi' or 'auto'.
    DefaultMode = 'semi',
    -- Mode for compatible weapons with no receiver installed yet.
    UninstalledMode = 'semi',
    ToggleCommand = 'selectfire',
    RemoveCommand = 'selectfireremove',
    Progress = {
        Duration = 6000,
        LabelInstall = 'Installing select-fire kit...',
        LabelRemove = 'Removing select-fire receiver...',
    }
}

Config.ScopeOverride = {
    Enabled = true,
    WeaponName = 'weapon_marksmanrifle_mk2',
    -- Strip both the optics component and mk2 sights so the G28 stays unscoped.
    BlockedComponents = {
        `COMPONENT_AT_SCOPE_MEDIUM_MK2`,
        `COMPONENT_AT_SIGHTS`,
    },
    HideScopeHudWhileAiming = true,
}

Config.AimingDot = {
    Enabled = true,
    RequireWeapon = true,
    Dot = {
        width = 0.0014,
        height = 0.0024,
        r = 255,
        g = 255,
        b = 255,
        a = 220,
    },
    Outline = {
        enabled = true,
        width = 0.0032,
        height = 0.0054,
        r = 0,
        g = 0,
        b = 0,
        a = 150,
    },
}

Config.WeaponSkins = {
    Enabled = true,
    ConsumeItems = true,
    RemoveItemName = 'spraycan_remover',
    ResetTintOnRemove = true,
    Progress = {
        Duration = 5000,
        LabelApply = 'Applying weapon skin...',
        LabelRemove = 'Removing weapon skin...'
    },
    -- NOTE:
    -- `components` is optional. If you later export unique component models per skin,
    -- put component names there and this script will attach/swap them automatically.
    Skins = {
        ar_orange = {
            itemName = 'spraycan_orange',
            label = 'Orange AR Skin',
            weaponName = 'weapon_compactrifle',
            tint = 6,
            components = {
                'COMPONENT_HH_ASSAULTRIFLE_SKIN_ORANGE',
            },
        },
        ar_pink = {
            itemName = 'spraycan_pink',
            label = 'Pink AR Skin',
            weaponName = 'weapon_compactrifle',
            tint = 3,
            components = {
                'COMPONENT_HH_ASSAULTRIFLE_SKIN_PINK',
            },
        },
    }
}
