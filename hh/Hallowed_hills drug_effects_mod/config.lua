Config = {}

-- Drug effects configuration
Config.Drugs = {
    ["cokebaggy"] = {
        name = "Bag of Coke",
        weight = 100,
        description = "To get happy real quick",
        effects = {
            speed = 1.3,           -- 30% movement speed increase
            stamina = 1.5,         -- 50% stamina increase
            health = 1.2,          -- 20% health regeneration
            damage_reduction = 0.8, -- 20% damage reduction
            visual_effects = {
                blur = 5,
                saturation = 1.2,
                contrast = 1.1,
                timecycle = "drug_wobbly",
                timecycle_strength = 0.45,
                trippy = true,
                screen_effect = "DrugsDrivingOut",
                screen_effect_looped = true
            },
            audio_effects = {
                heartbeat = true,
                breathing = true
            }
        },
        duration = 600000, -- 10 minutes
        cooldown = 1800000, -- 30 minutes between uses
        side_effects = {
            crash_duration = 300000, -- 5 minutes after effects wear off
            crash_effects = {
                speed = 0.8,
                stamina = 0.6,
                health = 0.9
            }
        }
    },
    
    ["crack_baggy"] = {
        name = "Crack Cocaine",
        weight = 100,
        description = "Intense but short-lived stimulant high",
        effects = {
            speed = 1.5,           -- 50% movement speed increase
            stamina = 2.0,         -- 100% stamina increase
            health = 1.1,          -- 10% health regeneration
            damage_reduction = 0.7, -- 30% damage reduction
            visual_effects = {
                blur = 8,
                saturation = 1.5,
                contrast = 1.3,
                shake = true,
                timecycle = "drug_drive_blend01",
                timecycle_strength = 0.68,
                trippy = true,
                screen_effect = "DrugsTrevorClownsFight",
                screen_effect_looped = true
            },
            audio_effects = {
                heartbeat = true,
                breathing = true,
                tinnitus = true
            }
        },
        duration = 300000, -- 5 minutes
        cooldown = 900000, -- 15 minutes between uses
        side_effects = {
            crash_duration = 600000, -- 10 minutes crash
            crash_effects = {
                speed = 0.6,
                stamina = 0.4,
                health = 0.8
            }
        }
    },
    
    ["meth_baggy"] = {
        name = "Methamphetamine",
        weight = 100,
        description = "Powerful stimulant with long-lasting effects",
        effects = {
            speed = 1.4,           -- 40% movement speed increase
            stamina = 1.8,         -- 80% stamina increase
            health = 1.3,          -- 30% health regeneration
            damage_reduction = 0.75, -- 25% damage reduction
            visual_effects = {
                blur = 3,
                saturation = 1.3,
                contrast = 1.2,
                night_vision = true,
                motion_blur = true,
                timecycle = "drug_drive_blend01",
                timecycle_strength = 0.58,
                trippy = true,
                screen_effect = "DrugsDrivingIn",
                screen_effect_looped = true
            },
            audio_effects = {
                heartbeat = true,
                breathing = true
            }
        },
        duration = 900000, -- 15 minutes
        cooldown = 2400000, -- 40 minutes between uses
        side_effects = {
            crash_duration = 600000, -- 10 minutes crash
            crash_effects = {
                speed = 0.7,
                stamina = 0.5,
                health = 0.85
            }
        }
    },
    
    ["weed"] = {
        name = "Marijuana",
        weight = 100,
        description = "Relaxing and mood-altering substance",
        effects = {
            speed = 0.8,           -- 20% movement speed decrease
            stamina = 1.2,         -- 20% stamina increase
            health = 1.1,          -- 10% health regeneration
            damage_reduction = 0.9, -- 10% damage reduction
            visual_effects = {
                blur = 2,
                saturation = 0.8,
                contrast = 0.9,
                vignette = true,
                motion_blur = true
            },
            audio_effects = {
                heartbeat = false,
                breathing = false,
                audio_filter = "low_pass"
            }
        },
        duration = 1200000, -- 20 minutes
        cooldown = 1800000, -- 30 minutes between uses
        side_effects = {
            crash_duration = 300000, -- 5 minutes mild crash
            crash_effects = {
                speed = 0.9,
                stamina = 0.95,
                health = 0.95
            }
        }
    },
    
    ["lsd"] = {
        name = "LSD",
        weight = 100,
        description = "Powerful hallucinogenic substance",
        effects = {
            speed = 1.0,           -- Normal speed
            stamina = 1.0,         -- Normal stamina
            health = 1.0,          -- Normal health
            damage_reduction = 0.95, -- 5% damage reduction
            visual_effects = {
                blur = 10,
                saturation = 2.0,
                contrast = 1.5,
                chromatic_aberration = true,
                warp = true,
                color_cycle = true,
                hallucinations = true
            },
            audio_effects = {
                heartbeat = false,
                breathing = false,
                audio_distortion = true
            }
        },
        duration = 1800000, -- 30 minutes
        cooldown = 3600000, -- 60 minutes between uses
        side_effects = {
            crash_duration = 600000, -- 10 minutes crash
            crash_effects = {
                speed = 0.8,
                stamina = 0.8,
                health = 0.9
            }
        }
    },
    
    ["xtcbaggy"] = {
        name = "Ecstasy (MDMA)",
        weight = 100,
        description = "Empathy and energy enhancing drug",
        effects = {
            speed = 1.1,           -- 10% movement speed increase
            stamina = 1.4,         -- 40% stamina increase
            health = 1.2,          -- 20% health regeneration
            damage_reduction = 0.85, -- 15% damage reduction
            visual_effects = {
                blur = 3,
                saturation = 1.4,
                contrast = 1.1,
                pulse = true,
                color_cycle = true,
                timecycle = "spectator5",
                timecycle_strength = 0.5,
                trippy = true,
                screen_effect = "DrugsMichaelAliensFightIn",
                screen_effect_looped = true
            },
            audio_effects = {
                heartbeat = true,
                breathing = true,
                audio_pulse = true
            }
        },
        duration = 720000, -- 12 minutes
        cooldown = 2400000, -- 40 minutes between uses
        side_effects = {
            crash_duration = 900000, -- 15 minutes crash
            crash_effects = {
                speed = 0.7,
                stamina = 0.6,
                health = 0.8
            }
        }
    },
    
    ["heroine_baggy"] = {
        name = "Heroin",
        weight = 100,
        description = "Powerful opioid with intense euphoria",
        effects = {
            speed = 0.6,           -- 40% movement speed decrease
            stamina = 0.8,         -- 20% stamina decrease
            health = 1.5,          -- 50% health regeneration
            damage_reduction = 0.6, -- 40% damage reduction
            visual_effects = {
                blur = 8,
                saturation = 0.5,
                contrast = 0.7,
                vignette = true,
                slow_motion = true,
                timecycle = "MP_death_grade_blend01",
                timecycle_strength = 0.56,
                trippy = true,
                screen_effect = "DrugsDrivingIn",
                screen_effect_looped = true
            },
            audio_effects = {
                heartbeat = false,
                breathing = false,
                audio_filter = "high_pass"
            }
        },
        duration = 900000, -- 15 minutes
        cooldown = 3000000, -- 50 minutes between uses
        side_effects = {
            crash_duration = 1200000, -- 20 minutes crash
            crash_effects = {
                speed = 0.5,
                stamina = 0.4,
                health = 0.7
            }
        }
    },

    ["fentanyl_dose"] = {
        name = "Fentanyl Dose",
        weight = 100,
        description = "Very strong opioid dose",
        effects = {
            speed = 0.55,
            stamina = 0.75,
            health = 1.6,
            damage_reduction = 0.55,
            visual_effects = {
                blur = 9,
                saturation = 0.45,
                contrast = 0.65,
                vignette = true,
                slow_motion = true,
                timecycle = "MP_death_grade_blend01",
                timecycle_strength = 0.68,
                trippy = true,
                screen_effect = "DrugsTrevorClownsFightIn",
                screen_effect_looped = true
            },
            audio_effects = {
                heartbeat = false,
                breathing = false,
                audio_filter = "muffled"
            }
        },
        duration = 720000, -- 12 minutes
        cooldown = 3000000, -- 50 minutes between uses
        side_effects = {
            crash_duration = 900000, -- 15 minutes crash
            crash_effects = {
                speed = 0.55,
                stamina = 0.5,
                health = 0.72
            }
        }
    },

    ["laced_cigar_meth"] = {
        name = "Meth Laced Cigar",
        weight = 100,
        description = "Mild stimulant boost from a laced cigar",
        effects = {
            speed = 1.24,
            stamina = 1.35,
            health = 1.12,
            damage_reduction = 0.88,
            visual_effects = {
                blur = 2,
                saturation = 1.2,
                contrast = 1.1,
                night_vision = true,
                motion_blur = true,
                timecycle = "drug_drive_blend01",
                timecycle_strength = 0.45,
                trippy = true,
                screen_effect = "DrugsDrivingIn",
                screen_effect_looped = true
            },
            audio_effects = {
                heartbeat = true,
                breathing = true
            }
        },
        duration = 360000, -- 6 minutes
        cooldown = 900000, -- 15 minutes
        side_effects = {
            crash_duration = 180000, -- 3 minutes crash
            crash_effects = {
                speed = 0.9,
                stamina = 0.85,
                health = 0.95
            }
        }
    },

    ["laced_joint_meth"] = {
        name = "Meth Laced Joint",
        weight = 100,
        description = "Light stimulant effect with short duration",
        effects = {
            speed = 1.18,
            stamina = 1.25,
            health = 1.08,
            damage_reduction = 0.9,
            visual_effects = {
                blur = 1.5,
                saturation = 1.15,
                contrast = 1.06,
                night_vision = true,
                timecycle = "drug_drive_blend01",
                timecycle_strength = 0.34,
                trippy = true,
                screen_effect = "DrugsDrivingIn",
                screen_effect_looped = true
            },
            audio_effects = {
                heartbeat = true,
                breathing = false
            }
        },
        duration = 240000, -- 4 minutes
        cooldown = 600000, -- 10 minutes
        side_effects = {
            crash_duration = 120000, -- 2 minutes crash
            crash_effects = {
                speed = 0.93,
                stamina = 0.9,
                health = 0.97
            }
        }
    },

    ["laced_cigar_coke"] = {
        name = "Coke Laced Cigar",
        weight = 100,
        description = "Mild cocaine-like boost from a laced cigar",
        effects = {
            speed = 1.16,
            stamina = 1.22,
            health = 1.06,
            damage_reduction = 0.9,
            visual_effects = {
                blur = 2,
                saturation = 1.12,
                contrast = 1.05,
                timecycle = "drug_wobbly",
                timecycle_strength = 0.4,
                trippy = true,
                screen_effect = "DrugsDrivingOut",
                screen_effect_looped = true
            },
            audio_effects = {
                heartbeat = true,
                breathing = false
            }
        },
        duration = 300000, -- 5 minutes
        cooldown = 900000, -- 15 minutes
        side_effects = {
            crash_duration = 180000, -- 3 minutes crash
            crash_effects = {
                speed = 0.9,
                stamina = 0.88,
                health = 0.96
            }
        }
    },

    ["laced_cigar_crack"] = {
        name = "Crack Laced Cigar",
        weight = 100,
        description = "Strong short stimulant cigar",
        effects = {
            speed = 1.25,
            stamina = 1.4,
            health = 1.08,
            damage_reduction = 0.86,
            visual_effects = {
                blur = 4,
                saturation = 1.25,
                contrast = 1.15,
                shake = true,
                timecycle = "drug_drive_blend01",
                timecycle_strength = 0.5,
                trippy = true,
                screen_effect = "DrugsTrevorClownsFight",
                screen_effect_looped = true
            },
            audio_effects = {
                heartbeat = true,
                breathing = true
            }
        },
        duration = 300000, -- 5 minutes
        cooldown = 900000, -- 15 minutes
        side_effects = {
            crash_duration = 240000, -- 4 minutes crash
            crash_effects = {
                speed = 0.85,
                stamina = 0.78,
                health = 0.9
            }
        }
    },

    ["laced_joint_coke"] = {
        name = "Coke Laced Joint",
        weight = 100,
        description = "Short, low-intensity stimulant joint",
        effects = {
            speed = 1.1,
            stamina = 1.15,
            health = 1.03,
            damage_reduction = 0.94,
            visual_effects = {
                blur = 1,
                saturation = 1.08,
                contrast = 1.02,
                timecycle = "drug_wobbly",
                timecycle_strength = 0.3,
                trippy = true,
                screen_effect = "DrugsDrivingOut",
                screen_effect_looped = true
            },
            audio_effects = {
                heartbeat = true,
                breathing = false
            }
        },
        duration = 240000, -- 4 minutes
        cooldown = 600000, -- 10 minutes
        side_effects = {
            crash_duration = 120000, -- 2 minutes crash
            crash_effects = {
                speed = 0.94,
                stamina = 0.9,
                health = 0.97
            }
        }
    },

    ["laced_joint_crack"] = {
        name = "Crack Laced Joint",
        weight = 100,
        description = "Short crack-based stimulant joint",
        effects = {
            speed = 1.18,
            stamina = 1.3,
            health = 1.05,
            damage_reduction = 0.89,
            visual_effects = {
                blur = 3,
                saturation = 1.18,
                contrast = 1.1,
                shake = true,
                timecycle = "drug_drive_blend01",
                timecycle_strength = 0.4,
                trippy = true,
                screen_effect = "DrugsTrevorClownsFight",
                screen_effect_looped = true
            },
            audio_effects = {
                heartbeat = true,
                breathing = true
            }
        },
        duration = 240000, -- 4 minutes
        cooldown = 750000, -- 12.5 minutes
        side_effects = {
            crash_duration = 180000, -- 3 minutes crash
            crash_effects = {
                speed = 0.88,
                stamina = 0.82,
                health = 0.93
            }
        }
    },

    ["laced_cigar_xtc"] = {
        name = "XTC Laced Cigar",
        weight = 100,
        description = "Warm, energetic mood boost in cigar form",
        effects = {
            speed = 1.14,
            stamina = 1.28,
            health = 1.1,
            damage_reduction = 0.9,
            visual_effects = {
                blur = 3,
                saturation = 1.22,
                contrast = 1.08,
                pulse = true,
                color_cycle = true,
                timecycle = "spectator5",
                timecycle_strength = 0.42,
                trippy = true,
                screen_effect = "DrugsMichaelAliensFightIn",
                screen_effect_looped = true
            },
            audio_effects = {
                heartbeat = true,
                breathing = true,
                audio_pulse = true
            }
        },
        duration = 360000, -- 6 minutes
        cooldown = 900000, -- 15 minutes
        side_effects = {
            crash_duration = 240000, -- 4 minutes crash
            crash_effects = {
                speed = 0.88,
                stamina = 0.82,
                health = 0.9
            }
        }
    },

    ["laced_joint_xtc"] = {
        name = "XTC Laced Joint",
        weight = 100,
        description = "Short, lighter MDMA-like joint effect",
        effects = {
            speed = 1.08,
            stamina = 1.2,
            health = 1.06,
            damage_reduction = 0.92,
            visual_effects = {
                blur = 2,
                saturation = 1.15,
                contrast = 1.05,
                pulse = true,
                timecycle = "spectator5",
                timecycle_strength = 0.34,
                trippy = true,
                screen_effect = "DrugsMichaelAliensFightIn",
                screen_effect_looped = true
            },
            audio_effects = {
                heartbeat = true,
                breathing = true
            }
        },
        duration = 240000, -- 4 minutes
        cooldown = 600000, -- 10 minutes
        side_effects = {
            crash_duration = 180000, -- 3 minutes crash
            crash_effects = {
                speed = 0.9,
                stamina = 0.86,
                health = 0.93
            }
        }
    },

    ["laced_cigar_heroine"] = {
        name = "Heroin Laced Cigar",
        weight = 100,
        description = "Milder opioid sedation with reduced potency",
        effects = {
            speed = 0.78,
            stamina = 0.9,
            health = 1.2,
            damage_reduction = 0.82,
            visual_effects = {
                blur = 4,
                saturation = 0.75,
                contrast = 0.85,
                vignette = true,
                timecycle = "MP_death_grade_blend01",
                timecycle_strength = 0.46,
                trippy = true,
                screen_effect = "DrugsDrivingIn",
                screen_effect_looped = true
            },
            audio_effects = {
                heartbeat = false,
                breathing = false,
                audio_filter = "high_pass"
            }
        },
        duration = 360000, -- 6 minutes
        cooldown = 1200000, -- 20 minutes
        side_effects = {
            crash_duration = 300000, -- 5 minutes crash
            crash_effects = {
                speed = 0.7,
                stamina = 0.75,
                health = 0.85
            }
        }
    },

    ["laced_joint_heroine"] = {
        name = "Heroin Laced Joint",
        weight = 100,
        description = "Low-dose opioid effect in a joint",
        effects = {
            speed = 0.85,
            stamina = 0.95,
            health = 1.12,
            damage_reduction = 0.88,
            visual_effects = {
                blur = 3,
                saturation = 0.85,
                contrast = 0.92,
                vignette = true,
                timecycle = "MP_death_grade_blend01",
                timecycle_strength = 0.36,
                trippy = true,
                screen_effect = "DrugsDrivingIn",
                screen_effect_looped = true
            },
            audio_effects = {
                heartbeat = false,
                breathing = false,
                audio_filter = "muffled"
            }
        },
        duration = 300000, -- 5 minutes
        cooldown = 900000, -- 15 minutes
        side_effects = {
            crash_duration = 180000, -- 3 minutes crash
            crash_effects = {
                speed = 0.8,
                stamina = 0.85,
                health = 0.9
            }
        }
    },

    ["laced_cigar_fentanyl"] = {
        name = "Fentanyl Laced Cigar",
        weight = 100,
        description = "Short opioid-heavy effect, toned down from full doses",
        effects = {
            speed = 0.75,
            stamina = 0.88,
            health = 1.25,
            damage_reduction = 0.78,
            visual_effects = {
                blur = 5,
                saturation = 0.7,
                contrast = 0.82,
                vignette = true,
                timecycle = "MP_death_grade_blend01",
                timecycle_strength = 0.55,
                trippy = true,
                screen_effect = "DrugsTrevorClownsFightIn",
                screen_effect_looped = true
            },
            audio_effects = {
                heartbeat = false,
                breathing = false,
                audio_filter = "high_pass"
            }
        },
        duration = 300000, -- 5 minutes
        cooldown = 1200000, -- 20 minutes
        side_effects = {
            crash_duration = 300000, -- 5 minutes crash
            crash_effects = {
                speed = 0.7,
                stamina = 0.75,
                health = 0.82
            }
        }
    },

    ["laced_joint_fentanyl"] = {
        name = "Fentanyl Laced Joint",
        weight = 100,
        description = "Short, low-potency fentanyl joint effect",
        effects = {
            speed = 0.82,
            stamina = 0.9,
            health = 1.18,
            damage_reduction = 0.84,
            visual_effects = {
                blur = 4,
                saturation = 0.8,
                contrast = 0.9,
                vignette = true,
                timecycle = "MP_death_grade_blend01",
                timecycle_strength = 0.44,
                trippy = true,
                screen_effect = "DrugsTrevorClownsFightIn",
                screen_effect_looped = true
            },
            audio_effects = {
                heartbeat = false,
                breathing = false,
                audio_filter = "muffled"
            }
        },
        duration = 240000, -- 4 minutes
        cooldown = 900000, -- 15 minutes
        side_effects = {
            crash_duration = 180000, -- 3 minutes crash
            crash_effects = {
                speed = 0.78,
                stamina = 0.84,
                health = 0.88
            }
        }
    },
    
    ["oxy"] = {
        name = "Oxycodone",
        weight = 100,
        description = "Prescription opioid painkiller",
        effects = {
            speed = 0.8,           -- 20% movement speed decrease
            stamina = 0.9,         -- 10% stamina decrease
            health = 1.8,          -- 80% health regeneration
            damage_reduction = 0.5, -- 50% damage reduction
            visual_effects = {
                blur = 5,
                saturation = 0.7,
                contrast = 0.8,
                vignette = true
            },
            audio_effects = {
                heartbeat = false,
                breathing = false,
                audio_filter = "muffled"
            }
        },
        duration = 1500000, -- 25 minutes
        cooldown = 3600000, -- 60 minutes between uses
        side_effects = {
            crash_duration = 900000, -- 15 minutes crash
            crash_effects = {
                speed = 0.6,
                stamina = 0.7,
                health = 0.8
            }
        }
    }
}

