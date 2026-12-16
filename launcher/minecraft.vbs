Option Explicit
Dim sh, fs, root, java, q, cp
Set sh = CreateObject("WScript.Shell")
Set fs = CreateObject("Scripting.FileSystemObject")
q = Chr(34)
root = fs.GetParentFolderName(fs.GetParentFolderName(WScript.ScriptFullName))
java = root & "\java\bin\javaw.exe"
If Not fs.FileExists(java) Then
    MsgBox "Local Java is missing. Please run Setup.vbs first.", vbExclamation, "Minecraft Legacy"
    WScript.Quit 1
End If
sh.CurrentDirectory = root
sh.Environment("PROCESS")("APPDATA") = root & "\data"
cp = "launcher\MinecraftSP.jar;data\.minecraft\bin\jutils.jar"
sh.Run q & java & q & " -Xms512m -Xmx1024m -cp " & q & cp & q & " net.minecraft.LauncherFrame", 1, False
