-- Complete Gang System Database Migration
-- Import this file into phpMyAdmin in your qbcore database

-- =====================================================
-- DATABASE SETUP
-- =====================================================

-- First, ensure we're using the correct database
USE qbcore;

-- =====================================================
-- CREATE TABLES (if they don't exist)
-- =====================================================

-- Gang table
CREATE TABLE IF NOT EXISTS `gc_gangs` (
  `id` INT NOT NULL AUTO_INCREMENT,
  `label` VARCHAR(64) NOT NULL,
  `freq` INT DEFAULT 0,
  `cash` INT DEFAULT 0,
  `tasks` JSON NULL,
  `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Gang members table
CREATE TABLE IF NOT EXISTS `gc_gang_members` (
  `id` INT NOT NULL AUTO_INCREMENT,
  `gang_id` INT NOT NULL,
  `identifier` VARCHAR(64) NOT NULL,
  `rank` INT DEFAULT 3,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uniq_member` (`gang_id`, `identifier`),
  CONSTRAINT `fk_member_gang` FOREIGN KEY (`gang_id`) REFERENCES `gc_gangs` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Gang invites table
CREATE TABLE IF NOT EXISTS `gc_gang_invites` (
  `id` INT NOT NULL AUTO_INCREMENT,
  `gang_id` INT NOT NULL,
  `identifier` VARCHAR(64) NOT NULL,
  `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  INDEX `idx_inv_identifier` (`identifier`),
  CONSTRAINT `fk_inv_gang` FOREIGN KEY (`gang_id`) REFERENCES `gc_gangs` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Gang logs table
CREATE TABLE IF NOT EXISTS `gc_gang_logs` (
  `id` INT NOT NULL AUTO_INCREMENT,
  `gang_id` INT NOT NULL,
  `entry` TEXT NOT NULL,
  `created_at` TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  CONSTRAINT `fk_log_gang` FOREIGN KEY (`gang_id`) REFERENCES `gc_gangs` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Special zone persistence table (12h ownership + hold contest state)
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

-- =====================================================
-- UPDATE EXISTING TABLES (add missing columns)
-- =====================================================

-- Add online status column to gc_gang_members if it doesn't exist
ALTER TABLE `gc_gang_members`
ADD COLUMN IF NOT EXISTS `online` TINYINT(1) DEFAULT 0;

-- Add bank column to gc_gangs if it doesn't exist (alternative to cash column)
ALTER TABLE `gc_gangs`
ADD COLUMN IF NOT EXISTS `bank` INT DEFAULT 0;

-- =====================================================
-- CREATE PERMISSIONS TABLES (for the Gang System v2)
-- =====================================================

-- Gang ranks permissions table
CREATE TABLE IF NOT EXISTS `gc_gang_ranks` (
  `id` INT NOT NULL AUTO_INCREMENT,
  `gang_id` INT NOT NULL,
  `rank` INT NOT NULL,
  `permissions` JSON NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uniq_rank` (`gang_id`, `rank`),
  CONSTRAINT `fk_rank_gang_perm` FOREIGN KEY (`gang_id`) REFERENCES `gc_gangs` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- =====================================================
-- INSERT DEFAULT RANK PERMISSIONS (Optional)
-- These will be managed by the system, but here's a template
-- =====================================================

/*
-- Example: Insert default rank permissions (only insert if no permissions exist)
INSERT IGNORE INTO `gc_gang_ranks` (`gang_id`, `rank`, `permissions`)
SELECT
  g.id as gang_id,
  ranks.rank_level,
  ranks.default_perms
FROM `gc_gangs` g
CROSS JOIN (
  SELECT 1 as rank_level, '{"invite":true,"set_freq":true,"set_ranks":true,"manage_storage":true,"start_mission":true,"capture_zone":true,"withdraw":true,"deposit":true}' as default_perms
  UNION ALL
  SELECT 2, '{"invite":true,"set_freq":true,"set_ranks":false,"manage_storage":true,"start_mission":true,"capture_zone":true,"withdraw":true,"deposit":false}' as default_perms
  UNION ALL
  SELECT 3, '{"invite":false,"set_freq":false,"set_ranks":false,"manage_storage":false,"start_mission":true,"capture_zone":true,"withdraw":false,"deposit":false}' as default_perms
  UNION ALL
  SELECT 4, '{"invite":false,"set_freq":false,"set_ranks":false,"manage_storage":false,"start_mission":false,"capture_zone":true,"withdraw":false,"deposit":false}' as default_perms
) ranks;
*/

-- =====================================================
-- VERIFICATION QUERIES (optional - run these manually)
-- =====================================================

/*
-- Check if all tables exist
SHOW TABLES LIKE 'gc_%';

-- Check gc_gang_members structure
DESCRIBE gc_gang_members;

-- Check gc_gang_ranks structure
DESCRIBE gc_gang_ranks;

-- List all gangs
SELECT * FROM gc_gangs;

-- Check database status
SELECT
  (SELECT COUNT(*) FROM gc_gangs) as total_gangs,
  (SELECT COUNT(*) FROM gc_gang_members) as total_members,
  (SELECT COUNT(*) FROM gc_gang_ranks) as total_permissions;
*/

-- =====================================================
-- SUCCESS MESSAGE
-- =====================================================

-- This query will show if the migration was successful
SELECT
  '✅ Gang System Database Migration Complete!' as 'Status',
  (SELECT COUNT(*) FROM information_schema.tables WHERE table_schema = DATABASE() AND table_name LIKE 'gc_%') as 'Gang Tables Created',
  NOW() as 'Migration Timestamp';
