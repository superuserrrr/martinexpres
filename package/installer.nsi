Unicode True
!include "MUI2.nsh"
!include "x64.nsh"
Name "MARTIN EXPRES"
OutFile "../builds/MARTIN-EXPRES-Instalador.exe"
InstallDir "$LOCALAPPDATA\Programs\MartinExpres"
RequestExecutionLevel user
SetCompressor /SOLID zlib
SetOverwrite on
VIProductVersion "0.5.0.0"
VIAddVersionKey "ProductName" "MARTIN EXPRES"
VIAddVersionKey "FileDescription" "Instalador de MARTIN EXPRES"
VIAddVersionKey "FileVersion" "0.5.0"
VIAddVersionKey "LegalCopyright" "MARTIN EXPRES"
!define MUI_ICON "Panot.ico"
!define MUI_UNICON "Panot.ico"
!define MUI_ABORTWARNING
!define MUI_WELCOMEPAGE_TITLE "¡Bienvenido a MARTIN EXPRES!"
!define MUI_WELCOMEPAGE_TEXT "Coloca desvíos y estaciones, elige tu tren y viaja de Barcelona a Cornellà. El juego funciona sin Internet.$\r$\n$\r$\nSe guardará un acceso directo en tu escritorio."
!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "Spanish"

Function .onInit
  ${IfNot} ${RunningX64}
    MessageBox MB_OK "Este juego necesita Windows de 64 bits."
    Abort
  ${EndIf}
FunctionEnd

!define APPKEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\MartinExpres"
Section "Juego"
  SetShellVarContext current
  SetOutPath "$INSTDIR"
  File "../builds/Portable/MARTIN EXPRES.exe"
  File "../builds/Portable/MARTIN EXPRES.pck"
  File "../builds/Portable/LEEME.txt"
  SetOutPath "$INSTDIR\licenses"
  File "../builds/Portable/licenses/*.txt"
  SetOutPath "$INSTDIR"
  WriteUninstaller "$INSTDIR\Desinstalar.exe"
  CreateShortcut "$DESKTOP\MARTIN EXPRES.lnk" "$INSTDIR\MARTIN EXPRES.exe"
  CreateShortcut "$SMPROGRAMS\MARTIN EXPRES.lnk" "$INSTDIR\MARTIN EXPRES.exe"
  WriteRegStr HKCU "${APPKEY}" "DisplayName" "MARTIN EXPRES"
  WriteRegStr HKCU "${APPKEY}" "UninstallString" '"$INSTDIR\Desinstalar.exe"'
  WriteRegStr HKCU "${APPKEY}" "DisplayIcon" "$INSTDIR\MARTIN EXPRES.exe"
  WriteRegStr HKCU "${APPKEY}" "DisplayVersion" "0.5.0"
  WriteRegDWORD HKCU "${APPKEY}" "NoModify" 1
  WriteRegDWORD HKCU "${APPKEY}" "NoRepair" 1
SectionEnd

Section "Uninstall"
  SetShellVarContext current
  Delete "$DESKTOP\MARTIN EXPRES.lnk"
  Delete "$SMPROGRAMS\MARTIN EXPRES.lnk"
  Delete "$INSTDIR\MARTIN EXPRES.exe"
  Delete "$INSTDIR\MARTIN EXPRES.pck"
  Delete "$INSTDIR\LEEME.txt"
  Delete "$INSTDIR\licenses\godot-LICENSE.txt"
  Delete "$INSTDIR\licenses\godot-COPYRIGHT.txt"
  Delete "$INSTDIR\licenses\Fredoka-LICENSE.txt"
  Delete "$INSTDIR\licenses\NSIS.txt"
  Delete "$INSTDIR\licenses\VOICE-LICENSE.txt"
  RMDir "$INSTDIR\licenses"
  Delete "$INSTDIR\Desinstalar.exe"
  RMDir "$INSTDIR"
  DeleteRegKey HKCU "${APPKEY}"
SectionEnd
