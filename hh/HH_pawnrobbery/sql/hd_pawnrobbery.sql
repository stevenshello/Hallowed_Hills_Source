CREATE TABLE IF NOT EXISTS `hd_pawn_owners` (
    `id` INT NOT NULL PRIMARY KEY,
    `owner_gang` VARCHAR(64) DEFAULT NULL,
    `purchase_price` INT DEFAULT 0,
    `purchased_at` TIMESTAMP NULL DEFAULT NULL
);

CREATE TABLE IF NOT EXISTS `hd_company_accounts` (
    `society` VARCHAR(64) NOT NULL PRIMARY KEY,
    `balance` INT NOT NULL DEFAULT 0
);
