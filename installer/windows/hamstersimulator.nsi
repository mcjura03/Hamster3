; Windows-Installer für den Hamstersimulator (Saldria-Edition)
; Gebaut mit NSIS 3 – mitgelieferte Java-Laufzeit: OpenJDK 25 (Eclipse Temurin, per jlink), Windows x64
;
; Wird normalerweise vom GitHub-Workflow "Release erstellen" gebaut:
;   makensis -DAPPVERSION=3.2.0 -DSTAGE=<Pfad>\stage\app -DOUTDIR=<Pfad>\out hamstersimulator.nsi
; STAGE wird mit scripts/build-release.sh <version> --runtime erzeugt.
;
; Zwei Installationsarten:
;   - für alle Benutzer:  %ProgramFiles%\Hamstersimulator Saldria-Edition, HKLM, gemeinsames Startmenü
;                         (Standard für Administratoren und für Softwareverteilung im SYSTEM-Kontext)
;   - nur für mich:       %LOCALAPPDATA%\Programs\Hamstersimulator Saldria-Edition, HKCU, ohne Adminrechte
;
; Stille Installation (z. B. baramundi Deploy, läuft als LocalSystem):
;   Setup.exe /S [/ALLUSERS | /CURRENTUSER] [/WORKSPACE="<Pfad>"] [/DESKTOP=0|1] [/LOG="<Datei>"] [/D=<Zielordner>]
;   Setup.exe /S /UNINSTALL          (wartet, bis die Deinstallation fertig ist)
;   /D= muss als letzter Parameter stehen und darf keine Anführungszeichen haben.
;
; Exitcodes: 0 = OK, 1 = vom Benutzer abgebrochen, 2 = Installation fehlgeschlagen,
;            3 = System nicht unterstützt (kein 64-Bit-Windows 10+), 4 = fehlende Adminrechte / falscher Kontext,
;            5 = ungültiger /WORKSPACE-Wert, 6 = Setup läuft bereits,
;            7 = Hamstersimulator läuft noch (Dateien gesperrt)

Unicode true
ManifestDPIAware true
SetCompressor /SOLID lzma
SetCompressorDictSize 64
RequestExecutionLevel highest

!define APPNAME      "Hamstersimulator"          ; interne Kennung (Registry), unverändert
!ifndef APPVERSION
  !define APPVERSION "3.1.1"
!endif
!define APPEDITION   "Saldria-Edition"
!define PUBLISHER    "Julian Rahn"
!define APPDISPLAY   "Hamstersimulator (${APPEDITION})"   ; sichtbarer Name unter Windows
!define APPFULLNAME  "Hamstersimulator ${APPVERSION} (${APPEDITION})"
!define APPDIRNAME   "Hamstersimulator ${APPEDITION}"
!define SMFOLDER     "$SMPROGRAMS\${APPDISPLAY}"
!define MAINJAR      "HamsterSimulator-${APPVERSION}_Saldria-Edition.jar"
!define UNINSTKEY    "Software\Microsoft\Windows\CurrentVersion\Uninstall\${APPNAME}"
!ifndef STAGE
  !define STAGE "..\..\build\release\stage\app"
!endif
!ifndef OUTDIR
  !define OUTDIR "..\..\build\release\out"
