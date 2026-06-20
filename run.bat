@echo off
cd /d "%~dp0"
echo Starting Air Hockey on Chrome...
echo (The first build may take a little while.)
flutter run -d chrome
pause
