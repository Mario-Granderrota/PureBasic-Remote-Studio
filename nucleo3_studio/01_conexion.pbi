DeclareModule Conexion
  Declare.i IPValida(ip.s)
  Declare.i HostsValido(ruta.s)
  Declare.s Resolver(base.s,ruta.s)
  Declare.s Directorio(ruta.s)
  Declare.s Relativa(base.s,ruta.s)
  Declare.i RutasSSHValidas(clave.s,hosts.s)
EndDeclareModule
Module Conexion
Procedure.i IPValida(ip.s)
  Protected i.i, parte.s, j.i, letra.i
  If CountString(ip,".") <> 3 : ProcedureReturn #False : EndIf
  For i=1 To 4
    parte=StringField(ip,i,".")
    If Len(parte)<1 Or Len(parte)>3 : ProcedureReturn #False : EndIf
    If Len(parte)>1 And Left(parte,1)="0" : ProcedureReturn #False : EndIf
    For j=1 To Len(parte)
      letra=Asc(Mid(parte,j,1))
      If letra<48 Or letra>57 : ProcedureReturn #False : EndIf
    Next
    If Val(parte)>255 : ProcedureReturn #False : EndIf
  Next
  ProcedureReturn #True
EndProcedure
Procedure.i HostsValido(ruta.s)
  Protected i.i, letra.s
  If ruta="" : ProcedureReturn #False : EndIf
  For i=1 To Len(ruta)
    letra=Mid(ruta,i,1)
    If Not FindString("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_./:-",letra) : ProcedureReturn #False : EndIf
  Next
  ProcedureReturn #True
EndProcedure
; CONTRATO C92: las rutas relativas de un perfil se interpretan respecto de su archivo, nunca del directorio de trabajo del orquestador.
Procedure.s Directorio(ruta.s)
  Protected i.i
  CompilerIf #PB_Compiler_OS = #PB_OS_Windows
    ruta=ReplaceString(ruta,"\","/")
  CompilerEndIf
  For i=Len(ruta) To 1 Step -1
    If Mid(ruta,i,1)="/" : ProcedureReturn Left(ruta,i) : EndIf
  Next
  ProcedureReturn ""
EndProcedure
Procedure.i Absoluta(ruta.s)
  CompilerIf #PB_Compiler_OS = #PB_OS_Windows
    ProcedureReturn Bool(Len(ruta)>=3 And Mid(ruta,2,2)=":/" And FindString("ABCDEFGHIJKLMNOPQRSTUVWXYZ",UCase(Left(ruta,1))))
  CompilerElse
    ProcedureReturn Bool(Left(ruta,1)="/")
  CompilerEndIf
EndProcedure
Procedure.s Resolver(base.s,ruta.s)
  Protected i.i,parte.s
  CompilerIf #PB_Compiler_OS = #PB_OS_Windows
    ruta=ReplaceString(ruta,"\","/") : base=ReplaceString(base,"\","/")
  CompilerEndIf
  If ruta="" : ProcedureReturn "" : EndIf
  If Absoluta(ruta) : ProcedureReturn ruta : EndIf
  If Not Absoluta(base) Or Right(base,1)<>"/" Or Left(ruta,1)="/" Or FindString(ruta,":") : ProcedureReturn "" : EndIf
  If Left(ruta,2)="./" : ruta=Mid(ruta,3) : EndIf
  For i=1 To CountString(ruta,"/")+1
    parte=StringField(ruta,i,"/")
    If parte="" Or parte="." Or parte=".." : ProcedureReturn "" : EndIf
  Next
  ProcedureReturn base+ruta
EndProcedure
Procedure.s Relativa(base.s,ruta.s)
  Protected completa.s=Resolver(base,ruta)
  If completa="" : ProcedureReturn "" : EndIf
  CompilerIf #PB_Compiler_OS = #PB_OS_Windows
    base=ReplaceString(base,"\","/")
    If LCase(Left(completa,Len(base)))=LCase(base) And Len(completa)>Len(base) : ProcedureReturn Mid(completa,Len(base)+1) : EndIf
  CompilerElse
    If Left(completa,Len(base))=base And Len(completa)>Len(base) : ProcedureReturn Mid(completa,Len(base)+1) : EndIf
  CompilerEndIf
  ProcedureReturn completa
EndProcedure
Procedure.i RutasSSHValidas(clave.s,hosts.s)
  Protected ruta.s,i.i,j.i,c.i,base.s
  ; CONTRATO C93: no permitir expansion de tokens o variables de OpenSSH ni caracteres de control en rutas de identidad.
  For j=0 To 1
    If j=0 : ruta=clave : Else : ruta=hosts : EndIf
    CompilerIf #PB_Compiler_OS = #PB_OS_Windows
      ruta=ReplaceString(ruta,"\","/")
    CompilerEndIf
    If Not Absoluta(ruta) Or Right(ruta,1)="/" : ProcedureReturn #False : EndIf
    For i=1 To Len(ruta)
      c=Asc(Mid(ruta,i,1))
      If c<32 Or c=127 Or c=34 Or c=37 Or c=36 Or c=92 : ProcedureReturn #False : EndIf
    Next
    If FileSize(ruta)<1 : ProcedureReturn #False : EndIf
  Next
  base=Mid(hosts,Len(Directorio(hosts))+1)
  If Not HostsValido(base) Or FindString(base,"/") Or FindString(base,":") Or base="." Or base=".." : ProcedureReturn #False : EndIf
  ProcedureReturn #True
EndProcedure
EndModule
