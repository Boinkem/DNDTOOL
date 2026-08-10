' Campaign Launcher (Silent)
' Launches Campaign-Launcher.bat with its console window fully hidden.
' Put this file in the same folder as Campaign-Launcher.bat, then
' double-click THIS file (or make a desktop shortcut to it) instead
' of the .bat file.

Set WshShell = CreateObject("WScript.Shell")
Set fso = CreateObject("Scripting.FileSystemObject")

scriptFolder = fso.GetParentFolderName(WScript.ScriptFullName)
batPath = scriptFolder & "\Campaign-Launcher.bat"

If Not fso.FileExists(batPath) Then
    MsgBox "Could not find Campaign-Launcher.bat in:" & vbCrLf & scriptFolder, vbCritical, "Campaign Launcher"
    WScript.Quit 1
End If

' 0 = hidden window, False = don't wait for it to finish
WshShell.Run """" & batPath & """", 0, False
