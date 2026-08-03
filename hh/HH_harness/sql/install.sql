-- HH Harness database patch
-- Run this once against your QBCore database.

ALTER TABLE player_vehicles
    ADD COLUMN IF NOT EXISTS `harness` TINYINT(1) NOT NULL DEFAULT 0;

UPDATE player_vehicles
SET harness = 0
WHERE harness IS NULL;
