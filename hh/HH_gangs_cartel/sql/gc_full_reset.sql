-- HH Gangs Cartel - Full Database Reset
-- WARNING: This WILL DELETE all existing gang data.
-- Import this as a full script in phpMyAdmin / Adminer / MySQL client.

-- Uncomment if needed:
-- USE `qbcore`;

SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;

-- Drop children first, then parents.
DROP TABLE IF EXISTS `gc_gang_ranks`;
DROP TABLE IF EXISTS `gc_gang_logs`;
DROP TABLE IF EXISTS `gc_gang_invites`;
DROP TABLE IF EXISTS `gc_gang_members`;
DROP TABLE IF EXISTS `gc_zone_special_state`;
DROP TABLE IF EXISTS `gc_gangs`;

SET FOREIGN_KEY_CHECKS = 1;

-- Core gangs table
CREATE TABLE `gc_gangs` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `label` VARCHAR(64) NOT NULL,
  `freq` INT NOT NULL DEFAULT 0,
  `cash` INT NOT NULL DEFAULT 0,
  `bank` INT NOT NULL DEFAULT 0,
  `zone_income_total` BIGINT NOT NULL DEFAULT 0,
  `tasks` LONGTEXT NULL,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_gc_gangs_label` (`label`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Gang membership
CREATE TABLE `gc_gang_members` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `gang_id` INT UNSIGNED NOT NULL,
  `identifier` VARCHAR(64) NOT NULL,
  `rank` INT NOT NULL DEFAULT 3,
  `online` TINYINT(1) NOT NULL DEFAULT 0,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uniq_member` (`gang_id`, `identifier`),
  KEY `idx_gc_gang_members_identifier` (`identifier`),
  KEY `idx_gc_gang_members_gang_rank` (`gang_id`, `rank`),
  CONSTRAINT `fk_gc_gang_members_gang`
    FOREIGN KEY (`gang_id`) REFERENCES `gc_gangs` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Gang invites
CREATE TABLE `gc_gang_invites` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `gang_id` INT UNSIGNED NOT NULL,
  `identifier` VARCHAR(64) NOT NULL,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_gc_gang_invites_identifier` (`identifier`),
  KEY `idx_gc_gang_invites_gang` (`gang_id`),
  CONSTRAINT `fk_gc_gang_invites_gang`
    FOREIGN KEY (`gang_id`) REFERENCES `gc_gangs` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Gang logs
CREATE TABLE `gc_gang_logs` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `gang_id` INT UNSIGNED NOT NULL,
  `entry` TEXT NOT NULL,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_gc_gang_logs_gang_created` (`gang_id`, `created_at`),
  CONSTRAINT `fk_gc_gang_logs_gang`
    FOREIGN KEY (`gang_id`) REFERENCES `gc_gangs` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Rank permission overrides
CREATE TABLE `gc_gang_ranks` (
  `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
  `gang_id` INT UNSIGNED NOT NULL,
  `rank` INT NOT NULL,
  `permissions` LONGTEXT NULL,
  `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uniq_gang_rank` (`gang_id`, `rank`),
  KEY `idx_gc_gang_ranks_gang` (`gang_id`),
  CONSTRAINT `fk_gc_gang_ranks_gang`
    FOREIGN KEY (`gang_id`) REFERENCES `gc_gangs` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Special zone persistence
CREATE TABLE `gc_zone_special_state` (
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

-- Optional sanity check
SELECT 'gc_full_reset complete' AS status, NOW() AS completed_at;

