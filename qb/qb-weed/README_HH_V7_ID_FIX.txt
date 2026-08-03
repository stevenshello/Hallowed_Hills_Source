HH v7 id/AUTO_INCREMENT fix

Your server log showed:
  Field 'id' doesn't have a default value

That means the existing SQL table house_plants was created with id NOT NULL but not AUTO_INCREMENT.
The INSERT was valid, but MySQL refused it because id had no automatic value.

This v7 resource now auto-checks and tries to repair the table on resource start:
  ALTER TABLE `house_plants` MODIFY COLUMN `id` int(11) NOT NULL AUTO_INCREMENT;

If your database user does not have ALTER permission, run this manually in HeidiSQL/phpMyAdmin/txAdmin database console:

ALTER TABLE `house_plants` MODIFY COLUMN `id` int(11) NOT NULL AUTO_INCREMENT;

Then restart qb-weed and plant again.

Also included: insert is now pcall-wrapped, so if SQL fails again the seed should refund instead of hard-erroring.
