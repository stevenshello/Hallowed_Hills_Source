HH v13 Joint Rolling Patch

What changed:
- Using rolling_paper now rolls a joint.
- Rolling removes 1 rolling_paper and 1 harvested weed strain.
- Rolling gives 1 joint.
- The joint receives basic metadata: strain, weed item, and rolled timestamp.
- /rolljoint command added as a fallback/test command.
- Grow supply dealer now sells rolling_paper too.

Default recipe:
1x rolling_paper + 1x weed_whitewidow/weed_purplehaze/weed_ak47/weed_amnesia/weed_ogkush/weed_skunk = 1x joint

Config:
QBWeed.Rolling = {
    Enabled = true,
    PaperItem = 'rolling_paper',
    OutputItem = 'joint',
    WeedAmount = 1,
    PaperAmount = 1,
    OutputAmount = 1,
    RollTime = 5000,
    PreferredStrainOrder = {
        'weed_whitewidow',
        'weed_purplehaze',
        'weed_ak47',
        'weed_amnesia',
        'weed_ogkush',
        'weed_skunk',
    }
}

Install:
1. Replace qb-weed with this folder.
2. Replace qb-core with the patched core if your rolling_paper is not useable or joint is too heavy.
3. Run:
   refresh
   restart qb-core
   restart qb-inventory
   restart qb-weed

Use:
- Use rolling_paper from inventory.
- Or type /rolljoint.
