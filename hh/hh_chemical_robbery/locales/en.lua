local Translations = {
    -- General
    ["press_to_rob"] = "Press ~g~[E]~s~ to rob the store",
    ["press_to_order"] = "Press ~g~[E]~s~ to access the order terminal",
    ["not_enough_items"] = "You don't have the required items to rob this store",
    ["store_out_of_stock"] = "The store doesn't have stock. Come back later.",
    ["robbery_in_progress"] = "Robbery in progress! Don't move!",
    ["robbery_cancelled"] = "Robbery cancelled!",
    ["robbery_completed"] = "You robbed the store and got ~g~$%s~s~ and ~g~%sx %s~s~!",
    ["robbery_cooldown"] = "This store is on cooldown. Try again in ~r~%s~s~ seconds",
    ["police_alerted"] = "~r~Police have been alerted!~s~",
    ["not_authorized"] = "You are not authorized to use this terminal",
    ["order_success"] = "Order placed successfully! ~g~%sx %s~s~ for ~g~$%s~s~",
    ["not_enough_money"] = "You don't have enough money",
    ["stock_returned"] = "Your ordered stock has been returned after insurance payout",
    ["insurance_payout"] = "Insurance payout received: ~g~$%s~s~",
    ["robbery_started"] = "Robbery started at %s",
    ["robbery_stolen"] = "Items stolen: %sx %s, Cash stolen: $%s",
    
    -- Job Labels
    ["job_pharmacist"] = "Pharmacist",
    ["job_chemicals_assistant"] = "Chemicals Assistant",
    
    -- Items
    ["acetone"] = "Acetone",
    ["phosphoric_acid"] = "Phosphoric Acid",
    ["lsd_precursor"] = "LSD Lab Supplies",
    
    -- Order Terminal
    ["order_title"] = "Chemical Order Terminal",
    ["order_select_quantity"] = "Select quantity to order:",
    ["order_confirm"] = "Confirm order of %sx %s for $%s?",
    ["order_cancelled"] = "Order cancelled",
    ["order_placed"] = "Order placed successfully!",
    
    -- Police
    ["dispatch_robbery"] = "10-31: Robbery in progress at %s",
    ["dispatch_location"] = "Chemical Store",
    
    -- Progress Bar
    ["progress_robbery"] = "Robbing Store...",
    
    -- Error Messages
    ["error_generic"] = "An error occurred",
    ["error_no_permissions"] = "You don't have permission to do this",
    ["error_store_occupied"] = "Someone is already robbing this store",
}

Lang = Locale:new({
    phrases = Translations,
    warnOnMissing = true
})
