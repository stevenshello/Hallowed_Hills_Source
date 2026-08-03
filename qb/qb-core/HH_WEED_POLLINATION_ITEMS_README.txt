Hallowed Hills weed pollination item update

Changed weed_seeds to unique = true.

Reason: pollinated seeds carry metadata for parent strains, generation, quality, and hybrid label. If weed_seeds is not unique, qb-inventory can stack them and wipe/merge metadata.
