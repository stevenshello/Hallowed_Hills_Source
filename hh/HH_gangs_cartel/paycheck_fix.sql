-- =====================================================
-- GANG SYSTEM PAYCHECK DATABASE FIX
-- =====================================================
-- Run this file in phpMyAdmin in your qbcore database
-- (Tables are referenced without database prefix)

-- =====================================================
-- ADD MISSING COLUMNS TO EXISTING TABLES
-- =====================================================

-- Add missing columns to gc_gangs table
ALTER TABLE `gc_gangs`
ADD COLUMN IF NOT EXISTS `zone_income_total` INT DEFAULT 0,
ADD COLUMN IF NOT EXISTS `bank` INT DEFAULT 0;

-- Add missing column to gc_gang_members table
ALTER TABLE `gc_gang_members`
ADD COLUMN IF NOT EXISTS `online` TINYINT(1) DEFAULT 0;

-- =====================================================
-- CREATE MISSING PERMISSIONS TABLE
-- =====================================================

-- Create gc_gang_ranks table if it doesn't exist
CREATE TABLE IF NOT EXISTS `gc_gang_ranks` (
  `id` INT NOT NULL AUTO_INCREMENT,
  `gang_id` INT NOT NULL,
  `rank` INT NOT NULL,
  `permissions` JSON NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uniq_rank` (`gang_id`, `rank`),
  CONSTRAINT `fk_rank_gang` FOREIGN KEY (`gang_id`) REFERENCES `gc_gangs` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- =====================================================
-- VERIFICATION QUERIES
-- =====================================================

-- Check if all columns exist
-- DESCRIBE gc_gangs;
-- DESCRIBE gc_gang_members;
-- DESCRIBE gc_gang_ranks;

-- =====================================================
-- SUCCESS MESSAGE
-- =====================================================

SELECT
  '✅ Gang Paycheck System Database Fix Complete!' as 'Status',
  NOW() as 'Fixed Timestamp';

-- =====================================================
-- WHAT THIS FIXES:
-- =====================================================
-- ✓ Paycheck system database errors
-- ✓ Zone income tracking column
-- ✓ Bank balance updates
-- ✓ Member online status
-- ✓ Permissions/ranks table
-- =====================================================
