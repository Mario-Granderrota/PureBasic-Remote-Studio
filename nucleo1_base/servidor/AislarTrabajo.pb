EnableExplicit
XIncludeFile "00_posix.pbi"
Global NewList parametros.s()
Procedure Anadir(valor.s)
  AddElement(parametros()): parametros()=valor
EndProcedure
Procedure Vincular(origen.s,destino.s)
  Anadir("--ro-bind"): Anadir(origen): Anadir(destino)
EndProcedure
Define directorio.s=ProgramParameter(0),motor.s=ProgramParameter(1),ruta.s=ProgramParameter(2),formato.s=ProgramParameter(3),hilos.s=ProgramParameter(4),optimizar.s=ProgramParameter(5),nombre.s,i.i,compilador.s
If CountProgramParameters()<>6: End 125: EndIf
nombre=RemoveString(RemoveString(directorio,"/var/cache/pbremote/trabajos/trabajo-"),"/datos")
If Len(nombre)<>6 Or directorio<>"/var/cache/pbremote/trabajos/trabajo-"+nombre+"/datos" Or tipo(directorio)<>-1: End 125: EndIf
For i=1 To 6
  If Not FindString("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789",Mid(nombre,i,1)): End 125: EndIf
Next
If motor<>"estado" And motor<>"ejecutar" And motor<>"c" And motor<>"asm": End 125: EndIf
Anadir("/usr/bin/bwrap"): Anadir("--unshare-all"): Anadir("--die-with-parent"): Anadir("--new-session")
Anadir("--cap-drop"): Anadir("ALL"): Anadir("--clearenv")
Anadir("--setenv"): Anadir("PATH"): Anadir("/adaptador:/usr/bin:/bin")
Anadir("--setenv"): Anadir("HOME"): Anadir("/tmp")
Anadir("--setenv"): Anadir("LANG"): Anadir("C.UTF-8")
For i=1 To 8
  nombre=StringField("/usr|/bin|/lib|/lib64|/sbin|/etc/alternatives|/etc/ld.so.cache|/etc/fonts",i,"|")
  If FileSize(nombre)<>-1: Vincular(nombre,nombre): EndIf
Next
Anadir("--proc"): Anadir("/proc"): Anadir("--dev"): Anadir("/dev"): Anadir("--tmpfs"): Anadir("/tmp")
Anadir("--bind"): Anadir(directorio): Anadir("/trabajo"): Anadir("--chdir"): Anadir("/trabajo")
If motor="c" Or motor="asm"
  If ruta="" Or Left(ruta,1)="/" Or FindString("/"+ruta+"/","/../") Or Len(ruta)>512: End 125: EndIf
  If hilos<>"0" And hilos<>"1": End 125: EndIf
  If optimizar<>"0" And optimizar<>"1": End 125: EndIf
  If formato<>"consola" And formato<>"gui" And formato<>"so" And formato<>"check": End 125: EndIf
  If FileSize("/opt/purebasic/compilers/pbcompilerc")<1: End 125: EndIf
  Vincular("/opt/purebasic","/opt/purebasic")
  Anadir("--setenv"): Anadir("PUREBASIC_HOME"): Anadir("/opt/purebasic")
  Anadir("--dir"): Anadir("/adaptador"): Vincular("/opt/pbremote/bin/gcc","/adaptador/gcc")
  If tipo("/opt/pbremote/enlace-gui")=-1
    Vincular("/opt/pbremote/enlace-gui","/adaptador/enlace")
    Anadir("--setenv"): Anadir("PKG_CONFIG_PATH"): Anadir("/adaptador/enlace/pkgconfig")
    Anadir("--setenv"): Anadir("LIBRARY_PATH"): Anadir("/adaptador/enlace/lib")
  EndIf
EndIf
Anadir("--")
Select motor
  Case "estado": Anadir("/usr/bin/true")
  Case "ejecutar": Anadir("/trabajo/programa")
  Default
    compilador="pbcompilerc": If motor="asm": compilador="pbcompiler": EndIf
    Anadir("/opt/purebasic/compilers/"+compilador): Anadir("/trabajo/fuentes/"+ruta)
    Select formato
      Case "check": Anadir("--check")
      Case "so": Anadir("--sharedobject"): Anadir("/trabajo/resultado.so")
      Default
        If formato="consola": Anadir("--console"): EndIf
        Anadir("--output"): Anadir("/trabajo/resultado")
    EndSelect
    If hilos="1": Anadir("--thread"): EndIf
    If optimizar="1": Anadir("--optimizer"): EndIf
EndSelect
Define Dim argumentos.i(ListSize(parametros())),indice.i
ForEach parametros(): argumentos(indice)=UTF8(parametros()): If Not argumentos(indice): End 125: EndIf: indice+1: Next
PosEjecutar("/usr/bin/bwrap",@argumentos()): End 125
