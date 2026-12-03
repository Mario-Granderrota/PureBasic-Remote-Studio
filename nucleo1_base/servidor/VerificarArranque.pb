EnableExplicit
#SondaAgente=1
XIncludeFile "GraficoAgente.pb"
OpenConsole()
Define pid.i,estado.l,*patron=UTF8(GetPathPart(ProgramFilename())+".arranque-XXXXXX"),fd.i,ruta.s
pid=LanzarHijo("/usr/bin/true","")
If pid<=0: PrintN("FALLO: arranque de true: "+errorArranque): End 1: EndIf
If PosEsperar(pid,@estado,0)<=0 Or estado<>0: PrintN("FALLO: retorno de true"): End 1: EndIf
pid=LanzarHijo("/usr/bin/sh","-c|exit 125")
If pid<=0 Or errorArranque<>"": PrintN("FALLO: confusion entre exec y retorno de la aplicacion"): End 1: EndIf
If PosEsperar(pid,@estado,0)<=0 Or ((estado>>8)&255)<>125: PrintN("FALLO: retorno de aplicacion 125"): End 1: EndIf
pid=LanzarHijo("/pbremote-ruta-de-prueba-inexistente-092","")
If pid>0 Or Not FindString(errorArranque,"POSIX 2 "): PrintN("FALLO: diagnostico de ejecutable ausente: "+errorArranque): End 1: EndIf
If Not *patron: End 1: EndIf
fd=PosTemporal(*patron): ruta=PeekS(*patron,-1,#PB_UTF8): FreeMemory(*patron)
If fd<0: PrintN("FALLO: archivo temporal de prueba"): End 1: EndIf
PosCerrar(fd)
pid=LanzarHijo(ruta,"")
PosQuitar(ruta)
If pid>0 Or Not FindString(errorArranque,"POSIX 13 "): PrintN("FALLO: diagnostico de permisos de ejecucion: "+errorArranque): End 1: EndIf
PrintN("CORRECTO: exec real, retorno 125 de aplicacion y errores POSIX 2 y 13 diferenciados.")