-- Compatibility aliases for alternate joint item names used by some crafting scripts.
Config.Drugs["meth_baggy_joint"] = Config.Drugs["laced_joint_meth"]
Config.Drugs["cokebaggy_joint"] = Config.Drugs["laced_joint_coke"]
Config.Drugs["crack_baggy_joint"] = Config.Drugs["laced_joint_crack"]
Config.Drugs["xtcbaggy_joint"] = Config.Drugs["laced_joint_xtc"]
Config.Drugs["heroine_baggy_joint"] = Config.Drugs["laced_joint_heroine"]
Config.Drugs["fentanyl_dose_joint"] = Config.Drugs["laced_joint_fentanyl"]
Config.Drugs["coke_baggy"] = Config.Drugs["cokebaggy"]
Config.Drugs["cocaine_baggy"] = Config.Drugs["cokebaggy"]
Config.Drugs["crackbaggy"] = Config.Drugs["crack_baggy"]
Config.Drugs["xtc_baggy"] = Config.Drugs["xtcbaggy"]
Config.Drugs["heroin_baggy"] = Config.Drugs["heroine_baggy"]
Config.Drugs["meth"] = Config.Drugs["meth_baggy"]
Config.Drugs["fentanyl_baggy"] = Config.Drugs["fentanyl_dose"]

