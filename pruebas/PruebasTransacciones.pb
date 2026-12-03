EnableExplicit
XIncludeFile "../comun/linux/Administracion.pbi"
Procedure ExigirTransaccion(valor.i,mensaje.s)
  If Not valor: PrintN("FALLO: "+mensaje+" "+diagnostico): End 1: EndIf
EndProcedure
Procedure.i CrearArbolPrueba(ruta.s)
  If tipo(ruta)=-1: ProcedureReturn 1: EndIf
  If tipo(ruta)<>-2: ProcedureReturn 0: EndIf
  If Not CrearArbolPrueba(RTrim(GetPathPart(ruta),"/")): ProcedureReturn 0: EndIf
  ProcedureReturn CreateDirectory(ruta)
EndProcedure
Procedure GuardarTransaccion(ruta.s,texto.s,modo.i=420)
  ExigirTransaccion(PublicarInstalacion(ruta,texto,modo),"escribir fixture")
EndProcedure
OpenConsole()
Define raiz.s=RTrim(GetCurrentDirectory(),"/"),sdk.s=ProgramParameter(0),destino.s=ProgramParameter(1),caso.i,codigo.s,sistema.s,texto.s,fuente.s,i.i,ruta.s,registro.s
If CountProgramParameters()<>2 Or tipo(destino)<>-1 Or tipo(raiz+"/comun/linux")<>-1: PrintN("Uso desde la raiz: pruebas_transacciones /ruta/sdk /temporal/vacio"): End 1: EndIf
For caso=1 To 4
  codigo=destino+"/caso-"+Str(caso)+"/codigo": sistema=destino+"/caso-"+Str(caso)+"/fs"
  ExigirTransaccion(CrearArbolPrueba(codigo),"crear codigo temporal")
  ExigirTransaccion(CopyDirectory(raiz+"/comun/linux",codigo,"",#PB_FileSystem_Recursive),"copiar soporte de la sonda")
  texto=LeerTexto(codigo+"/Administracion.pbi")
  texto=ReplaceString(texto,"/var/cache/pbremote",sistema+"/var/cache/pbremote")
  texto=ReplaceString(texto,~"texto=Ejecutar(\"/usr/bin/apt-get\"",~"texto=EjecutarSonda(\"/usr/bin/apt-get\"")
  GuardarTransaccion(codigo+"/Administracion.pbi",texto)
  texto=LeerTexto(raiz+"/nucleo2_sdk/GestionarSDK.pb")
  texto=ReplaceString(texto,"../comun/linux/Administracion.pbi","Administracion.pbi")
  For i=1 To 3
    ruta=StringField("/opt/pbremote|/etc/pbremote|/opt/purebasic",i,"|"): texto=ReplaceString(texto,ruta,sistema+ruta)
  Next
  texto=ReplaceString(texto,"Ejecutar(","EjecutarSonda("): GuardarTransaccion(codigo+"/SDK.pb",texto)
  For i=1 To 5
    ruta=StringField("opt/pbremote/bin|etc/pbremote|var/cache/pbremote|origen/compilers|opt/pbremote/datos/enlace-gui",i,"|")
    ExigirTransaccion(CrearArbolPrueba(sistema+"/"+ruta),"crear sistema de prueba")
  Next
  GuardarTransaccion(sistema+"/etc/pbremote/revision",#RevisionServidor+Chr(10))
  GuardarTransaccion(sistema+"/var/cache/pbremote/operaciones.lock","")
  GuardarTransaccion(sistema+"/opt/pbremote/datos/enlace-gui/enlaces.tsv","")
  texto=~"#!/bin/sh\nprintf 'PureBasic 6.41 - Linux x64\\n'\n"
  GuardarTransaccion(sistema+"/origen/compilers/pbcompilerc",texto,493): GuardarTransaccion(sistema+"/origen/compilers/pbcompiler",texto,493)
  fuente=LeerTexto(raiz+"/pruebas/fixtures/SDKTransaccion.txt")
  fuente=ReplaceString(fuente,"@RAIZ@",sistema): fuente=ReplaceString(fuente,"@CASO@",Str(caso))
  GuardarTransaccion(codigo+"/Prueba.pb",Chr($FEFF)+RemoveString(fuente,Chr($FEFF)))
  registro=Ejecutar(sdk+"/compilers/pbcompilerc",Comillas(codigo+"/Prueba.pb")+" --console --output "+Comillas(codigo+"/prueba"),180000)
  If codigoComando: PrintN(registro+diagnostico): End 1: EndIf
  registro=Ejecutar(codigo+"/prueba","",35000): PrintN(registro)
  If codigoComando: PrintN(diagnostico): End 1: EndIf
Next
PrintN("CORRECTO: cuatro transacciones SDK con limites apt/systemd simulados; copia, huellas, permisos, enlaces, bloqueo y reversion reales en carpetas temporales.")
