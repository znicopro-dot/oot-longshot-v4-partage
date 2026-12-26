Option Explicit
Dim shell, fso, folder
Set shell = CreateObject("WScript.Shell")
Set fso = CreateObject("Scripting.FileSystemObject")
folder = shell.ExpandEnvironmentStrings("%LOCALAPPDATA%") & "\OotLongshot41\profile\saves"
If fso.FolderExists(folder) Then
  shell.Run "explorer.exe " & Chr(34) & folder & Chr(34), 1, False
Else
  MsgBox "Les sauvegardes apparaitront apres le premier lancement.", 64, "Longshot V4"
End If
