!ifdef WINDOWS_X86
  Target x86-unicode
  !define ARCH "x86"
  !define REGVIEW 32
!else
  Target amd64-unicode
  !define ARCH "x64"
  !define REGVIEW 64
!endif
Unicode True
!include "MUI2.nsh"
!include "LogicLib.nsh"
!define VERSION "0.5.3"
!define BUILD "0"
!define APPKEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\MartinExpres"
!ifndef BUILD_DIR
  !define BUILD_DIR "${__FILEDIR__}/../builds"
!endif
!ifndef PYTHON_EXE
  !define PYTHON_EXE "python"
!endif
!ifdef PRIVATE_EDITION
  !define EDITION_ARG "--private"
!else
  !define EDITION_ARG ""
!endif
!define SIGNER "${__FILEDIR__}/sign_windows.py"
!define ENGINE "${BUILD_DIR}/Portable/MARTIN EXPRES.exe"
; Also check direct makensis builds. No changes are made to signed binaries.
!system '"${PYTHON_EXE}" "${__FILEDIR__}/packaging.py" --verify-only --build "${BUILD_DIR}" --arch ${ARCH} ${EDITION_ARG}' = 0
!ifdef SIGN_RELEASE
  !system '"${PYTHON_EXE}" "${SIGNER}" "${ENGINE}"' = 0
  !uninstfinalize '"${PYTHON_EXE}" "${SIGNER}" "%1"' = 0
  !finalize '"${PYTHON_EXE}" "${SIGNER}" "%1"' = 0
!endif

Name "MARTIN EXPRES"
Caption "Instalar MARTIN EXPRES"
OutFile "${BUILD_DIR}/MARTIN-EXPRES-Instalador-${ARCH}.exe"
InstallDir "$LOCALAPPDATA\Programs\MartinExpres"
RequestExecutionLevel user
ManifestDPIAware true
ManifestSupportedOS all
CRCCheck force
SetCompressor /SOLID zlib
SetOverwrite on
VIProductVersion "${VERSION}.${BUILD}"
VIAddVersionKey "ProductName" "MARTIN EXPRES"
VIAddVersionKey "ProductVersion" "${VERSION}"
VIAddVersionKey "FileDescription" "Instalador de MARTIN EXPRES para Windows ${ARCH}"
VIAddVersionKey "FileVersion" "${VERSION}.${BUILD}"
VIAddVersionKey "OriginalFilename" "MARTIN-EXPRES-Instalador-${ARCH}.exe"
VIAddVersionKey "LegalCopyright" "MARTIN EXPRES"
BrandingText "MARTIN EXPRES  ·  ${VERSION}  ·  Windows ${ARCH}"
!define MUI_ICON "Panot.ico"
!define MUI_UNICON "Panot.ico"
!define MUI_ABORTWARNING

; Built-in pages only. All code ships in the game, installer and uninstaller.
!define MUI_PAGE_HEADER_TEXT "¡Bienvenido a MARTIN EXPRES!"
!define MUI_PAGE_HEADER_SUBTEXT "Construye tu circuito y viaja de Barcelona a Cornellà."
!define MUI_LICENSEPAGE_TEXT_TOP "Cierra el juego antes de instalar o actualizar."
!define MUI_LICENSEPAGE_TEXT_BOTTOM "Pulsa Instalar para continuar."
!define MUI_LICENSEPAGE_BUTTON "Instalar"
!insertmacro MUI_PAGE_LICENSE "Bienvenida.rtf"
!define MUI_INSTFILESPAGE_FINISHHEADER_TEXT "¡Listo para jugar!"
!define MUI_INSTFILESPAGE_FINISHHEADER_SUBTEXT "Abre MARTIN EXPRES desde el escritorio o el menú Inicio."
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "Spanish"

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
  SetRegView ${REGVIEW}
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
  WriteRegStr HKCU "${APPKEY}" "DisplayVersion" "${VERSION}"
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
  SetRegView ${REGVIEW}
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
