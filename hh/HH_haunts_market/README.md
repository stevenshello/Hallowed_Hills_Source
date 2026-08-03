# HD Haunted's Market

A standalone cigar selling shop for FiveM QBCore with target interaction.

## Features

- **Target-based interaction** (no "E" key required)
- **Secure location** at coordinates `-1172.6661, -1571.8909, 4.6636`
- **Map blip** with "Haunted's Market" label
- **NPC ped** at the shop location
- **Sell-only shop** - accumulates player profits

## Installation

1. Ensure you have the following dependencies:
   - `qb-core`
   - `qtarget`
   - `qb-menu`
   - `qb-input`

2. Place the `hd_haunts_market` folder in your `resources/[hd]` directory

3. Add `ensure hd_haunts_market` to your server.cfg

4. Ensure the drug lacing items are added to your `qb-core/shared/items.lua`:
   - `laced_cigar_meth`
   - `laced_cigar_coke`
   - `laced_cigar_fentanyl`

## Usage

Players can approach the shop location and target the NPC to open the selling menu. The menu will show available laced cigars for sale with current pricing.

### Supported Cigars
- Meth Laced Cigars - $175 each
- Coke Laced Cigars - $175 each
- Fentanyl Laced Cigars - $200 each

### How it works
1. Players produce laced cigars using the `hd_drug_lacing` system
2. Approach the market location at `-1172.6661, -1571.8909, 4.6636`
3. Target the shop NPC
4. Select cigars to sell
5. Enter amount and confirm transaction
6. Receive cash payment and items are removed from inventory

## Configuration

Edit `config.lua` to customize:
- Shop location coordinates
- NPC model and appearance
- Product prices and labels
- Target interaction settings
- Blip settings
