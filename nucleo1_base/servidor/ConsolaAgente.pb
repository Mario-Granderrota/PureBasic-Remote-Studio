EnableExplicit
UseSHA2Fingerprint()
XIncludeFile "00_posix.pbi"
XIncludeFile "01_protocolo.pbi"
Structure SondeoConsola
  fd.l: eventos.w: recibidos.w
EndStructure
ImportC ""
  ConsolaMaestro.l(banderas.l) As "posix_openpt"
  ConsolaPermitir.l(fd.l) As "grantpt"
  ConsolaDesbloquear.l(fd.l) As "unlockpt"
  ConsolaNombre.i(fd.l) As "ptsname"
  ConsolaSesion.l() As "setsid"
  ConsolaControl.l(fd.l,peticion.i,argumento.i) As "ioctl"
  ConsolaSondear.l(*fds,total.i,plazo.l) As "poll"
  ConsolaMatar.l(pid.l,senal.l) As "kill"
EndImport
If ProgramParameter(0)="--version": OpenConsole(): PrintN("ConsolaAgente PureBasic 0.8.1"): End: EndIf
PosSenal(13,1)
Define maestro.i=ConsolaMaestro($80902),esclavo.s,pid.i,fd.i,estado.l,terminado.i,codigo.i=125,n.i,i.i,leidos.i,recibidos.i,texto.s,*envio,*nombre
Define Dim fds.SondeoConsola(1),Dim argumentos.i(1),Dim medidas.w(3)
Define *registro=AllocateMemory(262144),*bloque=AllocateMemory(16385),*orden=AllocateMemory(16385),*datos,tam.i,op.s
If maestro<0 Or Not *registro Or Not *bloque Or Not *orden: End 1: EndIf
If ConsolaPermitir(maestro) Or ConsolaDesbloquear(maestro): End 1: EndIf
esclavo=PeekS(ConsolaNombre(maestro),-1,#PB_UTF8)
medidas(0)=24: medidas(1)=100: ConsolaControl(maestro,$5414,@medidas())
SetEnvironmentVariable("TERM","dumb"): SetEnvironmentVariable("HOME","/tmp"): SetEnvironmentVariable("LANG","C.UTF-8")
argumentos(0)=UTF8("/trabajo/programa"): If Not argumentos(0): End 1: EndIf
pid=PosFork()
If pid=0
  PosCerrar(maestro)
  If ConsolaSesion()<0: PosSalir(125): EndIf
  fd=PosAbrir(esclavo,2,0)
  If fd<0 Or ConsolaControl(fd,$540E,0)<0 Or PosDuplicar(fd,0)<0 Or PosDuplicar(fd,1)<0 Or PosDuplicar(fd,2)<0: PosSalir(125): EndIf
  PosCerrarRango(3,-1,0): PosEjecutar("/trabajo/programa",@argumentos()): PosSalir(125)
EndIf
FreeMemory(argumentos(0)): If pid<0: End 1: EndIf
fds(0)\fd=0: fds(0)\eventos=1: fds(1)\fd=maestro: fds(1)\eventos=1
Repeat
  i=ConsolaSondear(@fds(),2,50)
  If i<0 And ErrorPosix()<>4: Break: EndIf
  If fds(1)\recibidos & (1|16)
    n=PosLeer(maestro,*bloque,16384)
    If n>0
      If leidos+n>262144
        tam=leidos+n-262144: MoveMemory(*registro+tam,*registro,leidos-tam): leidos-tam
      EndIf
      CopyMemory(*bloque,*registro+leidos,n): leidos+n
    ElseIf n=0 Or ErrorPosix()=5
      fds(1)\fd=-1 ; Evitar sondeo continuo de un PTY cuyo proceso ya ha cerrado.
    EndIf
  EndIf
  If Not terminado And PosEsperar(pid,@estado,1)>0
    terminado=1: If estado & $7F=0: codigo=(estado>>8)&255: Else: codigo=128+(estado & $7F): EndIf
  EndIf
  If fds(0)\recibidos & 1
    n=LeerTramaFD(0,*orden,16384): If n<0: Break: EndIf
    peticion=Analizar(PeekS(*orden,-1,#PB_UTF8)): respuesta=CreateJSON(#PB_Any): salida=SetJSONObject(JSONValue(respuesta)): errorTexto=""
    If peticion
      entrada=JSONValue(peticion): op=Cadena("op")
      If op="evento" And Not terminado
        texto=Cadena("tecla")
        If StringByteLength(texto,#PB_UTF8)>4096: errorTexto="Entrada excesiva"
        Else
          *datos=UTF8(texto)
          If *datos
            If Not EnviarFD(maestro,*datos,StringByteLength(texto,#PB_UTF8)): errorTexto="No se pudo enviar la entrada": EndIf
            FreeMemory(*datos)
          EndIf
        EndIf
      ElseIf op<>"ver" And op<>"evento": errorTexto="Orden no admitida"
      EndIf
      FreeJSON(peticion)
    Else: errorTexto="Orden no valida"
    EndIf
    Texto("datos",Base64Encoder(*registro,leidos)): Texto("sha256",LCase(Fingerprint(*registro,leidos,#PB_Cipher_SHA2,256)))
    Numero("tam",leidos): Numero("codigo",codigo): Logico("activo",Bool(Not terminado)): Texto("modo","consola")
    Logico("ok",Bool(errorTexto="")): Texto("mensaje",errorTexto): texto=ComposeJSON(respuesta): FreeJSON(respuesta): *envio=UTF8(texto)
    If Not *envio: Break: EndIf
    i=enviar_trama(*envio,StringByteLength(texto,#PB_UTF8)): FreeMemory(*envio): If Not i: Break: EndIf
  ElseIf fds(0)\recibidos & (8|16): Break
  EndIf
ForEver
If Not terminado: ConsolaMatar(pid,9): PosEsperar(pid,@estado,0): EndIf
PosCerrar(maestro): FreeMemory(*registro): FreeMemory(*bloque): FreeMemory(*orden)
