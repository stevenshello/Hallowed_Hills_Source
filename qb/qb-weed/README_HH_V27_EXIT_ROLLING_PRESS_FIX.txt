HH v27: Lab exit, rolling station, and wax press output fix

Changes:
- Added an E-key lab exit inside the marijuana processing interior.
  Default inside exit: 1066.3100, -3183.4500, -39.1635, 92.0
  Default outside destination: 2224.3700, 5577.1600, 53.8400, 92.0
  Change QBWeed.LabExit.OutsideCoords in config.lua to your exact outside door.
- Removed the old breeding-station use from the lab workflow. Plant breeding still happens by real pollination.
- Converted the old breeding-station coordinates into a rolling station:
  1036.7397, -3205.0166, -38.1722, 334.0591
  It opens solos-jointroll if the resource is running.
- Wax press now uses mixed 1oz/1g bags more safely, tries a plain item add if metadata output fails, and refunds consumed inputs if output fails.
- Added /weedexitlab, /weedrollstation, and /weedpressdebug.

Install:
1. Replace resources/[qb]/qb-weed/ with this folder.
2. refresh
3. restart qb-weed

Commands:
/weedstations - distance check for processing, press, rolling station, and exit
/weedprocess - open processing menu near the table
/weedpress - open wax press near the press
/weedpressdebug - show available grams and wax carry check
/weedrollstation - open rolling station near the station
/weedexitlab - exit the lab near the exit point
