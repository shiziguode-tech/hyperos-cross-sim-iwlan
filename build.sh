#!/bin/sh
# Rebuild xsim.jar from src/Main.java
# Needs: JDK 17+, Android platform android.jar, build-tools d8
# Set ANDROID_JAR and D8 to your paths.
set -e
: "${ANDROID_JAR:?set ANDROID_JAR=/path/to/android.jar}"
: "${D8:?set D8=/path/to/d8}"
javac -cp "$ANDROID_JAR" -d out src/Main.java
"$D8" --lib "$ANDROID_JAR" --output xsim.jar out/Main.class
echo "built xsim.jar"