-- Framework compatibility
Config.Framework = "QB" -- QB, ESX, QBX

-- BS-Breathalyzer integration
Config.WhitelistedJobs = {
    ["police"] = true,
    ["ambulance"] = true,
    ["sheriff"] = true
}

-- Enable/disable features
Config.EnableVisualEffects = true
Config.EnableAudioEffects = true
Config.EnableSideEffects = true
Config.EnableCooldowns = true
Config.EnableOverdose = true

-- Overdose configuration
Config.OverdoseChance = 0.05 -- 5% chance of overdose per use
Config.OverdoseEffects = {
    speed = 0.3,
    stamina = 0.2,
    health = 0.5,
    visual_effects = {
        blur = 15,
        saturation = 0.2,
        contrast = 0.3
    }
}
Config.OverdoseDuration = 300000 -- 5 minutes

-- Notifications
Config.Locale = "en"

-- Item metadata keys
Config.MetadataKeys = {
    lastUseTime = "lastUseTime",
    effectsActive = "effectsActive",
    overdoseActive = "overdoseActive",
    drugLevel = "drugLevel"
}

-- Drug level system configuration
Config.DrugLevels = {
    enabled = true,
    maxLevel = 100,
    decayRate = 1.0, -- How much the level decreases per second
    levelThresholds = {
        low = 25,      -- Below 25% = Low influence
        medium = 50,   -- 25-50% = Medium influence  
        high = 75,     -- 50-75% = High influence
        extreme = 90   -- Above 75% = Extreme influence
    },
    levelEffects = {
        -- Effects applied based on drug level
        low = {
            visual_effects = { blur = 2, saturation = 1.1 },
            audio_effects = { heartbeat = false }
        },
        medium = {
            visual_effects = { blur = 4, saturation = 1.2 },
            audio_effects = { heartbeat = true }
        },
        high = {
            visual_effects = { blur = 6, saturation = 1.4 },
            audio_effects = { heartbeat = true, breathing = true }
        },
        extreme = {
            visual_effects = { blur = 8, saturation = 1.6, shake = true },
            audio_effects = { heartbeat = true, breathing = true, tinnitus = true }
        }
    }
}

-- Drug test kit item definition for standalone functionality
Config.DrugTestKit = {
    name = "drugtestkit",
    label = "Drug Test Kit",
    weight = 100,
    stack = true,
    close = true,
    description = "Portable drug testing kit for law enforcement",
    image = "drugtestkit.png",
    consume = 0
}


