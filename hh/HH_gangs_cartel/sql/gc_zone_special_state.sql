CREATE TABLE IF NOT EXISTS `gc_zone_special_state` (
  `zone_id` VARCHAR(64) NOT NULL,
  `owner_id` VARCHAR(64) DEFAULT NULL,
  `owner_until` INT NOT NULL DEFAULT 0,
  `contest_active` TINYINT(1) NOT NULL DEFAULT 0,
  `contest_start` INT NOT NULL DEFAULT 0,
  `contest_end` INT NOT NULL DEFAULT 0,
  `contest_holds` LONGTEXT NULL,
  `contest_controller` VARCHAR(64) DEFAULT NULL,
  `contest_controller_since` INT NOT NULL DEFAULT 0,
  `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`zone_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
