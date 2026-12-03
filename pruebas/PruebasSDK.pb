EnableExplicit
#SondaSDK=1
XIncludeFile "../nucleo2_sdk/GestionarSDK.pb"
OpenConsole()
If Not VersionSDK("6.41") Or Not VersionSDK("6.41-beta1"): End 1: EndIf
If VersionSDK("..") Or VersionSDK("../6.41") Or VersionSDK("6.41/otra") Or VersionSDK(~"6.41\n"): End 1: EndIf
PrintN("CORRECTO: nombres de versiones sin escape de directorio.")
Define carpeta.s=ProgramParameter(0),f.i,s.EstadoPosix
If carpeta="" Or tipo(carpeta)<>-1: PrintN("Indica una carpeta temporal vacia para probar la copia"): End 1: EndIf
If Not CreateDirectory(carpeta+"/origen"): End 1: EndIf
f=CreateFile(#PB_Any,carpeta+"/origen/dato.txt"):WriteString(f,"dato de prueba",#PB_UTF8):CloseFile(f)
PosPermisos(carpeta+"/origen/dato.txt",420)
If Not CopiarSDK(carpeta+"/origen",carpeta+"/copia"):End 1:EndIf
If FileFingerprint(carpeta+"/origen/dato.txt",#PB_Cipher_SHA2,256)<>FileFingerprint(carpeta+"/copia/dato.txt",#PB_Cipher_SHA2,256):End 1:EndIf
If PosEstado(carpeta+"/copia/dato.txt",@s) Or s\modo & 511<>420 Or s\usuario<>PosUsuario():End 1:EndIf
If EnlaceSDK("/etc",carpeta+"/origen/escape"):End 1:EndIf
If CopiarSDK(carpeta+"/origen",carpeta+"/rechazada"):End 1:EndIf
If tipo(carpeta+"/rechazada/escape")<>-2:End 1:EndIf
borrar(carpeta+"/origen"):borrar(carpeta+"/copia"):borrar(carpeta+"/rechazada")
PrintN("CORRECTO: copia SDK con huellas y permisos; enlaces rechazados sin seguirlos.")
