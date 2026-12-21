Unicode True
!include "MUI2.nsh"
!include "x64.nsh"
; Optional Windows release with a verified publisher identity in the Windows store.
; A failed signature or trust check must fail the build, including the uninstaller.
!ifdef SIGN_RELEASE
  !system 'python "sign_windows.py" "../builds/Portable/MARTIN EXPRES.exe"' = 0
  !uninstfinalize 'python "sign_windows.py" "%1"' = 0
  !finalize 'python "sign_windows.py" "%1"' = 0
!endif
Name "MARTIN EXPRES"
OutFile "../builds/MARTIN-EXPRES-Instalador.exe"
InstallDir "$LOCALAPPDATA\Programs\MartinExpres"
RequestExecutionLevel user
SetCompressor /SOLID zlib
SetOverwrite on
VIProductVersion "0.5.2.0"
VIAddVersionKey "ProductName" "MARTIN EXPRES"
VIAddVersionKey "FileDescription" "Instalador de MARTIN EXPRES"
VIAddVersionKey "FileVersion" "0.5.2"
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

; Check the exact installation, without closing other copies or requiring admin.
Function CheckFile
  IfFileExists "$1" retry done
  retry:
    System::Call 'kernel32::CreateFileW(w r1, i 0x40000000, i 0, p 0, i 3, i 0x80, p 0) p .r0'
    StrCmp $0 -1 locked
    System::Call 'kernel32::CloseHandle(p r0)'
    Goto done
  locked:
    MessageBox MB_RETRYCANCEL|MB_ICONEXCLAMATION "No se puede actualizar el juego. Cierra MARTIN EXPRES y pulsa Reintentar. Si sigue ocurriendo, revisa los permisos de la carpeta." /SD IDCANCEL IDRETRY retry
    SetErrorLevel 2
    Quit
  done:
FunctionEnd

!define APPKEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\MartinExpres"
Section "Juego"
  SetShellVarContext current
  StrCpy $1 "$INSTDIR\MARTIN EXPRES.exe"
  Call CheckFile
  StrCpy $1 "$INSTDIR\MARTIN EXPRES.pck"
  Call CheckFile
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
  WriteRegStr HKCU "${APPKEY}" "DisplayVersion" "0.5.2"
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
