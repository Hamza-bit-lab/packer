# Release shrinking (R8) rules.

# The Google Mobile Ads SDK pulls in WorkManager, which creates its Room
# database by reflection (WorkDatabase_Impl). R8 strips that class and the app
# crashes at startup, so keep Room databases and WorkManager internals.
-keep class * extends androidx.room.RoomDatabase { *; }
-keep class androidx.work.impl.WorkDatabase_Impl { *; }
-keep class androidx.work.** { *; }
-dontwarn androidx.work.**
