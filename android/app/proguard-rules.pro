# Flutter/Firebase ProGuard rules
-keep class com.google.firebase.** { *; }
-keep class com.google.android.gms.** { *; }
-keep class io.flutter.** { *; }
-dontwarn com.google.firebase.**
-dontwarn com.google.android.gms.**

# Keep models and data classes if you use JSON serialization
-keep class com.americanburger.americanburger_app.features.**.models.** { *; }

# Fix R8 missing Play Core classes
-dontwarn com.google.android.play.core.**
-keep class com.google.android.play.core.** { *; }
