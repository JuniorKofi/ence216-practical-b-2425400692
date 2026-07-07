# PrintPoint Ledger — Persistent Job Records

**ENCE 216 — Mobile Application Development · Practical B: SQLite with Flutter**

| | |
|---|---|
| **Name** | Emmanuel Oware Junior Asirifi |
| **Index Number** | 2425400692 |
| **Class** | BCE Group A, Level 200 |
| **Lecturer** | Mark Kofi Amoani Mensah |

A continuation of Practical A's unique theme: Practical A counted a print job on
screen and lost it on restart; Practical B writes every finished job into a local
SQLite database (`print_ledger.db`) so the ledger **survives a full app restart**.
Instead of student records, the app manages **print-shop job records**: ticket
number (unique), customer, service, pages, and an optional phone number added by
a schema migration.

## Run it

```bash
# from this folder — generates the platform folders once
flutter create . --project-name print_ledger
flutter pub get
flutter run
```

Works on an Android emulator/device **and** on Windows desktop — `main()` swaps in
`sqflite_common_ffi` on desktop, which is the fix for the
`databaseFactory not initialized` error mentioned in the brief.

## What's demonstrated

| Requirement | Where |
|---|---|
| `sqflite` + `path` dependencies | [pubspec.yaml](pubspec.yaml) |
| Model with `toMap()` / `fromMap()` | [lib/print_job.dart](lib/print_job.dart) (plus a `copyWith` helper) |
| Singleton helper, `openDatabase()` + `onCreate` | `JobStore` in [lib/job_store.dart](lib/job_store.dart) |
| All four CRUD operations | `addJob`, `jobs`, `updateJob`, `removeJob` — all via `whereArgs`, never string interpolation |
| Await-then-setState refresh + `mounted` guard | `_refresh()` in [lib/main.dart](lib/main.dart) |
| Persistence across full restart | records reload from the DB in `initState()` |
| UNIQUE constraint handled | `ConflictAlgorithm.abort` + caught `DatabaseException` shows a "ticket already exists" SnackBar |
| **Challenge 1** — search in the database | `jobs(search: ...)` uses `customer LIKE ? OR ticketNo LIKE ?` |
| **Challenge 2** — statistics via `rawQuery` | `serviceBreakdown()` with `GROUP BY service`, shown in a dialog (insights icon) |
| **Challenge 3** — migration v1 → v2 | `version: 2` + `onUpgrade` runs `ALTER TABLE jobs ADD COLUMN phone TEXT` without losing rows |

## UI differences from the sample brief

- Add/edit uses an **AlertDialog with a validated `Form`** (required fields, numeric check) instead of a bottom sheet.
- Delete is **swipe-to-dismiss** with a confirm dialog instead of long-press.
- Service is picked from a **dropdown** matching the Practical A catalogue.

## Tests

`flutter test` runs a real CRUD round trip against SQLite (via the FFI factory):
insert, query, LIKE search, update, duplicate-ticket rejection, GROUP BY stats,
and delete.

## Submission

- Repo name: `ence216-practical-b-<indexnumber>`
- `screenshots/` must include the Checkpoint 3 shot: the populated list **after a full restart**
- `answers.md` explains why `_refresh()` must call `setState()`
