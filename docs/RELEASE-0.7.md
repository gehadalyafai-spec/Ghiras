# 0.7 — Experimental native background playback
Pinned just_audio_background 0.0.1-beta.17. Source metadata uses MediaItem on supported mobile builds when enabled. Existing plain Flutter run and Windows playback stay on the normal path.
Android: Run-Mobile.cmd performs idempotent manifest setup, keeps a backup, refuses customized launcher activity, then passes GHIRAS_BACKGROUND_AUDIO=true. It does not modify Gradle, Flutter, SDK, or the app data.
iOS: add audio to UIBackgroundModes (preserve existing array entries); run with the same define on a Mac. See https://pub.dev/packages/just_audio_background.
Check on actual Android: play a local file, press Home, lock screen, verify media notification and pause/resume/seek, reconnect headset, return to player and verify timer. Battery restrictions and process termination can affect playback. No guarantees after force-stop. Test release APK as well.
No claim of successful Android or iOS build yet; package is beta. To restore original manifest copy AndroidManifest.xml.ghiras-backup over AndroidManifest.xml; plain flutter run does not initialize background integration.
