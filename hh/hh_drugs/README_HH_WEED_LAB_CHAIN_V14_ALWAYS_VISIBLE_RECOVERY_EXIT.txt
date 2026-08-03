Hallowed Hills - hh_drugs v14 Weed Lab Always-Visible Recovery Exit
=====================================================================

Why v13 failed:
- The bucket-0 emergency marker was displayed only when the client statebag said hhProcessBucket == 0.
- A routing glitch can put the real player in bucket 0 while that statebag is still stale at the lab bucket.
- In that state, the only exit was hidden.

Changed:
- The weed lab recovery exit marker is always eligible at the physical interior exit coordinates.
- It no longer depends on a client bucket/statebag value to be visible.
- Pressing E requests a server-validated escape only while physically near the weed lab interior exit.
- The server accepts recovery from bucket 0, the standard lab bucket, or a stale/broken instance bucket.
- Private-shell returns are preserved rather than dumping a valid private-lab player into public world.

Includes all v12 all-strain lab processing and wax-use work.

Install:
1. Replace your existing hh_drugs resource folder with this folder.
2. Run: restart hh_drugs
3. Reconnect once so the updated client exit-marker script is loaded.
