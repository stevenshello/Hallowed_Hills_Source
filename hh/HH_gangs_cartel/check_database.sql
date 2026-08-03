-- Database Check for Gang System Setup
-- Run this in phpMyAdmin or MySQL Workbench to verify your database

-- 1. Check if the database exists
SELECT SCHEMA_NAME FROM INFORMATION_SCHEMA.SCHEMATA WHERE SCHEMA_NAME = 'qbcore';

-- 2. If it exists, use the database
USE qbcore;

-- 3. Show all tables
SHOW TABLES;

-- 4. Check if gang tables exist
SELECT
    CASE
        WHEN COUNT(*) > 0 THEN '✅ Gang system tables found'
        ELSE '❌ Gang system tables not found'
    END as status
FROM information_schema.tables
WHERE table_schema = 'qbcore'
AND table_name LIKE 'gc_%';

-- 5. Show gang tables if they exist
SELECT TABLE_NAME as 'Gang Tables'
FROM information_schema.tables
WHERE table_schema = 'qbcore'
AND table_name LIKE 'gc_%';

-- 6. Check gc_gang_members table structure
DESCRIBE gc_gang_members;

-- 7. Check gc_gang_ranks table structure (if exists)
SELECT
    CASE
        WHEN COUNT(*) > 0 THEN '❌ gc_gang_ranks table needs to be created'
        ELSE '✅ gc_gang_ranks table exists'
    END as rank_table_status
FROM information_schema.tables
WHERE table_schema = 'qbcore'
AND table_name = 'gc_gang_ranks';
