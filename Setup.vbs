Option Explicit
Dim sh, fs, root, java, rc, shortcut, q
Set sh = CreateObject("WScript.Shell")
Set fs = CreateObject("Scripting.FileSystemObject")
q = Chr(34)
root = fs.GetParentFolderName(WScript.ScriptFullName)
sh.CurrentDirectory = root
java = root & "\java\bin\java.exe"
If Not fs.FileExists(java) Or Not fs.FileExists(root & "\java\bin\javaw.exe") Then
    rc = sh.Run(q & root & "\launcher\InstallJava.bat" & q, 1, True)
    If rc <> 0 Then
        MsgBox "Java setup was cancelled or failed. Run Setup.vbs to retry.", vbExclamation, "Minecraft Legacy"
        WScript.Quit 1
    End If
End If
If Not fs.FileExists(java) Or Not fs.FileExists(root & "\java\bin\javaw.exe") Then
    MsgBox "Local Java is missing. Setup cannot continue.", vbExclamation, "Minecraft Legacy"
    WScript.Quit 1
End If
rc = sh.Run(q & root & "\launcher\InstallGame.bat" & q, 1, True)
If rc <> 0 Then
    MsgBox "Game setup failed. Run Setup.vbs to retry.", vbExclamation, "Minecraft Legacy"
    WScript.Quit 1
End If
Set shortcut = sh.CreateShortcut(root & "\Minecraft.lnk")
shortcut.TargetPath = sh.ExpandEnvironmentStrings("%SystemRoot%\System32\wscript.exe")
shortcut.Arguments = q & root & "\launcher\minecraft.vbs" & q
shortcut.WorkingDirectory = root
shortcut.IconLocation = root & "\preservation\assets\Minecraft.ico,0"
shortcut.Description = "Minecraft Beta 1.4"
shortcut.Save
MsgBox "Setup complete. Open the Minecraft shortcut to play.", vbInformation, "Minecraft Legacy"
