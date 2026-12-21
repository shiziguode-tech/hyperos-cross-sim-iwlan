@echo off
setlocal
rem Usage: restore.bat [SUB_ID] [SLOT_ID]   defaults: subId=5 slot=1
set SUB_ID=%1
if "%SUB_ID%"=="" set SUB_ID=5
set SLOT_ID=%2
if "%SLOT_ID%"=="" set SLOT_ID=1
cd /d "%~dp0.."
if not exist xsim.jar cd /d "%~dp0"
if not exist xsim.jar (
  echo xsim.jar not found next to this script or in its parent folder.
  pause
  exit /b 1
)
if exist adb.exe (set ADB=adb.exe) else (set ADB=adb)
echo == step 1: write cross_sim_calling_enabled=1 (subId %SUB_ID%) ==
%ADB% push xsim.jar /data/local/tmp/xsim.jar
%ADB% shell CLASSPATH=/data/local/tmp/xsim.jar app_process / Main %SUB_ID%
echo.
echo == step 2: ciwlan enable slot %SLOT_ID% ==
%ADB% shell cmd phone ciwlan enable -s %SLOT_ID%
timeout /t 20 /nobreak >nul
echo.
echo == step 3: IWLAN check ==
%ADB% shell dumpsys connectivity | findstr /i "IWLAN"
echo.
echo If MOBILE[IWLAN] CONNECTED shows above, SIM2 is back online.
echo If nothing shows: open Shizuku + Pixel IMS, toggle backup calling
echo off and on for SIM2, then run this file again.
pause
