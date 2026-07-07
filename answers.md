# ENCE 216 — Practical B Answers (PrintPoint Ledger)

**Emmanuel Oware Junior Asirifi · Index No. 2425400692 · BCE Group A, Level 200**

## Why must `_refresh()` call `setState()` even though the database already has the new data?

The database and the widget are two separate worlds: SQLite holds the new rows on disk, but the widget is still displaying `_jobs`, an in-memory copy of an **old** query result. Writing to the database does not notify Flutter of anything — no rebuild is scheduled, so the screen keeps showing the stale frame. `_refresh()` re-queries the table and then calls `setState()`, whose whole job is to mark the widget dirty so `build()` runs again with the fresh list. Without it the data would be safely saved but the user would never see it (the "list never updates" symptom in Section 5 of the brief).

## Checkpoint 1 — database creation

Awaiting `JobStore.instance.database` in `main()` (after `WidgetsFlutterBinding.ensureInitialized()`) runs `openDatabase()`, which creates `print_ledger.db` and runs `onCreate` the very first time. No error on launch = the file and the `jobs` table exist on the device.

## Migration challenge — how records survive the upgrade

Version 1 of the schema had no `phone` column. The database is now opened with `version: 2`; a device that still has the v1 file triggers `onUpgrade(oldVersion: 1, newVersion: 2)`, which runs `ALTER TABLE jobs ADD COLUMN phone TEXT`. `ALTER TABLE ... ADD COLUMN` changes the table definition in place, so every existing row is kept and simply gets `NULL` in the new column. Fresh installs never see `onUpgrade` — `onCreate` builds the v2 schema directly.
