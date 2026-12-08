@echo off
setlocal EnableExtensions DisableDelayedExpansion
chcp 65001 >nul
title HEADLESS WINDOWS ENGINE V1.0
set "ROOT=%ProgramData%\HeadlessEngine"
set "LOG=%ROOT%\health.log"
if /i "%~1"=="health" goto HEALTH
if /i "%~1"=="boot" goto BOOT
:MENU
cls
echo HEADLESS WINDOWS ENGINE V1.0
echo  1. Configure RDP (private LAN)
echo  2. Install OpenSSH server
echo  3. Install ADB and scrcpy
echo  4. Install VNC server (manual configuration required)
echo  5. Install private VPN client
echo  6. Enable startup and watchdog
echo  7. Diagnostics and connection details
echo  8. Android devices / shell
echo  9. Android screen mirroring
echo 10. USB tethering instructions
echo 11. Development tools inventory
echo 12. Security audit
echo 13. Backup Documents to external drive
echo 14. Prevent sleep on AC
echo 15. Remove scheduled automation
echo 16. Restart Windows
echo  0. Exit
set "OPT="
set /p "OPT=Select: "
if "%OPT%"=="1" goto RDP
if "%OPT%"=="2" goto SSH
if "%OPT%"=="3" goto ADB
if "%OPT%"=="4" goto VNC
if "%OPT%"=="5" goto VPN
if "%OPT%"=="6" goto AUTO
if "%OPT%"=="7" goto DIAG
if "%OPT%"=="8" goto ANDROID
if "%OPT%"=="9" goto MIRROR
if "%OPT%"=="10" goto USB
if "%OPT%"=="11" goto DEV
if "%OPT%"=="12" goto SECURITY
if "%OPT%"=="13" goto BACKUP
if "%OPT%"=="14" goto POWER
if "%OPT%"=="15" goto REMOVE
if "%OPT%"=="16" goto RESTART
if "%OPT%"=="0" exit /b
 goto MENU
