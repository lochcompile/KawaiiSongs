# Spotify App Remote: o kit acha o app do Spotify criando o
# ReleaseSpotifyLocator pelo nome (reflexão). O R8 apagava o construtor dele,
# e o kit dizia "Spotify não instalado". Mantém tudo do Spotify inteiro
# (também os tipos que ele lê do JSON e o login).
-keep class com.spotify.** { *; }
-keep interface com.spotify.** { *; }
-keepclassmembers class com.spotify.** { <init>(...); }
-keep class de.minimalme.spotify_sdk.** { *; }
-dontwarn com.spotify.**
-dontwarn com.fasterxml.jackson.**
