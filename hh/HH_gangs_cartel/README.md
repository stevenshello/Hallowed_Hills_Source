# Gang System - Setup Guide

**Author**: https://haunteddreams.fun/hdrp/ (Dethkneel, ghost)

## 🎮 Features

- ✅ **Modern UI** - Beautiful, responsive gang management interface
- ✅ **RP Name Invites** - Invite players by roleplay name (not server ID)
- ✅ **Kick/Leave System** - Rank-based member management with permissions
- ✅ **Gang Bank** - Deposit/withdraw money with proper access controls
- ✅ **Rank Permissions** - Customizable permissions for different ranks
- ✅ **Member Management** - Promote/demote members with hierarchy controls
- ✅ **Online Status** - Real-time online/offline member indicators
- ✅ **Task Progress** - Visual progress bars for becoming official
- ✅ **Radio Frequency** - Set gang radio frequencies

## 📋 Installation Steps

### 1. Database Setup

**EASY METHOD (Recommended):**
1. Start XAMPP Control Panel
2. Start Apache (green) and MySQL (green)
3. Go to your gang resource folder
4. **Double-click**: `setup_database.bat`
5. Wait for success confirmation

**MANUAL METHOD (Alternative):**
If the batch file doesn't work, run these SQL queries in phpMyAdmin:

```sql
-- Add online status tracking
ALTER TABLE `gc_gang_members` ADD COLUMN IF NOT EXISTS `online` TINYINT(1) DEFAULT 0;

-- Create permissions table
CREATE TABLE IF NOT EXISTS `gc_gang_ranks` (
  `id` INT NOT NULL AUTO_INCREMENT,
  `gang_id` INT NOT NULL,
  `rank` INT NOT NULL,
  `permissions` JSON NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uniq_rank` (`gang_id`, `rank`),
  CONSTRAINT `fk_rank_gang` FOREIGN KEY (`gang_id`) REFERENCES `gc_gangs` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
```

### 2. Start Your Server

1. Add the resource to your server.cfg
2. Restart your FiveM server
3. Use `/gang` command in-game

## ⚙️ Configuration

### Database Configuration
Edit `database_config.txt` if your XAMPP setup is different:

```txt
HOST=localhost          # Usually localhost
USER=root              # Usually root
PASSWORD=              # Usually blank for XAMPP
DATABASE=qbcore        # Your QBCore database name
PORT=3306             # Usually 3306
```

### Script Configuration
Edit `config.lua` for gameplay settings:
- Gang creation costs
- Mission rewards
- Rank permissions
- Zone settings

## 🚨 Troubleshooting

### Batch File Issues

**"MySQL executable not found"**
1. Check XAMPP installation path
2. Try adding MySQL to Windows PATH
3. Use manual method with phpMyAdmin

**"Cannot connect to MySQL"**
1. Make sure XAMPP MySQL is running
2. Check database exists
3. Verify password (usually blank)

### In-Game Issues

**"/gang command not working"**
1. Database setup is incomplete
2. QBCore not loaded properly
3. Resource start order wrong

**"UI not showing"**
1. Check browser console
2. Verify HTML/JS files loaded
3. Check for JavaScript errors

## 🎯 Usage

### Basic Commands
- `/gang` - Open gang management interface
- `/gangui` - Alternative alias

### Gang Leader Features
- Invite players (by RP name)
- Kick members
- Set member ranks
- Manage bank account
- Configure permissions

### All Members
- View member list
- See online status
- Set radio frequency
- View gang tasks

## 📝 Support

If you encounter issues:
1. Check server console for errors
2. Verify database setup completed
3. Ensure all files are properly uploaded
4. Test with a fresh QBCore installation

## 🏆 Features in Detail

### Permission System
Ranks include customizable permissions:
- `invite` - Invite new members
- `kick` - Remove members
- `set_ranks` - Change member ranks
- `withdraw` - Access gang bank
- `deposit` - Add money to gang bank
- `capture_zone` - Capture territory
- `start_mission` - Launch missions
- `set_freq` - Change radio frequency

### Bank System
- Deposit money from personal account
- Withdraw from gang funds
- Permission-based access control
- Transaction logging

## 🎨 Customization

### UI Styling
Edit `html/style.css` for custom themes:
- Colors, gradients, and themes
- Responsive breakpoints
- Animation speeds
- Layout modifications

### Gameplay Features
Modify `config.lua` for:
- Gang creation costs
- Mission rewards
- Territory capture settings
- Default rank permissions

---

**Happy Ganging! 🎮**
