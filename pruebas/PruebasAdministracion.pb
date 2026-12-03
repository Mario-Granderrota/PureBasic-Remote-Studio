EnableExplicit
XIncludeFile "../comun/linux/Manifiesto.pbi"
XIncludeFile "../recuperacion/ComunRecuperacion.pbi"
ImportC ""
  EnlacePrueba.l(destino.p-utf8,ruta.p-utf8) As "symlink"
EndImport
Procedure Exigir(valor.i,mensaje.s)
  If Not valor: PrintN("FALLO: "+mensaje): End 1: EndIf
EndProcedure
Procedure EscribirPrueba(ruta.s,texto.s)
  Protected f.i=CreateFile(#PB_Any,ruta)
  Exigir(Bool(f),"crear archivo de prueba")
  WriteString(f,texto,#PB_UTF8): CloseFile(f)
EndProcedure
OpenConsole()
Define carpeta.s=ProgramParameter(0),f.i,p.i,fd.i,registro.s,huella.s,texto.s
If ProgramParameter(0)="--salida-larga"
  Print(LSet("",65535,"a")+"éfin"): End 0
EndIf
If ProgramParameter(0)="--salida-utf8"
  Print(LSet("",32000,"a")+"áéíóú · creación"): End 0
EndIf
If ProgramParameter(0)="--bloqueo"
  fd=PosAbrir(ProgramParameter(1),$A0000,0)
  If fd<0 Or PosBloquear(fd,2): End 1: EndIf
  EscribirPrueba(ProgramParameter(1)+".listo","1")
  Delay(350): PosCerrar(fd): End 0
EndIf
Exigir(Bool(carpeta<>"" And tipo(carpeta)=-1),"carpeta temporal de prueba")
texto=Ejecutar(ProgramFilename(),"--salida-larga")
Exigir(Bool(codigoComando=0 And salidaTruncada),"detectar salida administrativa truncada")
texto=Ejecutar(ProgramFilename(),"--salida-utf8")
Exigir(Bool(codigoComando=0 And Not salidaTruncada And Right(texto,Len("áéíóú · creación"))="áéíóú · creación"),"conservar UTF-8 entre lecturas")
EscribirPrueba(carpeta+"/ajeno.txt","dato ajeno")
Exigir(Bool(RetirarCreacionAdmin(carpeta+"/ajeno.txt",0) And LeerTexto(carpeta+"/ajeno.txt")="dato ajeno"),"reversion conserva archivo ajeno")
Exigir(Bool(RetirarCreacionAdmin(carpeta+"/ajeno.txt",1) And tipo(carpeta+"/ajeno.txt")=-2),"reversion retira archivo propio")
Exigir(Bool(CreateDirectory(carpeta+"/datos")),"crear datos")
EscribirPrueba(carpeta+"/datos/a.txt","original")
errorManifiesto="": registro=ManifiestoArbol(carpeta+"/datos",carpeta+"/datos")
Exigir(Bool(errorManifiesto="" And registro<>""),"inventario completo")
EscribirPrueba(carpeta+"/datos/ARCHIVOS.sha256",registro)
Exigir(Bool(ValidarManifiestoAdmin(carpeta+"/datos")),"aceptar manifiesto integro")
EscribirPrueba(carpeta+"/datos/extra.txt","extra")
Exigir(Bool(Not ValidarManifiestoAdmin(carpeta+"/datos")),"rechazar archivo sin inventariar")
DeleteFile(carpeta+"/datos/extra.txt")
EscribirPrueba(carpeta+"/datos/a.txt","alterado")
Exigir(Bool(Not ValidarManifiestoAdmin(carpeta+"/datos")),"rechazar archivo alterado")
EscribirPrueba(carpeta+"/datos/a.txt","original")
EscribirPrueba(carpeta+"/datos/ARCHIVOS.sha256",registro+registro)
Exigir(Bool(Not ValidarManifiestoAdmin(carpeta+"/datos")),"rechazar registros duplicados")
EscribirPrueba(carpeta+"/datos/ARCHIVOS.sha256",registro)
Exigir(Bool(EnlacePrueba(carpeta+"/no-existe",carpeta+"/datos/roto")=0),"crear enlace roto")
Exigir(Bool(Not ValidarManifiestoAdmin(carpeta+"/datos") And Not DestinoLibreRecuperacion(carpeta+"/datos/roto")),"rechazar enlaces rotos en paquete y destino")
Exigir(Bool(DestinoLibreRecuperacion(carpeta+"/ausente")),"distinguir destino ausente")
Exigir(Bool(RetirarCreacionAdmin(carpeta+"/datos",0,1) And tipo(carpeta+"/datos")=-1),"conservar arbol ajeno")
Exigir(Bool(RetirarCreacionAdmin(carpeta+"/datos",1,1) And tipo(carpeta+"/datos")=-2),"retirar arbol propio sin seguir enlaces")
EscribirPrueba(carpeta+"/operaciones.lock","")
p=RunProgram(ProgramFilename(),"--bloqueo "+Comillas(carpeta+"/operaciones.lock"),"",#PB_Program_Open)
Exigir(Bool(p),"iniciar contendiente de bloqueo")
f=ElapsedMilliseconds()
While tipo(carpeta+"/operaciones.lock.listo")=-2 And ElapsedMilliseconds()-f<3000: Delay(10): Wend
Exigir(Bool(tipo(carpeta+"/operaciones.lock.listo")>=0),"sincronizar contendiente")
Exigir(Bool(Not BloquearOperacionesAdmin(50,carpeta+"/operaciones.lock")),"respetar plazo de bloqueo ocupado")
Exigir(Bool(BloquearOperacionesAdmin(2000,carpeta+"/operaciones.lock")),"esperar liberacion transitoria del bloqueo")
PosCerrar(bloqueoOperacion): bloqueoOperacion=-1
WaitProgram(p): Exigir(Bool(ProgramExitCode(p)=0),"cerrar contendiente"): CloseProgram(p)
DeleteFile(carpeta+"/operaciones.lock"): DeleteFile(carpeta+"/operaciones.lock.listo")
PrintN("CORRECTO: captura UTF-8, truncamiento, reversion propia, manifiesto exacto, enlaces rotos y contencion real de flock.")
