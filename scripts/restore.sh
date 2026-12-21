#!/bin/sh
# Usage: ./restore.sh [SUB_ID] [SLOT_ID]   defaults: subId=5 slot=1
SUB_ID="${1:-5}"
SLOT_ID="${2:-1}"
cd "$(dirname "$0")/.." || exit 1
adb push xsim.jar /data/local/tmp/xsim.jar
adb shell CLASSPATH=/data/local/tmp/xsim.jar app_process / Main "$SUB_ID"
adb shell cmd phone ciwlan enable -s "$SLOT_ID"
sleep 20
adb shell dumpsys connectivity | grep -i IWLAN
echo "If MOBILE[IWLAN] CONNECTED shows above, cross-SIM calling is online."
