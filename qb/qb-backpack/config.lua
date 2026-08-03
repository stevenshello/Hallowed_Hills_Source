config = {}

config.InvType = 'qb'                -- Inventory type (default 'qb')
config.InvName = 'qb-inventory'      -- Inventory resources (Currently only qb-inventory is supported!!!)

config.Bags = {
    -- Backpack1 - Basic Duffle Bag
    {
        ClothingMaleID = 82,         -- Male Clothing ID
        MaleTextureID = 0,           -- Texture
        ClothingFemaleID = 82,       -- Female Clothing ID
        FemaleTextureID = 0,         -- Texture
        InsideWeight = 10000,        -- 10kg capacity
        Slots = 12,                  -- slots
        Item = 'duffle1'             -- item name
    },
    -- Backpack2 - Leather Duffle Bag
    {
        ClothingMaleID = 82,
        MaleTextureID = 1,
        ClothingFemaleID = 82,
        FemaleTextureID = 1,
        InsideWeight = 20000,        -- 20kg capacity
        Slots = 18,
        Item = 'duffle2'
    },
    -- Backpack3 - Reinforced Leather Duffle Bag
    {
        ClothingMaleID = 82,
        MaleTextureID = 2,
        ClothingFemaleID = 82,
        FemaleTextureID = 2,
        InsideWeight = 30000,        -- 30kg capacity
        Slots = 24,
        Item = 'duffle3'
    },
    -- Backpack4 - Premium Leather Duffle Bag
    {
        ClothingMaleID = 82,
        MaleTextureID = 3,
        ClothingFemaleID = 82,
        FemaleTextureID = 3,
        InsideWeight = 40000,        -- 40kg capacity
        Slots = 30,
        Item = 'duffle4'
    },
    -- Backpack5 - Mastercrafted Leather Duffle Bag
    {
        ClothingMaleID = 82,
        MaleTextureID = 4,
        ClothingFemaleID = 82,
        FemaleTextureID = 4,
        InsideWeight = 50000,        -- 50kg capacity
        Slots = 36,
        Item = 'duffle5'
    },
    -- Backpack6 - Legendary Leather Duffle Bag
    {
        ClothingMaleID = 82,
        MaleTextureID = 5,
        ClothingFemaleID = 82,
        FemaleTextureID = 5,
        InsideWeight = 60000,        -- 60kg capacity
        Slots = 42,
        Item = 'duffle6'
    },
}
