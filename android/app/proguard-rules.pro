# Keep AndroidX Room & WorkManager (pulled by Google Mobile Ads SDK) under R8 full mode
-keep class * extends androidx.room.RoomDatabase {
    <init>();
}
-keep class androidx.work.** { *; }
-keep class androidx.room.** { *; }
-keep class androidx.startup.** { *; }

# Keep Google Play Billing & Google Mobile Ads reflection classes
-keep class com.android.billingclient.** { *; }
-keep class com.google.android.gms.ads.** { *; }
-keep class com.google.ads.** { *; }
-dontwarn com.google.android.gms.**
