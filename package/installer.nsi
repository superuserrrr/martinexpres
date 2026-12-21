Unicode True
!include "MUI2.nsh"
!include "x64.nsh"
Name "MARTIN EXPRES"
!ifndef BUILD_DIR
  !error "Usa package/packaging.py para comprobar el ejecutable y preparar el instalador."
!endif
!ifdef SIGN_RELEASE
  !define SIGNER "${__FILEDIR__}/sign_windows.py"
  !uninstfinalize '"${PYTHON_EXE}" "${SIGNER}" "%1"' = 0
  !finalize '"${PYTHON_EXE}" "${SIGNER}" "%1"' = 0
!endif
OutFile "${BUILD_DIR}/MARTIN-EXPRES-0.5.0-Vapor-Instalador-x64.exe"
CRCCheck force
InstallDir "$LOCALAPPDATA\Programs\MartinExpres"
RequestExecutionLevel user
SetCompressor /SOLID zlib
SetOverwrite on
VIProductVersion "0.5.0.1"
VIAddVersionKey "ProductName" "MARTIN EXPRES"
VIAddVersionKey "FileDescription" "MARTIN EXPRES · Vapor del mundo"
VIAddVersionKey "FileVersion" "0.5.0.1"
VIAddVersionKey "LegalCopyright" "MARTIN EXPRES"
!define MUI_ICON "Panot.ico"
!define MUI_UNICON "Panot.ico"
!define MUI_ABORTWARNING
!define MUI_WELCOMEPAGE_TITLE "¡Bienvenido a MARTIN EXPRES!"
!define MUI_WELCOMEPAGE_TEXT "Vapor del mundo  ·  0.5.0.1$\r$\n$\r$\nElige tu locomotora, coloca vagones y viaja de Barcelona a Cornellà.$\r$\n$\r$\nCierra el juego antes de instalar. Tus maquetas se conservarán.$\r$\n$\r$\nSe guardará un acceso directo en tu escritorio."
!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_INSTFILES
!define MUI_FINISHPAGE_TEXT "El juego está instalado. Ábrelo desde el escritorio o el menú Inicio y busca VAPOR DEL MUNDO en la portada."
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
; Check access without writing, truncating or closing the player's running game.
!macro FileCheck PREFIX
Function ${PREFIX}CheckFile
  IfFileExists "$1" retry done
  retry:
    ClearErrors
    FileOpen $0 "$1" a
    IfErrors locked
    FileClose $0
    Return
  locked:
    MessageBox MB_RETRYCANCEL|MB_ICONEXCLAMATION "No se puede actualizar el archivo.$\r$\n$1$\r$\nCierra MARTIN EXPRES y pulsa Reintentar. Si sigue ocurriendo, revisa los permisos de la carpeta." /SD IDCANCEL IDRETRY retry
    SetErrorLevel 2
    Quit
  done:
FunctionEnd
!macroend
!insertmacro FileCheck ""
!insertmacro FileCheck "un."

; Only manage our own files. No wildcard deletion of the program or save folder.
!macro WithFiles OP
  !insertmacro ${OP} "MARTIN EXPRES.exe"
  !insertmacro ${OP} "MARTIN EXPRES.pck"
  !insertmacro ${OP} "LEEME.txt"
  !insertmacro ${OP} "licenses\Fredoka-LICENSE.txt"
  !insertmacro ${OP} "licenses\NSIS.txt"
  !insertmacro ${OP} "licenses\VOICE-LICENSE.txt"
  !insertmacro ${OP} "licenses\godot-COPYRIGHT.txt"
  !insertmacro ${OP} "licenses\godot-LICENSE.txt"
  !insertmacro ${OP} "Desinstalar.exe"
!macroend

Var Stage
!macro Publish ITEM
  ${If} ${FileExists} "$INSTDIR\${ITEM}"
    ClearErrors
    Rename "$INSTDIR\${ITEM}" "$Stage\old\${ITEM}"
    IfErrors rollback
  ${EndIf}
  ClearErrors
  Rename "$Stage\new\${ITEM}" "$INSTDIR\${ITEM}"
  IfErrors rollback
!macroend

!macro Restore ITEM
  ${IfNot} ${FileExists} "$Stage\new\${ITEM}"
    ClearErrors
    Rename "$INSTDIR\${ITEM}" "$Stage\new\${ITEM}"
    IfErrors restore_failed
  ${EndIf}
  ${If} ${FileExists} "$Stage\old\${ITEM}"
    ClearErrors
    Rename "$Stage\old\${ITEM}" "$INSTDIR\${ITEM}"
    IfErrors restore_failed
  ${EndIf}
