Config = {}

-- Shop Location and Settings
Config.ShopLocation = vector4(-1172.6661, -1571.8909, 4.6636, 309.6734)

Config.ShopName = "Hallowed Hills Market"
Config.ShopBlip = {
    enabled = true,
    label = "Hallowed Hills Market",
    id = 52, -- Store icon
    color = 1, -- Green
    scale = 0.8
}

Config.ShopPed = {
    enabled = true,
    model = "s_m_m_autoshop_02", -- Auto mechanic NPC
    position = Config.ShopLocation
}

-- Target Settings
Config.Target = {
    label = "Open Hallowed Hills Market",
    icon = "fas fa-smoking",
    distance = 2.0
}

-- Cigar Products for Sale (Selling to shop, not buying from)
Config.CigarProducts = {
    ["laced_cigar_meth"] = {
        label = "Meth Laced Cigar",
        price = 56,
        description = "Sell your meth-laced cigars here"
    },
    ["laced_cigar_coke"] = {
        label = "Coke Laced Cigar", 
        price = 94,
        description = "Sell your coke-laced cigars here"
    },
    ["laced_cigar_crack"] = {
        label = "Crack Laced Cigar",
        price = 32,
        description = "Sell your crack-laced cigars here"
    },
    ["laced_cigar_xtc"] = {
        label = "XTC Laced Cigar",
        price = 47,
        description = "Sell your XTC-laced cigars here"
    },
    ["laced_cigar_heroine"] = {
        label = "Heroine Laced Cigar",
        price = 50,
        description = "Sell your heroine-laced cigars here"
    },
    ["laced_cigar_fentanyl"] = {
        label = "Fentanyl Laced Cigar",
        price = 38,
        description = "Sell your fentanyl-laced cigars here"
    }
}

-- Menu Settings
Config.MenuLabel = "Hallowed Hills Market - Sell Cigars"