!endif
; $$( ergibt ein wörtliches $( – der Simulator ersetzt $(NAME) beim Start durch die Umgebungsvariable
!define DEFAULT_WORKSPACE "$$(HOMEDRIVE)$$(HOMEPATH)\HamsterProgramme"
!define LOGFOLDER_VALUE   "$$(LOCALAPPDATA)\${APPDIRNAME}\logs"

; Start direkt mit javaw.exe wie in der ersten Fassung (Arbeitsverzeichnis = Installationsordner)
!define MAINCLASS    "de.hamster.workbench.Workbench"
!define JAVA_ARGS    '-splash:splashscreen.png --enable-native-access=ALL-UNNAMED --add-opens java.base/java.lang=ALL-UNNAMED -cp "${MAINJAR};lib\*" ${MAINCLASS}'

!include "MUI2.nsh"
!include "x64.nsh"
!include "WinVer.nsh"
!include "FileFunc.nsh"
!include "TextFunc.nsh"
!include "WordFunc.nsh"
!include "LogicLib.nsh"
!include "nsDialogs.nsh"
!include "Sections.nsh"

Name "${APPFULLNAME}"
OutFile "${OUTDIR}\Hamstersimulator-${APPVERSION}-${APPEDITION}-Setup.exe"
BrandingText "${APPFULLNAME}"
AllowSkipFiles off   ; Schreibfehler führen zum Abbruch (Exitcode 2) statt stillem Überspringen

; ---------- Digitale Signatur (optional) ----------
; Bauen mit Signatur:  makensis -DSIGN_PFX=Julian-Rahn-Codesignatur.pfx hamstersimulator.nsi
; Das PFX-Passwort wird aus der Umgebungsvariablen SIGN_PASS gelesen.
; Optional mit Zeitstempel (empfohlen, wenn ein Zeitstempel-Server erreichbar ist):
;   makensis -DSIGN_PFX=... -DSIGN_TSA=http://timestamp.digicert.com hamstersimulator.nsi
; Signiert werden Uninstall.exe (!uninstfinalize) und das fertige Setup (!finalize).
!ifdef SIGN_PFX
  !ifdef NSIS_WIN32_MAKENSIS
    ; Windows: signtool aus dem kostenlosen Windows SDK
    !ifdef SIGN_TSA
      !define SIGN_CMD 'signtool sign /fd sha256 /f "${SIGN_PFX}" /p "%SIGN_PASS%" /d "${APPDISPLAY}" /tr "${SIGN_TSA}" /td sha256 "%1"'
    !else
      !define SIGN_CMD 'signtool sign /fd sha256 /f "${SIGN_PFX}" /p "%SIGN_PASS%" /d "${APPDISPLAY}" "%1"'
    !endif
  !else
    ; Linux/macOS: osslsigncode
    !ifdef SIGN_TSA
      !define SIGN_CMD 'osslsigncode sign -pkcs12 "${SIGN_PFX}" -pass "$SIGN_PASS" -n "${APPDISPLAY}" -h sha256 -ts "${SIGN_TSA}" -in "%1" -out "%1.signed" && mv -f "%1.signed" "%1"'
    !else
      !define SIGN_CMD 'osslsigncode sign -pkcs12 "${SIGN_PFX}" -pass "$SIGN_PASS" -n "${APPDISPLAY}" -h sha256 -in "%1" -out "%1.signed" && mv -f "%1.signed" "%1"'
    !endif
  !endif
  !finalize '${SIGN_CMD}' = 0
  !uninstfinalize '${SIGN_CMD}' = 0
!endif
; kein InstallDir: wird in .onInit je nach Installationsart gesetzt (/D= hat Vorrang)

VIProductVersion "${APPVERSION}.0"
VIAddVersionKey /LANG=1031 "ProductName"     "${APPDISPLAY}"
VIAddVersionKey /LANG=1031 "CompanyName"     "${PUBLISHER}"
VIAddVersionKey /LANG=1031 "ProductVersion"  "${APPVERSION} ${APPEDITION}"
VIAddVersionKey /LANG=1031 "FileDescription" "${APPFULLNAME} – Setup"
VIAddVersionKey /LANG=1031 "FileVersion"     "${APPVERSION}.0"
VIAddVersionKey /LANG=1031 "LegalCopyright"  "Hamstersimulator: siehe Programm; Java-Laufzeit: GPLv2+CE (Eclipse Temurin OpenJDK)"

Var Params
Var LogFile
Var InstMode        ; "all" oder "user"
Var ForcedMode      ; per Kommandozeile erzwungen
Var IsAdmin
Var IsSystem
Var InstDirCustom
Var Workspace
Var RadioAll
Var RadioUser
Var WsText

; Läuft der Hamstersimulator noch? -> $0 = 1/0
; Eine geladene jvm.dll lässt sich nicht zum Schreiben öffnen; geöffnet wird ohne Änderung (Modus "a").
!macro DEFINE_ISAPPRUNNING prefix
Function ${prefix}IsAppRunning
  StrCpy $0 0
  ${If} ${FileExists} "$INSTDIR\jdk\bin\server\jvm.dll"
    ClearErrors
    FileOpen $1 "$INSTDIR\jdk\bin\server\jvm.dll" a
    ${If} ${Errors}
      StrCpy $0 1
    ${Else}
      FileClose $1
    ${EndIf}
  ${EndIf}
  ClearErrors
FunctionEnd
!macroend

!macro LOG text
  Push $9
  FileOpen $9 "$LogFile" a
  FileSeek $9 0 END
  FileWrite $9 "${text}$\r$\n"
  FileClose $9
  Pop $9
!macroend

; ---------- Oberfläche ----------
!define MUI_ICON   "${STAGE}\hamster3.ico"
!define MUI_UNICON "${STAGE}\hamster3.ico"
!define MUI_ABORTWARNING
!define MUI_CUSTOMFUNCTION_ABORT LogUserAbort
!define MUI_COMPONENTSPAGE_NODESC

!define MUI_WELCOMEPAGE_TITLE "Willkommen beim Setup des Hamstersimulators (${APPEDITION})"
!define MUI_WELCOMEPAGE_TEXT "Dieser Assistent installiert den ${APPFULLNAME} auf Ihrem Computer.$\r$\n$\r$\nEine passende Java-Laufzeit (OpenJDK 25) wird mitinstalliert – Sie müssen Java nicht separat einrichten.$\r$\n$\r$\nKlicken Sie auf Weiter, um fortzufahren."
!insertmacro MUI_PAGE_WELCOME
Page custom ModePage ModePageLeave
!insertmacro MUI_PAGE_COMPONENTS
!insertmacro MUI_PAGE_DIRECTORY
Page custom WorkspacePage WorkspacePageLeave
!insertmacro MUI_PAGE_INSTFILES
!define MUI_FINISHPAGE_RUN
!define MUI_FINISHPAGE_RUN_TEXT "${APPDISPLAY} jetzt starten"
!define MUI_FINISHPAGE_RUN_FUNCTION LaunchApp
!define MUI_PAGE_CUSTOMFUNCTION_SHOW FinishShow
!insertmacro MUI_PAGE_FINISH

!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES

!insertmacro MUI_LANGUAGE "German"

; ---------- Installation ----------
Section "${APPDISPLAY} (erforderlich)" SecMain
  SectionIn RO
  !insertmacro LOG "Installationsart: $InstMode, Zielordner: $INSTDIR"

  ${If} $Workspace == ""
    Call GetDefaultWorkspace
    Call ValidateWorkspace
    ${If} $0 != ""
      !insertmacro LOG "Vorhandener Workspace-Wert ungültig ($0) – verwende Vorgabe"
      StrCpy $Workspace "${DEFAULT_WORKSPACE}"
    ${EndIf}
  ${EndIf}

  ; Läuft der Simulator noch? Erst dann die alte Java-Laufzeit ersetzen
  retry_running:
  Call IsAppRunning
  ${If} $0 == 1
    !insertmacro LOG "Hamstersimulator läuft noch in $INSTDIR"
    MessageBox MB_RETRYCANCEL|MB_ICONEXCLAMATION "Der Hamstersimulator läuft noch.$\r$\nBitte beenden Sie ihn (bei allen angemeldeten Benutzern) und klicken Sie auf Wiederholen." /SD IDCANCEL IDRETRY retry_running
    !insertmacro LOG "FEHLER: abgebrochen, Hamstersimulator läuft noch"
    Abort
  ${EndIf}
  RMDir /r "$INSTDIR\jdk"

  SetOutPath "$INSTDIR"
  SetOverwrite on
  Delete "$INSTDIR\Hamstersimulator.exe"   ; Startprogramm einer Zwischenfassung entfernen
  Delete "$INSTDIR\HamsterSimulator-*.jar" ; Programmdatei einer früheren Version entfernen
  File "${STAGE}\${MAINJAR}"
  File "${STAGE}\splashscreen.png"
  File "${STAGE}\hamster3.ico"
  File "${STAGE}\MANIFEST.MF"
  File "${STAGE}\Hamstersimulator mit Konsole starten.cmd"
  File "${STAGE}\LICENCE.txt"
  File "${STAGE}\README.txt"
  RMDir /r "$INSTDIR\lib"                 ; veraltete Bibliotheken früherer Versionen entfernen
  File /r "${STAGE}\lib"
  File /r "${STAGE}\jdk"
  ; vom Simulator relativ zum Programmordner gelesen: 3D-Modelle, Handbuch, API-Doku, Prolog-Basis
  File /r "${STAGE}\data"
  File /r "${STAGE}\handbuch"
  File /r "${STAGE}\API"
  File /r "${STAGE}\prolog"
  File /r "${STAGE}\licences"

  ; Beispielprogramme (Vorlage für neue Workspaces) – vorhandene Dateien nicht überschreiben
  SetOverwrite off
  File "${STAGE}\hamster.properties"
  SetOutPath "$INSTDIR\Programme"
  File /r "${STAGE}\Programme\*.*"
  SetOverwrite on

  ; Workspace und Logordner in hamster.properties eintragen
  Call WriteProperties
  !insertmacro LOG "Workspace: $Workspace"

  ; Verknüpfungen früherer Versionen entfernen
  RMDir /r "$SMPROGRAMS\${APPNAME}"
  Delete "$DESKTOP\Hamstersimulator.lnk"
  Delete "${SMFOLDER}\Hamster-Programme (Ordner).lnk"

  ; Startmenü
  SetOutPath "$INSTDIR"
  CreateDirectory "${SMFOLDER}"
  CreateShortCut "${SMFOLDER}\${APPDISPLAY}.lnk" "$INSTDIR\jdk\bin\javaw.exe" '${JAVA_ARGS}' "$INSTDIR\hamster3.ico" 0 SW_SHOWNORMAL "" "${APPFULLNAME}"
  CreateShortCut "${SMFOLDER}\${APPDISPLAY} deinstallieren.lnk" "$INSTDIR\Uninstall.exe"

  ; Deinstallation (SetRegView 64 + SHCTX: HKLM bzw. HKCU je nach Installationsart)
  WriteUninstaller "$INSTDIR\Uninstall.exe"
  WriteRegStr   SHCTX "${UNINSTKEY}" "DisplayName"          "${APPFULLNAME}"
  WriteRegStr   SHCTX "${UNINSTKEY}" "DisplayVersion"       "${APPVERSION}"
  WriteRegStr   SHCTX "${UNINSTKEY}" "Publisher"            "${PUBLISHER}"
  WriteRegStr   SHCTX "${UNINSTKEY}" "DisplayIcon"          "$INSTDIR\hamster3.ico"
  WriteRegStr   SHCTX "${UNINSTKEY}" "InstallLocation"      "$INSTDIR"
  WriteRegStr   SHCTX "${UNINSTKEY}" "Workspace"            "$Workspace"
  WriteRegStr   SHCTX "${UNINSTKEY}" "UninstallString"      '"$INSTDIR\Uninstall.exe"'
  WriteRegStr   SHCTX "${UNINSTKEY}" "QuietUninstallString" '"$INSTDIR\Uninstall.exe" /S'
  WriteRegDWORD SHCTX "${UNINSTKEY}" "NoModify" 1
  WriteRegDWORD SHCTX "${UNINSTKEY}" "NoRepair" 1
  ${GetSize} "$INSTDIR" "/S=0K" $0 $1 $2
  IntFmt $0 "0x%08X" $0
  WriteRegDWORD SHCTX "${UNINSTKEY}" "EstimatedSize" "$0"
SectionEnd

Section "Verknüpfung auf dem Desktop" SecDesktop
  SetOutPath "$INSTDIR"
  CreateShortCut "$DESKTOP\${APPDISPLAY}.lnk" "$INSTDIR\jdk\bin\javaw.exe" '${JAVA_ARGS}' "$INSTDIR\hamster3.ico" 0 SW_SHOWNORMAL "" "${APPFULLNAME}"
SectionEnd

; ---------- Start, Parameter, Prüfungen ----------
Function .onInit
  InitPluginsDir
  ${GetParameters} $Params
  ClearErrors
  ${GetOptions} $Params "/LOG=" $LogFile
  ${If} ${Errors}
  ${OrIf} $LogFile == ""
    StrCpy $LogFile "$TEMP\Hamstersimulator-Setup.log"
  ${EndIf}
  ${GetTime} "" "L" $0 $1 $2 $3 $4 $5 $6
  !insertmacro LOG "=== $2-$1-$0 $4:$5:$6  Setup ${APPFULLNAME}  Parameter: $Params"

  ClearErrors
  ${GetOptions} $Params "/UNINSTALL" $0
  ${IfNot} ${Errors}
    Call UninstallAndQuit
  ${EndIf}

  System::Call 'kernel32::CreateMutex(p 0, i 0, t "HamstersimulatorSetupMutex") p .r1 ?e'
  Pop $R0
  ${If} $R0 == 183
    !insertmacro LOG "FEHLER: Setup läuft bereits (Exitcode 6)"
    MessageBox MB_OK|MB_ICONEXCLAMATION "Das Setup läuft bereits." /SD IDOK
    SetErrorLevel 6
    Quit
  ${EndIf}
  ${IfNot} ${RunningX64}
  ${OrIfNot} ${AtLeastWin10}
    !insertmacro LOG "FEHLER: benötigt 64-Bit-Windows 10 oder neuer (Exitcode 3)"
    MessageBox MB_OK|MB_ICONSTOP "Der Hamstersimulator benötigt ein 64-Bit-Windows 10 oder neuer." /SD IDOK
    SetErrorLevel 3
    Quit
  ${EndIf}

  ; Rechte und Kontext
  StrCpy $IsAdmin 0
  UserInfo::GetAccountType
  Pop $0
  ${If} $0 == "Admin"
    StrCpy $IsAdmin 1
  ${EndIf}
  StrCpy $IsSystem 0
  UserInfo::GetName
  Pop $0
  ${If} $0 == "SYSTEM"
    StrCpy $IsSystem 1
  ${EndIf}
  ${WordFind} "$PROFILE" "\systemprofile" "E+1{" $0
  ${IfNot} ${Errors}
    StrCpy $IsSystem 1
  ${EndIf}
  ClearErrors

  ; Installationsart
  StrCpy $ForcedMode ""
  ${GetOptions} $Params "/ALLUSERS" $0
  ${IfNot} ${Errors}
    StrCpy $ForcedMode "all"
  ${EndIf}
  ClearErrors
  ${GetOptions} $Params "/CURRENTUSER" $0
  ${IfNot} ${Errors}
    StrCpy $ForcedMode "user"
  ${EndIf}
  ClearErrors

  ${If} $ForcedMode == "all"
    ${If} $IsAdmin != 1
      !insertmacro LOG "FEHLER: /ALLUSERS benötigt Administratorrechte (Exitcode 4)"
      MessageBox MB_OK|MB_ICONSTOP "Für die Installation für alle Benutzer sind Administratorrechte nötig." /SD IDOK
      SetErrorLevel 4
      Quit
    ${EndIf}
    StrCpy $InstMode "all"
  ${ElseIf} $ForcedMode == "user"
    ${If} $IsSystem == 1
      !insertmacro LOG "FEHLER: /CURRENTUSER ist im SYSTEM-Kontext nicht möglich (Exitcode 4)"
      SetErrorLevel 4
      Quit
    ${EndIf}
    StrCpy $InstMode "user"
  ${ElseIf} $IsAdmin == 1
    StrCpy $InstMode "all"
  ${Else}
    StrCpy $InstMode "user"
  ${EndIf}

  ${If} $INSTDIR == ""
    StrCpy $InstDirCustom 0
  ${Else}
    StrCpy $InstDirCustom 1
  ${EndIf}
  Call ApplyMode

  ; Läuft der Simulator noch (Update)?
  Call CheckRunningOrQuit

  ; Workspace
  ClearErrors
  ${GetOptions} $Params "/WORKSPACE=" $Workspace
  ${If} ${Errors}
    StrCpy $Workspace ""
  ${Else}
    Call ValidateWorkspace
    ${If} $0 != ""
      !insertmacro LOG "FEHLER: /WORKSPACE ungültig: $0 (Exitcode 5)"
      MessageBox MB_OK|MB_ICONSTOP "Ungültiger Workspace-Pfad:$\r$\n$0" /SD IDOK
      SetErrorLevel 5
      Quit
    ${EndIf}
  ${EndIf}
  ClearErrors

  ; Desktop-Verknüpfung
  ${GetOptions} $Params "/DESKTOP=" $0
  ${IfNot} ${Errors}
  ${AndIf} $0 == "0"
    !insertmacro UnselectSection ${SecDesktop}
  ${EndIf}
  ClearErrors
FunctionEnd

!insertmacro DEFINE_ISAPPRUNNING ""
!insertmacro DEFINE_ISAPPRUNNING "un."

Function CheckRunningOrQuit
  retry:
  Call IsAppRunning
  ${If} $0 == 1
    MessageBox MB_RETRYCANCEL|MB_ICONEXCLAMATION "Der Hamstersimulator läuft noch.$\r$\nBitte beenden Sie ihn (bei allen angemeldeten Benutzern) und klicken Sie auf Wiederholen." /SD IDCANCEL IDRETRY retry
    !insertmacro LOG "FEHLER: Hamstersimulator läuft noch (Exitcode 7)"
    SetErrorLevel 7
    Quit
  ${EndIf}
FunctionEnd

Function ApplyMode
  SetRegView 64
  ${If} $InstMode == "all"
    SetShellVarContext all
  ${Else}
    SetShellVarContext current
  ${EndIf}
  ${If} $InstDirCustom == 0
    ${If} $InstMode == "all"
      ReadRegStr $0 HKLM "${UNINSTKEY}" "InstallLocation"
      ${If} $0 == ""
        StrCpy $0 "$PROGRAMFILES64\${APPDIRNAME}"
      ${EndIf}
    ${Else}
      ReadRegStr $0 HKCU "${UNINSTKEY}" "InstallLocation"
      ${If} $0 == ""
        StrCpy $0 "$LOCALAPPDATA\Programs\${APPDIRNAME}"
      ${EndIf}
    ${EndIf}
    StrCpy $INSTDIR $0
  ${EndIf}
FunctionEnd

Function .onInstSuccess
  !insertmacro LOG "Installation erfolgreich (Exitcode 0)"
FunctionEnd

Function .onInstFailed
  !insertmacro LOG "FEHLER: Installation fehlgeschlagen (Exitcode 2)"
FunctionEnd

Function LogUserAbort
  !insertmacro LOG "Vom Benutzer abgebrochen (Exitcode 1)"
FunctionEnd

; /UNINSTALL: vorhandene Installation still entfernen und auf das Ende warten
Function UninstallAndQuit
  SetRegView 64
  ReadRegStr $R0 HKLM "${UNINSTKEY}" "InstallLocation"
  ${If} $R0 == ""
    ReadRegStr $R0 HKCU "${UNINSTKEY}" "InstallLocation"
  ${EndIf}
  ${If} $R0 == ""
  ${OrIfNot} ${FileExists} "$R0\Uninstall.exe"
    !insertmacro LOG "Keine Installation gefunden – nichts zu tun (Exitcode 0)"
    SetErrorLevel 0
    Quit
  ${EndIf}
  !insertmacro LOG "Deinstalliere $R0"
  ClearErrors
  ExecWait '"$R0\Uninstall.exe" /S _?=$R0' $R1
  ${If} ${Errors}
    StrCpy $R1 2
  ${EndIf}
  Delete "$R0\Uninstall.exe"
  RMDir "$R0"
  !insertmacro LOG "Deinstallation beendet (Exitcode $R1)"
  SetErrorLevel $R1
  Quit
FunctionEnd

; ---------- Seite: Installationsart (nur für Administratoren) ----------
Function ModePage
  ${If} $IsAdmin != 1
  ${OrIf} $ForcedMode != ""
    Abort
  ${EndIf}
  !insertmacro MUI_HEADER_TEXT "Installationsart" "Für wen soll der Hamstersimulator installiert werden?"
  nsDialogs::Create 1018
  Pop $0
  ${NSD_CreateRadioButton} 0 8u 100% 12u "Für alle Benutzer dieses Computers (empfohlen)"
  Pop $RadioAll
  ${NSD_CreateLabel} 12u 22u 95% 20u "Installation in den Ordner $\"Programme$\" ($PROGRAMFILES64). Jeder Benutzer erhält seinen eigenen Workspace."
  Pop $0
  ${NSD_CreateRadioButton} 0 52u 100% 12u "Nur für mich"
  Pop $RadioUser
  ${NSD_CreateLabel} 12u 66u 95% 20u "Installation in Ihr Benutzerprofil (%LOCALAPPDATA%\Programs)."
  Pop $0
  ${If} $InstMode == "all"
    ${NSD_Check} $RadioAll
  ${Else}
    ${NSD_Check} $RadioUser
  ${EndIf}
  nsDialogs::Show
FunctionEnd

Function ModePageLeave
  ${NSD_GetState} $RadioAll $0
  ${If} $0 == ${BST_CHECKED}
    StrCpy $InstMode "all"
  ${Else}
    StrCpy $InstMode "user"
  ${EndIf}
  Call ApplyMode
FunctionEnd

; ---------- Seite: Workspace ----------
Function WorkspacePage
  ${If} $Workspace == ""
    Call GetDefaultWorkspace
  ${EndIf}
  !insertmacro MUI_HEADER_TEXT "Workspace" "Wo sollen die Hamster-Programme gespeichert werden?"
  nsDialogs::Create 1018
  Pop $0
  ${NSD_CreateLabel} 0 0 100% 24u "Pfad zum Workspace. Variablen in der Form $$(NAME) werden beim Programmstart für jeden Benutzer durch die entsprechende Windows-Umgebungsvariable ersetzt."
  Pop $0
  ${NSD_CreateText} 0 28u 76% 13u "$Workspace"
  Pop $WsText
  ${NSD_CreateBrowseButton} 78% 27u 22% 15u "Durchsuchen..."
  Pop $0
  ${NSD_OnClick} $0 WorkspaceBrowse
  ${NSD_CreateLabel} 0 50u 100% 80u "Beispiele:$\r$\n   $$(HOMEDRIVE)$$(HOMEPATH)\HamsterProgramme$\t– Basisordner (lokal oder NAS)$\r$\n   $$(USERPROFILE)\HamsterProgramme$\t– immer lokal im Profil$\r$\n   \\server\freigabe\$$(USERNAME)\Hamster$\t– Netzwerkfreigabe$\r$\n$\r$\nDer Hamstersimulator legt den Ordner beim ersten Start selbst an. Die Beispielprogramme liegen im Installationsordner unter $\"Programme$\"."
  Pop $0
  nsDialogs::Show
FunctionEnd

Function WorkspaceBrowse
  ${NSD_GetText} $WsText $0
  nsDialogs::SelectFolderDialog "Workspace-Ordner wählen" "$0"
  Pop $0
  ${If} $0 != "error"
  ${AndIf} $0 != ""
    ${NSD_SetText} $WsText $0
  ${EndIf}
FunctionEnd

Function WorkspacePageLeave
  ${NSD_GetText} $WsText $Workspace
  Call ValidateWorkspace
  ${If} $0 != ""
    MessageBox MB_OK|MB_ICONEXCLAMATION "$0"
    Abort
  ${EndIf}
  ${If} $InstMode == "all"
    ${WordFind} "$Workspace" "$$(" "E+1{" $0
    ${If} ${Errors}
      MessageBox MB_YESNO|MB_ICONQUESTION "Der Pfad enthält keine Benutzer-Variable wie $$(USERNAME) oder $$(HOMEPATH).$\r$\nAlle Benutzer dieses Computers würden sich denselben Ordner teilen.$\r$\n$\r$\nTrotzdem verwenden?" IDYES +2
      Abort
    ${EndIf}
    ClearErrors
  ${EndIf}
FunctionEnd

; $Workspace prüfen -> $0 = Fehlermeldung oder ""
Function ValidateWorkspace
  StrCpy $0 ""
  ${If} $Workspace == ""
    StrCpy $0 "Bitte geben Sie einen Workspace-Pfad an."
    Return
  ${EndIf}
  StrLen $1 $Workspace
  StrCpy $2 0
  ${DoWhile} $2 < $1
    StrCpy $3 $Workspace 1 $2
    ${If} $3 == '"'
    ${OrIf} $3 == "<"
    ${OrIf} $3 == ">"
    ${OrIf} $3 == "|"
    ${OrIf} $3 == "?"
    ${OrIf} $3 == "*"
      StrCpy $0 "Der Pfad enthält ein unzulässiges Zeichen: $3"
      Return
    ${EndIf}
    IntOp $2 $2 + 1
  ${Loop}
  ${If} $InstMode == "all"
    StrCpy $3 $Workspace 2
    StrCpy $4 $Workspace 1 1
    ${If} $3 != "$$("
    ${AndIf} $3 != "\\"
    ${AndIf} $3 != "//"
    ${AndIf} $4 != ":"
      StrCpy $0 "Bei einer Installation für alle Benutzer muss der Workspace ein vollständiger Pfad sein (z. B. $$(USERPROFILE)\HamsterProgramme), weil der Programmordner schreibgeschützt ist."
    ${EndIf}
  ${EndIf}
FunctionEnd

; $0 = Datei -> $1 = Wert von "workspace=" (unescaped) oder ""
Function ReadWorkspaceProp
  StrCpy $1 ""
  ClearErrors
  FileOpen $2 $0 r
  IfErrors done
  loop:
    ClearErrors
    FileRead $2 $3
    IfErrors close
    ${TrimNewLines} $3 $3
    StrCpy $4 $3 10
    ${If} $4 == "workspace="
      StrCpy $1 $3 "" 10
    ${EndIf}
    Goto loop
  close:
  FileClose $2
  ${WordReplace} $1 "\\" "\" "+" $1
  done:
  ClearErrors
FunctionEnd

Function GetDefaultWorkspace
  StrCpy $Workspace "${DEFAULT_WORKSPACE}"
  StrCpy $0 "$INSTDIR\hamster.properties"
  Call ReadWorkspaceProp
  ${If} $1 != ""
  ${AndIf} $1 != "Programme"          ; Vorgabe der Original-Distribution
    StrCpy $Workspace $1
  ${ElseIf} $1 == "Programme"
  ${AndIf} $InstMode == "user"
    StrCpy $Workspace $1              ; Update einer bisherigen Pro-Benutzer-Installation
  ${EndIf}
FunctionEnd

; workspace= und logfolder= in $INSTDIR\hamster.properties setzen (Rest der Datei bleibt unverändert)
Function WriteProperties
  ${WordReplace} "$Workspace" "\" "\\" "+" $R1
  StrCpy $R2 "${LOGFOLDER_VALUE}"
  ${WordReplace} "$R2" "\" "\\" "+" $R2
  GetTempFileName $R4 "$INSTDIR"
  FileOpen $R5 $R4 w
  StrCpy $R6 0
  StrCpy $R7 0
  ClearErrors
  FileOpen $R3 "$INSTDIR\hamster.properties" r
  ${IfNot} ${Errors}
    ${Do}
      ClearErrors
      FileRead $R3 $R8
      ${If} ${Errors}
        ${Break}
      ${EndIf}
      ${TrimNewLines} $R8 $R9
      StrCpy $R0 $R9 10
      ${If} $R0 == "workspace="
        FileWrite $R5 "workspace=$R1$\r$\n"
        StrCpy $R6 1
      ${ElseIf} $R0 == "logfolder="
        StrCpy $R0 $R9 "" 10
        ${If} $R0 == "."
        ${OrIf} $R0 == ""
          FileWrite $R5 "logfolder=$R2$\r$\n"
        ${Else}
          FileWrite $R5 "$R9$\r$\n"
        ${EndIf}
        StrCpy $R7 1
      ${Else}
        FileWrite $R5 "$R9$\r$\n"
      ${EndIf}
    ${Loop}
    FileClose $R3
  ${EndIf}
  ${If} $R6 == 0
    FileWrite $R5 "workspace=$R1$\r$\n"
  ${EndIf}
  ${If} $R7 == 0
    FileWrite $R5 "logfolder=$R2$\r$\n"
  ${EndIf}
  FileClose $R5
  Delete "$INSTDIR\hamster.properties"
  Rename $R4 "$INSTDIR\hamster.properties"
  ClearErrors
FunctionEnd

Function LaunchApp
  SetOutPath "$INSTDIR"
  Exec '"$INSTDIR\jdk\bin\javaw.exe" ${JAVA_ARGS}'
FunctionEnd

; Bei Installation für alle Benutzer nicht aus dem (erhöhten) Setup heraus starten
Function FinishShow
  ${If} $InstMode == "all"
    SendMessage $mui.FinishPage.Run ${BM_SETCHECK} ${BST_UNCHECKED} 0
    ShowWindow $mui.FinishPage.Run ${SW_HIDE}
  ${EndIf}
FunctionEnd

; ---------- Deinstallation ----------
Function un.onInit
  StrCpy $LogFile "$TEMP\Hamstersimulator-Uninstall.log"
  !insertmacro LOG "=== Deinstallation $INSTDIR"
  SetRegView 64
  StrCpy $InstMode "user"
  ReadRegStr $0 HKLM "${UNINSTKEY}" "InstallLocation"
  ${If} $0 == $INSTDIR
    StrCpy $InstMode "all"
    UserInfo::GetAccountType
    Pop $1
    ${If} $1 != "Admin"
      !insertmacro LOG "FEHLER: Administratorrechte nötig (Exitcode 4)"
      MessageBox MB_OK|MB_ICONSTOP "Zum Deinstallieren sind Administratorrechte nötig." /SD IDOK
      SetErrorLevel 4
      Quit
    ${EndIf}
    SetShellVarContext all
  ${Else}
    SetShellVarContext current
  ${EndIf}
  un_retry:
  Call un.IsAppRunning
  ${If} $0 == 1
    MessageBox MB_RETRYCANCEL|MB_ICONEXCLAMATION "Der Hamstersimulator läuft noch.$\r$\nBitte beenden Sie ihn (bei allen angemeldeten Benutzern) und klicken Sie auf Wiederholen." /SD IDCANCEL IDRETRY un_retry
    !insertmacro LOG "FEHLER: Hamstersimulator läuft noch (Exitcode 7)"
    SetErrorLevel 7
    Quit
  ${EndIf}
FunctionEnd

Section "Uninstall"
  Delete "$DESKTOP\${APPDISPLAY}.lnk"
  RMDir /r "${SMFOLDER}"
  Delete "$DESKTOP\Hamstersimulator.lnk"   ; Reste einer früheren Version
  RMDir /r "$SMPROGRAMS\${APPNAME}"

  RMDir /r "$INSTDIR\jdk"
  RMDir /r "$INSTDIR\lib"
  RMDir /r "$INSTDIR\data"
  RMDir /r "$INSTDIR\handbuch"
  RMDir /r "$INSTDIR\API"
  RMDir /r "$INSTDIR\prolog"
  RMDir /r "$INSTDIR\licences"
  Delete "$INSTDIR\LICENCE.txt"
  Delete "$INSTDIR\README.txt"
  Delete "$INSTDIR\Hamstersimulator.exe"
  Delete "$INSTDIR\HamsterSimulator-*.jar"
  Delete "$INSTDIR\splashscreen.png"
  Delete "$INSTDIR\hamster3.ico"
  Delete "$INSTDIR\MANIFEST.MF"
  Delete "$INSTDIR\Hamstersimulator mit Konsole starten.cmd"
  Delete "$INSTDIR\Uninstall.exe"

  ${If} $InstMode == "all"
    ; Programmordner enthält nur die Beispielvorlagen; Workspaces der Benutzer bleiben unberührt
    RMDir /r "$INSTDIR\Programme"
    Delete "$INSTDIR\hamster.properties"
  ${ElseIf} ${FileExists} "$INSTDIR\Programme\*.*"
    MessageBox MB_YESNO|MB_ICONQUESTION|MB_DEFBUTTON2 \
      "Soll auch der Ordner $\"Programme$\" im Installationsverzeichnis gelöscht werden?$\r$\n(Enthält die Beispielprogramme und ggf. eigene Hamster-Programme.)$\r$\n$\r$\nWählen Sie $\"Nein$\", um ihn zu behalten." \
      /SD IDNO IDNO keep
    RMDir /r "$INSTDIR\Programme"
    Delete "$INSTDIR\hamster.properties"
    keep:
  ${EndIf}

  RMDir "$INSTDIR"   ; nur wenn leer
  DeleteRegKey SHCTX "${UNINSTKEY}"
  !insertmacro LOG "Deinstallation abgeschlossen"
SectionEnd
