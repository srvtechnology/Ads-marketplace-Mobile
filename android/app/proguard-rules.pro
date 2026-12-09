# Flutter & R8 ProGuard rules for release builds

# Pusher Java Client & Gson reflection
-keep class com.pusher.client.** { *; }
-keepattributes Signature,InnerClasses,EnclosingMethod
-keepclassmembers,allowobfuscation class * {
  @com.google.gson.annotations.SerializedName <fields>;
}

# uCrop (image_cropper)
-dontwarn com.yalantis.ucrop**
-keep class com.yalantis.ucrop** { *; }

# SLF4J optional static binder (referenced by Pusher / transitive deps)
-dontwarn org.slf4j.impl.StaticLoggerBinder
