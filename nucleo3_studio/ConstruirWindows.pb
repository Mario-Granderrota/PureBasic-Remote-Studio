EnableExplicit
CompilerIf #PB_Compiler_OS<>#PB_OS_Windows
  CompilerError "Este constructor se ejecuta con PureBasic para Windows."
CompilerEndIf
Define base.s=GetPathPart(#PB_Compiler_File),compilador.s,destino.s,i.i,p.i,n.i,registro.s,error.s,*buf=AllocateMemory(65537),argumentos.s,q.s=Chr(34),salida.s,fuente.s
If Not *buf: End 1: EndIf
compilador=OpenFileRequester("Selecciona pbcompilerc.exe de PureBasic 6.41 x64","C:\Program Files\PureBasic\Compilers\pbcompilerc.exe","Compilador PureBasic|pbcompilerc.exe",0)
If compilador="": End: EndIf
If FileSize(base+"RemoteStudio.pb")<0: MessageRequester("Constructor","Conserva este archivo junto a RemoteStudio.pb y todos sus .pbi."): End 1: EndIf
; Rechazar fuentes que perderian la codificacion de los textos en el compilador.
Define carpeta.i=ExamineDirectory(#PB_Any,base,"*"),nombre.s,archivo.i,Dim cabecera.a(2)
If Not carpeta: MessageRequester("Constructor","No se pudo revisar la carpeta de fuentes."): End 1: EndIf
While NextDirectoryEntry(carpeta)
  nombre=DirectoryEntryName(carpeta)
  If DirectoryEntryType(carpeta)=#PB_DirectoryEntry_File And (LCase(GetExtensionPart(nombre))="pb" Or LCase(GetExtensionPart(nombre))="pbi")
    archivo=ReadFile(#PB_Any,base+nombre)
    If Not archivo: MessageRequester("Constructor","No se pudo leer "+nombre): End 1: EndIf
    n=ReadData(archivo,@cabecera(),3): CloseFile(archivo)
    If n<>3 Or cabecera(0)<>$EF Or cabecera(1)<>$BB Or cabecera(2)<>$BF
      MessageRequester("Codificacion de fuente incorrecta","Guarda como UTF-8 con BOM antes de compilar: "+nombre): End 1
    EndIf
  EndIf
Wend
FinishDirectory(carpeta)
destino=base+"bin_093/"
If FileSize(destino)=-1: CreateDirectory(destino): EndIf
If FileSize(destino)<>-2: MessageRequester("Constructor","No se pudo crear bin_093."): End 1: EndIf
For i=1 To 2
  fuente=StringField("RemoteStudio|pbremote_cli",i,"|")
  salida=StringField("RemoteStudio.exe|pbremote-cli.exe",i,"|")
  If FileSize(destino+salida)<>-1: MessageRequester("Constructor","El archivo ya existe. Conserva una copia o retiralo antes de repetir: "+destino+salida): End 1: EndIf
  argumentos=q+base+fuente+".pb"+q+" -t -o "+q+destino+salida+q
  If i=2: argumentos+" -cl": EndIf
  p=RunProgram(compilador,argumentos,base,#PB_Program_Open|#PB_Program_Read|#PB_Program_Error|#PB_Program_UTF8)
  If Not p: MessageRequester("Constructor","No se pudo ejecutar el compilador."): End 1: EndIf
  registro=""
  Repeat
    n=AvailableProgramOutput(p): If n>65536: n=65536: EndIf
    If n>0
      n=ReadProgramData(p,*buf,n): PokeA(*buf+n,0): registro+PeekS(*buf,-1,#PB_UTF8)
    EndIf
    error=ReadProgramError(p): If error<>"": registro+error+Chr(10): EndIf
    If Not ProgramRunning(p) And AvailableProgramOutput(p)=0: Break: EndIf
    Delay(10)
  ForEver
  WaitProgram(p): n=ProgramExitCode(p): CloseProgram(p)
  If n<>0
    MessageRequester("Compilacion fallida",registro): End 1
  EndIf
Next
FreeMemory(*buf)
MessageRequester("Compilacion terminada","Ejecutables creados en:"+Chr(10)+destino+Chr(10)+"Abre RemoteStudio.exe y carga tu perfil de conexion existente.")
