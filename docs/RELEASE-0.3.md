# v0.3 — Mobile library
- App-private copies of imported audio using path_provider. No web build in this stage.
- Local versioned JSON catalog, queued writes; favorites, recent IDs, and positions survive restart.
- Positions checkpoint roughly every five seconds, on source changes and lifecycle transitions; abrupt process termination can lose the latest seconds.
- Resume a saved source after it loads. Sleep timer pauses the current source while the Dart process is running; background OS behavior not yet guaranteed.
- Dedicated Explore destination; empty editorial categories are honest placeholders.
- Imports make copies and use additional local storage; duplicates, deleting files and orphan cleanup remain future work.
- Old v0.2 session-only entries must be re-imported. No user account or cloud setup.
- Tests added for persistence and phone navigation, not yet executed in connector environment.
- Next: robust mobile background service/lock-screen integration, delete/rename, downloads, cloud catalog, accessibility and device testing.
