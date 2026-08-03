# Drug Effects Mod

A comprehensive drug effects system for FiveM that provides realistic drug effects and consumable abilities for players.

## Features

- **Realistic Drug Effects**: Each drug has unique visual, audio, and gameplay effects
- **Framework Support**: Compatible with QBCore, QBX, and ESX frameworks
- **Configurable Effects**: Easy-to-modify configuration for all drug effects
- **Cooldown System**: Prevents spamming drug usage
- **Side Effects**: Crash effects after drug duration expires
- **Overdose System**: Risk of overdose with severe consequences
- **Drug Level System**: Track and display drug influence levels
- **Visual UI**: Real-time drug level monitoring interface
- **Framework Integration**: Automatically registers consumable items

## Supported Drugs

- **Cocaine** (`cokebaggy`): Speed and stamina boost with visual effects
- **Crack Cocaine** (`crack_baggy`): Intense but short-lived effects
- **Methamphetamine** (`meth_baggy`): Long-lasting stimulant effects
- **Marijuana** (`weed`): Relaxing effects with visual distortions
- **LSD** (`lsd`): Powerful hallucinogenic effects
- **Ecstasy** (`xtcbaggy`): Empathy and energy enhancement
- **Heroin** (`heroine_baggy`): Opioid effects with pain relief
- **Oxycodone** (`oxy`): Prescription painkiller effects

## Drug Level System

The new drug level system tracks how much a player is under the influence:

### Level Thresholds
- **Low (25%+)**: Mild effects active
- **Medium (50%+)**: Moderate effects active  
- **High (75%+)**: Strong effects active
- **Extreme (90%+)**: Severe effects active

### Features
- **Real-time Tracking**: Drug levels decay over time
- **Visual UI**: Progress bar with color-coded levels
- **Status Notifications**: Periodic updates on drug level
- **Level-based Effects**: Additional visual/audio effects based on level
- **Server Synchronization**: Levels tracked on server and synced to client

### UI Display
- **Location**: Bottom-right corner of screen
- **Progress Bar**: Shows current drug level percentage
- **Color Coding**: 
  - Green/Yellow: Low influence
  - Yellow/Orange: Medium influence
  - Orange/Red: High influence
  - Red/Purple: Extreme influence
- **Status Text**: Describes current influence level
- **Pulse Animation**: Extreme levels have pulsing effect

## Configuration

Edit `config.lua` to customize:

### Drug Effects
- Speed, stamina, health, and damage reduction
- Visual effects (blur, saturation, contrast, etc.)
- Audio effects (heartbeat, breathing, filters)
- Duration and cooldowns

### Drug Level System
```lua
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
        low = { visual_effects = { blur = 2, saturation = 1.1 } },
        medium = { visual_effects = { blur = 4, saturation = 1.2 } },
        high = { visual_effects = { blur = 6, saturation = 1.4 } },
        extreme = { visual_effects = { blur = 8, saturation = 1.6, shake = true } }
    }
}
```

### Side Effects and Overdose
- Crash effects after drug duration expires
- Overdose chances and severe consequences
- Configurable decay rates and thresholds

## Framework Integration

The mod automatically integrates with your framework:

- **QBCore**: Uses `QBCore.Functions.CreateUseableItem()`
- **QBX**: Uses `exports.qbx_core:CreateUseableItem()`
- **ESX**: Uses `ESX.RegisterUsableItem()`

## Installation

1. Place the `drug_effects_mod` folder in your resources directory
2. Add `ensure drug_effects_mod` to your server.cfg
3. Ensure your framework is properly loaded
4. Add the drug items to your items.lua (example provided)

## Items Configuration Example

```lua
-- Add to your items.lua
["cokebaggy"] = {
    name = "cokebaggy",
    label = "Bag of Coke",
    weight = 100,
    stack = true,
    close = true,
    description = "To get happy real quick"
},
["crack_baggy"] = {
    name = "crack_baggy",
    label = "Crack Cocaine",
    weight = 100,
    stack = true,
    close = true,
    description = "Intense but short-lived stimulant high"
},
-- ... add other drugs as needed
```

## Usage

Players can use drugs by:
1. Having the drug item in their inventory
2. Using the item through their framework's inventory system
3. Experiencing the effects for the configured duration
4. Monitoring their drug level via the UI
5. Watching the level decay over time

## Testing

The mod includes test commands for debugging:

- `/testdruglevel` - Check current drug level and status
- `/setdruglevel [level]` - Manually set drug level (admin only)
- `/testdrug [drug]` - Simulate drug effects without consuming items (admin only)

## Notes

- Effects are applied immediately upon use
- Drug levels start at 100% and decay over time
- Side effects (crash) occur after the main effects wear off
- Overdose chance increases with multiple recent drug uses
- All effects respect framework permissions and item systems
- Drug level UI automatically appears when under effects and hides when clean

## Dependencies

- QBCore, QBX, or ESX framework
- Framework's inventory system for item consumption
- NUI support for drug level UI display

## BS-Breathalyzer Integration

The drug level system now integrates with the BS-Breathalyzer mod for realistic drug testing:

### Features
- **Real-time Detection**: Drug levels are detected by breathalyzer
- **Level-based Results**: Test results show drug level and influence
- **Job Restrictions**: Only authorized jobs can perform drug tests
- **Enhanced Reporting**: Detailed drug test results with level status

### Supported Jobs
- Police (`police`)
- Ambulance (`ambulance`) 
- Sheriff (`sheriff`)

### Drug Test Results
- **NEGATIVE**: No drugs detected
- **POSITIVE**: Drugs detected with level information
  - **TRACE**: Very low level
  - **LOW**: Mild influence (25%+)
  - **MODERATE**: Medium influence (50%+)
  - **HIGH**: Strong influence (75%+)
  - **EXTREME**: Severe influence (90%+)
  - **RECENT USE**: Drug was used recently but no active level

### Commands
- `/checkdrugs [player]` - Admin command to check player's drug levels

### Configuration
Add whitelisted jobs to `config.lua`:
```lua
Config.WhitelistedJobs = {
    ["police"] = true,
    ["ambulance"] = true,
    ["sheriff"] = true
}
```