!macroend
!macro RemoveFile ITEM
  Delete "$INSTDIR\${ITEM}"
!macroend

Section "Juego"
  SetShellVarContext current
  StrCpy $1 "$INSTDIR\MARTIN EXPRES.exe"
  Call CheckFile
  StrCpy $1 "$INSTDIR\MARTIN EXPRES.pck"
  Call CheckFile
  StrCpy $1 "$INSTDIR\Desinstalar.exe"
  Call CheckFile

  ; Stage on the destination volume so every move can be rolled back.
  ClearErrors
  CreateDirectory "$INSTDIR\licenses"
  IfErrors failed
  GetTempFileName $Stage "$INSTDIR"
  IfErrors failed
  Delete "$Stage"
  IfErrors failed
  CreateDirectory "$Stage\old\licenses"
  CreateDirectory "$Stage\new\licenses"
  IfErrors failed
  SetOutPath "$Stage\new"
  IfErrors unpack_failed
  File "${BUILD_DIR}/Portable/MARTIN EXPRES.exe"
  File "${BUILD_DIR}/Portable/MARTIN EXPRES.pck"
  File "${BUILD_DIR}/Portable/LEEME.txt"
  WriteUninstaller "$Stage\new\Desinstalar.exe"
  IfErrors unpack_failed
  SetOutPath "$Stage\new\licenses"
  IfErrors unpack_failed
  File "${BUILD_DIR}/Portable/licenses/*.txt"
  IfErrors unpack_failed
  SetOutPath "$INSTDIR"
  IfErrors unpack_failed
  !insertmacro WithFiles Publish

  ClearErrors
  WriteRegStr HKCU "${APPKEY}" "DisplayName" "MARTIN EXPRES"
  WriteRegStr HKCU "${APPKEY}" "UninstallString" '"$INSTDIR\Desinstalar.exe"'
  WriteRegStr HKCU "${APPKEY}" "DisplayIcon" "$INSTDIR\MARTIN EXPRES.exe"
  WriteRegStr HKCU "${APPKEY}" "DisplayVersion" "0.5.0.1"
  WriteRegDWORD HKCU "${APPKEY}" "NoModify" 1
  WriteRegDWORD HKCU "${APPKEY}" "NoRepair" 1
  CreateShortcut "$DESKTOP\MARTIN EXPRES.lnk" "$INSTDIR\MARTIN EXPRES.exe"
  CreateShortcut "$SMPROGRAMS\MARTIN EXPRES.lnk" "$INSTDIR\MARTIN EXPRES.exe"
  IfErrors warn
  Goto finish
  warn:
    MessageBox MB_OK|MB_ICONEXCLAMATION "El juego se ha copiado, pero Windows no ha podido registrar todos los accesos. Puedes abrir el juego en $INSTDIR." /SD IDOK
    SetErrorLevel 3
  finish:
    RMDir /r "$Stage"
    Goto done
  rollback:
    !insertmacro WithFiles Restore
  unpack_failed:
    SetOutPath "$INSTDIR"
    RMDir /r "$Stage"
  failed:
    MessageBox MB_OK|MB_ICONSTOP "No se ha podido instalar el juego. Comprueba el espacio disponible y los permisos de la carpeta." /SD IDOK
    SetErrorLevel 4
    Abort
  restore_failed:
    MessageBox MB_OK|MB_ICONSTOP "No se ha completado la actualización. Conserva la carpeta de recuperación $Stage y cierra el juego." /SD IDOK
    SetErrorLevel 5
    Abort
  done:
SectionEnd

Section "Uninstall"
  SetShellVarContext current
  StrCpy $1 "$INSTDIR\MARTIN EXPRES.exe"
  Call un.CheckFile
  StrCpy $1 "$INSTDIR\MARTIN EXPRES.pck"
  Call un.CheckFile
  Delete "$DESKTOP\MARTIN EXPRES.lnk"
  Delete "$SMPROGRAMS\MARTIN EXPRES.lnk"
  !insertmacro WithFiles RemoveFile
  RMDir "$INSTDIR\licenses"
  RMDir "$INSTDIR"
  DeleteRegKey HKCU "${APPKEY}"
SectionEnd