:RDP
call :ADMIN || goto WAIT
choice /m "Enable authenticated RDP on private local subnet"
if errorlevel 2 goto WAIT
reg add "HKLM\SYSTEM\CurrentControlSet\Control\Terminal Server\WinStations\RDP-Tcp" /v UserAuthentication /t REG_DWORD /d 1 /f || goto WAIT
reg add "HKLM\SYSTEM\CurrentControlSet\Control\Terminal Server" /v fDenyTSConnections /t REG_DWORD /d 0 /f || goto WAIT
netsh advfirewall firewall delete rule name="Headless RDP LAN" >nul 2>&1
netsh advfirewall firewall add rule name="Headless RDP LAN" dir=in action=allow protocol=TCP localport=3389 profile=private remoteip=localsubnet
sc start TermService
ipconfig
goto WAIT
:SSH
call :ADMIN || goto WAIT
choice /m "Install SSH server and enable private LAN access"
if errorlevel 2 goto WAIT
dism /online /Add-Capability /CapabilityName:OpenSSH.Server~~~~0.0.1.0 || goto WAIT
netsh advfirewall firewall set rule name="OpenSSH-Server-In-TCP" new enable=no
netsh advfirewall firewall delete rule name="Headless SSH LAN" >nul 2>&1
netsh advfirewall firewall add rule name="Headless SSH LAN" dir=in action=allow protocol=TCP localport=22 profile=private remoteip=localsubnet
sc config sshd start= auto
sc start sshd
goto WAIT
:ADB
winget install --id Google.PlatformTools -e
winget install --id Genymobile.scrcpy -e
echo Reopen CMD to refresh PATH.
goto WAIT
:VNC
winget search TightVNC
echo Install a trusted VNC server from its official distribution.
echo Configure authentication and private-network access before enabling its service.
goto WAIT
:VPN
winget install --id Tailscale.Tailscale -e
echo Sign in to your own VPN account and authorize both devices.
goto WAIT
:AUTO
call :ADMIN || goto WAIT
choice /m "Register startup and periodic health tasks"
if errorlevel 2 goto WAIT
if not exist "%ROOT%" mkdir "%ROOT%"
copy /y "%~f0" "%ROOT%\engine.cmd" || goto WAIT
icacls "%ROOT%" /inheritance:r /grant:r "*S-1-5-18:(OI)(CI)F" "*S-1-5-32-544:(OI)(CI)F" || goto WAIT
schtasks /create /tn "HeadlessEngineBoot" /tr "\"%ROOT%\engine.cmd\" boot" /sc onstart /ru SYSTEM /rl HIGHEST /f
schtasks /create /tn "HeadlessEngineHealth" /tr "\"%ROOT%\engine.cmd\" health" /sc minute /mo 15 /ru SYSTEM /rl HIGHEST /f
goto WAIT
:BOOT
:HEALTH
if not exist "%ROOT%" mkdir "%ROOT%"
if exist "%LOG%" for %%F in ("%LOG%") do if %%~zF GTR 5242880 move /y "%LOG%" "%ROOT%\health.old.log" >nul
(
echo ==== %date% %time% ====
hostname
ipconfig
sc query TermService
sc query sshd
fsutil volume diskfree C:
) >> "%LOG%" 2>&1
rem Recover only services explicitly configured for automatic startup.
for %%S in (TermService sshd) do (
 sc qc %%S | findstr /i "AUTO_START" >nul && sc start %%S >> "%LOG%" 2>&1
)
exit /b
:DIAG
hostname
whoami
ipconfig /all
systeminfo
sc query TermService
sc query sshd
netstat -ano | findstr ":3389 :5900 :22"
where nvidia-smi >nul 2>&1 && nvidia-smi
fsutil volume diskfree C:
goto WAIT
:ANDROID
adb devices -l
echo Authorize USB debugging on your own phone.
choice /m "Open Android shell"
if not errorlevel 2 adb shell
goto WAIT
:MIRROR
start "" scrcpy
goto WAIT
:USB
echo Connect a data-capable USB cable.
echo On Android enable USB tethering under network settings.
echo Use ipconfig to identify the new Windows adapter and address.
echo Test access before relying on tethering. Android support varies.
ipconfig
goto WAIT
:DEV
for %%T in (python uv conda node npm git rustc cargo wsl docker) do where %%T 2>nul
wsl --list --verbose
goto WAIT
:SECURITY
netsh advfirewall show allprofiles
netsh advfirewall firewall show rule name="Headless RDP LAN"
netsh advfirewall firewall show rule name="Headless SSH LAN"
reg query "HKLM\SYSTEM\CurrentControlSet\Control\Terminal Server\WinStations\RDP-Tcp" /v UserAuthentication
sc query WinDefend
manage-bde -status
netstat -ano
goto WAIT
:BACKUP
set "DEST="
set /p "DEST=Existing backup directory (example E:\Backup): "
if not defined DEST goto WAIT
if not exist "%DEST%\" goto WAIT
robocopy "%USERPROFILE%\Documents" "%DEST%\Documents" /E /XJ /R:2 /W:2
 goto WAIT
:POWER
call :ADMIN || goto WAIT
powercfg /change standby-timeout-ac 0
powercfg /change hibernate-timeout-ac 0
goto WAIT
:REMOVE
call :ADMIN || goto WAIT
schtasks /delete /tn "HeadlessEngineBoot" /f
schtasks /delete /tn "HeadlessEngineHealth" /f
goto WAIT
:RESTART
choice /m "Restart Windows now (verify remote access first)"
if errorlevel 2 goto WAIT
shutdown /r /t 30
goto WAIT
:ADMIN
fltmc >nul 2>&1
if errorlevel 1 (
 echo Run this CMD file as Administrator.
 exit /b 1
)
exit /b 0
:WAIT
pause
goto MENU
