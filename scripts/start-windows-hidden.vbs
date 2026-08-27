Option Explicit

If WScript.Arguments.Count <> 1 Then
    WScript.Quit 2
End If

Dim fileSystem, shell, launcher, pwsh, command
Set fileSystem = CreateObject("Scripting.FileSystemObject")
Set shell = CreateObject("WScript.Shell")

launcher = fileSystem.BuildPath(fileSystem.GetParentFolderName(WScript.ScriptFullName), "start-windows.ps1")
pwsh = WScript.Arguments(0)
command = Chr(34) & pwsh & Chr(34) & " -NoLogo -NoProfile -NonInteractive -WindowStyle Hidden -File " & Chr(34) & launcher & Chr(34)

shell.Run command, 0, False
