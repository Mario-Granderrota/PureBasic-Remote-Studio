; Linux x64: llamadas al sistema y libc desde PureBasic. No requiere codigo C propio.
Structure EstadoPosix
  dispositivo.q: nodo.q: enlaces.q
  modo.l: usuario.l: grupo.l: relleno.l
  especial.q: tam.q: bloque.q: bloques.q
  acceso.q: accesoNano.q: cambio.q: cambioNano.q: creacion.q: creacionNano.q
  reservado.q[3]
EndStructure
Structure EspacioPosix
  valores.i[11]
  reservado.l[6]
EndStructure
Structure DireccionLocal
  familia.u
  ruta.a[108]
EndStructure
Structure PlazoPosix
  segundos.i: micros.i
EndStructure
ImportC ""
  PosAbrir.i(ruta.p-utf8,banderas.l,modo.l) As "open"
  PosAbrirEn.i(fd.l,ruta.p-utf8,banderas.l,modo.l) As "openat"
  PosCerrar.l(fd.l) As "close"
  PosLeer.i(fd.l,*datos,tam.i) As "read"
  PosEscribir.i(fd.l,*datos,tam.i) As "write"
  PosEstado.l(ruta.p-utf8,*estado.EstadoPosix) As "lstat"
  PosEstadoEn.l(fd.l,ruta.p-utf8,*estado.EstadoPosix,banderas.l) As "fstatat"
  PosEspacio.l(ruta.p-utf8,*estado.EspacioPosix) As "statvfs"
  PosBloquear.l(fd.l,operacion.l) As "flock"
  PosSincronizar.l(fd.l) As "fsync"
  PosTemporal.l(*ruta) As "mkstemp"
  PosCarpetaTemporal.i(*ruta) As "mkdtemp"
  PosRenombrar.l(origen.p-utf8,destino.p-utf8) As "rename"
  PosMover.l(fdOrigen.l,origen.p-utf8,fdDestino.l,destino.p-utf8,banderas.l) As "renameat2"
  PosQuitar.l(ruta.p-utf8) As "unlink"
  PosQuitarEn.l(fd.l,ruta.p-utf8,banderas.l) As "unlinkat"
  PosDirectorio.i(ruta.p-utf8) As "opendir"
  PosDirectorioFD.i(fd.l) As "fdopendir"
  PosSiguiente.i(*directorio) As "readdir"
  PosCerrarDirectorio.l(*directorio) As "closedir"
  PosDescriptorDirectorio.l(*directorio) As "dirfd"
  PosError.i() As "__errno_location"
  PosFork.l() As "fork"
  PosDuplicar.l(origen.l,destino.l) As "dup2"
  PosCerrarRango.l(primero.l,ultimo.l,banderas.l) As "close_range"
  PosEjecutar.l(ruta.p-utf8,*argumentos) As "execv"
  PosEsperar.l(pid.l,*estado,opciones.l) As "waitpid"
  PosSalir(codigo.l) As "_exit"
  PosLimite.l(recurso.l,*limite) As "setrlimit"
  PosSocket.l(dominio.l,tipo.l,protocolo.l) As "socket"
  PosConectar.l(fd.l,*direccion,tam.l) As "connect"
  PosVincular.l(fd.l,*direccion,tam.l) As "bind"
  PosEscuchar.l(fd.l,pendientes.l) As "listen"
  PosAceptar.l(fd.l,*direccion,*tam,banderas.l) As "accept4"
  PosOpcion.l(fd.l,nivel.l,opcion.l,*valor,tam.l) As "setsockopt"
  PosObtenerOpcion.l(fd.l,nivel.l,opcion.l,*valor,*tam) As "getsockopt"
  PosEnviar.i(fd.l,*datos,tam.i,banderas.l) As "send"
  PosApagar.l(fd.l,modo.l) As "shutdown"
  PosAlarma.l(segundos.l) As "alarm"
  PosSenal.i(senal.l,manejador.i) As "signal"
  PosUsuario.l() As "geteuid"
  PosGrupo.l() As "getegid"
  PosUmask.l(mascara.l) As "umask"
  PosPermisos.l(ruta.p-utf8,modo.l) As "chmod"
EndImport
Procedure.i ErrorPosix()
  ProcedureReturn PeekL(PosError())
EndProcedure
Procedure.i TipoEstado(*s.EstadoPosix)
  If *s\modo & $F000=$4000: ProcedureReturn -1: EndIf
  If *s\modo & $F000=$8000 And *s\enlaces=1: ProcedureReturn *s\tam: EndIf
  ProcedureReturn -3
EndProcedure
Procedure.i tipo(ruta.s)
  Protected estado.EstadoPosix
  If PosEstado(ruta,@estado): If ErrorPosix()=2: ProcedureReturn -2: Else: ProcedureReturn -3: EndIf: EndIf
  ProcedureReturn TipoEstado(@estado)
EndProcedure
Procedure.i libre(ruta.s)
  Protected estado.EspacioPosix
  If PosEspacio(ruta,@estado): ProcedureReturn -1: EndIf
  ProcedureReturn estado\valores[4]*estado\valores[1]
EndProcedure
Procedure.i LeerTramaFD(fd.i,*datos,capacidad.i)
  Protected total.i,n.i,i.i
  While total<capacidad
    n=PosLeer(fd,*datos+total,capacidad-total)
    If n<0 And ErrorPosix()=4: Continue: EndIf
    If n<=0: ProcedureReturn -1: EndIf
    For i=0 To n-1
      Select PeekA(*datos+total+i)
        Case 0: ProcedureReturn -1
        Case 10
          If i<>n-1: ProcedureReturn -1: EndIf
          PokeA(*datos+total+i,0): ProcedureReturn total+i
      EndSelect
    Next
    total+n
  Wend
  ProcedureReturn -1
EndProcedure
Procedure.i EnviarFD(fd.i,*datos,tam.i,socket.i=0)
  Protected n.i,enviados.i
  While enviados<tam
    If socket: n=PosEnviar(fd,*datos+enviados,tam-enviados,$4000): Else: n=PosEscribir(fd,*datos+enviados,tam-enviados): EndIf
    If n<0 And ErrorPosix()=4: Continue: EndIf
    If n<=0: ProcedureReturn #False: EndIf
    enviados+n
  Wend
  ProcedureReturn #True
EndProcedure
Procedure.i leer_trama(*datos,capacidad.i)
  ProcedureReturn LeerTramaFD(0,*datos,capacidad)
EndProcedure
Procedure.i enviar_trama(*datos,tam.i)
  Protected lf.a=10
  ProcedureReturn Bool(tam>=0 And tam<12*1024*1024 And EnviarFD(1,*datos,tam) And EnviarFD(1,@lf,1))
EndProcedure
Procedure.i bloquear()
  Protected fd.i=PosAbrir("/var/cache/pbremote/operaciones.lock",$A0042,384)
  If fd<0: ProcedureReturn #False: EndIf
  If PosBloquear(fd,6): PosCerrar(fd): ProcedureReturn #False: EndIf
  ProcedureReturn #True
EndProcedure
Procedure.i SincronizarDirectorio(ruta.s)
  Protected fd.i=PosAbrir(ruta,$90000,0),ok.i
  If fd<0: ProcedureReturn #False: EndIf
  ok=Bool(PosSincronizar(fd)=0): PosCerrar(fd): ProcedureReturn ok
EndProcedure
Procedure.i publicar(ruta.s,*datos,tam.i)
  Protected *nombre=UTF8("/srv/pbremote/temporales/pbremote-XXXXXX"),fd.i,ok.i,temporal.s
  If Not *nombre: ProcedureReturn #False: EndIf
  fd=PosTemporal(*nombre): temporal=PeekS(*nombre,-1,#PB_UTF8): FreeMemory(*nombre)
  If fd<0: ProcedureReturn #False: EndIf
  ok=Bool(EnviarFD(fd,*datos,tam) And PosSincronizar(fd)=0)
  If PosCerrar(fd): ok=#False: EndIf
  If ok: ok=Bool(PosRenombrar(temporal,ruta)=0): EndIf
  If ok: ok=Bool(SincronizarDirectorio(RTrim(GetPathPart(ruta),"/")) And SincronizarDirectorio("/srv/pbremote/temporales")): EndIf
  PosQuitar(temporal): ProcedureReturn ok
EndProcedure
Procedure.i crear_trabajo(*datos,capacidad.i)
  Protected ruta.s="/var/cache/pbremote/trabajos/trabajo-XXXXXX"
  If capacidad<=StringByteLength(ruta,#PB_UTF8): ProcedureReturn #False: EndIf
  PokeS(*datos,ruta,-1,#PB_UTF8): ProcedureReturn Bool(PosCarpetaTemporal(*datos)<>0)
EndProcedure
Procedure.i limpiar_temporales()
  Protected d.i=PosDirectorio("/srv/pbremote/temporales"),*e,n.s,s.EstadoPosix,ok.i=#True
  If Not d: ProcedureReturn #False: EndIf
  Repeat
    *e=PosSiguiente(d): If Not *e: Break: EndIf
    n=PeekS(*e+19,-1,#PB_UTF8): If n="." Or n="..": Continue: EndIf
    If Left(n,9)<>"pbremote-" Or PosEstadoEn(PosDescriptorDirectorio(d),n,@s,256) Or TipoEstado(@s)<0 Or PosQuitarEn(PosDescriptorDirectorio(d),n,0)
      ok=#False: Break
    EndIf
  ForEver
  PosCerrarDirectorio(d): ProcedureReturn ok
EndProcedure
Procedure.i mover(origen.s,destino.s)
  ProcedureReturn Bool(PosMover(-100,origen,-100,destino,1)=0)
EndProcedure
Procedure.i BorrarEn(padre.i,nombre.s)
  Protected s.EstadoPosix,fd.i,d.i,*e,n.s,ok.i=#True
  If PosEstadoEn(padre,nombre,@s,256): ProcedureReturn #False: EndIf
  Select TipoEstado(@s)
    Case -1
      fd=PosAbrirEn(padre,nombre,$B0000,0): If fd<0: ProcedureReturn #False: EndIf
      d=PosDirectorioFD(fd): If Not d: PosCerrar(fd): ProcedureReturn #False: EndIf
      Repeat
        *e=PosSiguiente(d): If Not *e: Break: EndIf
        n=PeekS(*e+19,-1,#PB_UTF8): If n="." Or n="..": Continue: EndIf
        If Not BorrarEn(fd,n): ok=#False: Break: EndIf
      ForEver
      PosCerrarDirectorio(d)
      ProcedureReturn Bool(ok And PosQuitarEn(padre,nombre,512)=0)
    Case -3: ProcedureReturn Bool(PosQuitarEn(padre,nombre,0)=0) ; Desvincular sin seguir enlaces, FIFO o sockets.
    Default: ProcedureReturn Bool(PosQuitarEn(padre,nombre,0)=0)
  EndSelect
EndProcedure
Procedure.i borrar(ruta.s)
  Protected fd.i=PosAbrir(RTrim(GetPathPart(ruta),"/"),$B0000,0),ok.i
  If fd<0: ProcedureReturn #False: EndIf
  ok=BorrarEn(fd,GetFilePart(ruta)): PosCerrar(fd): ProcedureReturn ok
EndProcedure
Procedure.i ConectarLocal(ruta.s,segundos.i=9)
  Protected fd.i=PosSocket(1,$80001,0),u.DireccionLocal,plazo.PlazoPosix
  If fd<0 Or StringByteLength(ruta,#PB_UTF8)>107
    If fd>=0: PosCerrar(fd): EndIf
    ProcedureReturn -1
  EndIf
  plazo\segundos=segundos: PosOpcion(fd,1,20,@plazo,SizeOf(PlazoPosix)): PosOpcion(fd,1,21,@plazo,SizeOf(PlazoPosix))
  u\familia=1: PokeS(@u\ruta[0],ruta,-1,#PB_UTF8)
  If PosConectar(fd,@u,SizeOf(DireccionLocal)): PosCerrar(fd): ProcedureReturn -1: EndIf
  ProcedureReturn fd
EndProcedure
Procedure.i grafico(*peticion,tam.i,*respuesta,capacidad.i)
  Protected fd.i=ConectarLocal("/run/pbremote-gui/control.sock"),n.i=-1,lf.a=10
  If fd<0: ProcedureReturn -1: EndIf
  If EnviarFD(fd,*peticion,tam,1) And EnviarFD(fd,@lf,1,1): n=LeerTramaFD(fd,*respuesta,capacidad): EndIf
  PosCerrar(fd): ProcedureReturn n
EndProcedure
Procedure.i trabajo(dir.s,motor.s,ruta.s,formato.s,hilos.s,opt.s,registro.s)
  Protected pid.i,estado.l,fd.i,entrada.i,i.i,resultado.i=125
  Protected Dim argumentos.s(13),Dim punteros.i(14),Dim limites.q(1)
  argumentos(0)="timeout": argumentos(1)="-k": argumentos(2)="2s": argumentos(3)="150s"
  If motor="estado": argumentos(3)="10s": ElseIf motor="ejecutar": argumentos(3)="20s": EndIf
  argumentos(4)="/opt/pbremote/bin/aislar_trabajo": argumentos(5)=dir: argumentos(6)=motor: argumentos(7)=ruta
  argumentos(8)=formato: argumentos(9)=hilos: argumentos(10)=opt
  For i=0 To 10
    punteros(i)=UTF8(argumentos(i))
    If Not punteros(i)
      For i=0 To 10: If punteros(i): FreeMemory(punteros(i)): EndIf: Next
      ProcedureReturn 125
    EndIf
  Next
  pid=PosFork()
  If pid=0
    fd=PosAbrir(registro,$A00C1,384): entrada=PosAbrir("/dev/null",0,0)
    If fd<0 Or entrada<0 Or PosDuplicar(fd,1)<0 Or PosDuplicar(fd,2)<0 Or PosDuplicar(entrada,0)<0: PosSalir(125): EndIf
    PosCerrar(fd): PosCerrar(entrada): limites(0)=16*1024*1024: limites(1)=limites(0)
    If PosLimite(1,@limites()) Or PosCerrarRango(3,-1,0): PosSalir(125): EndIf
    PosEjecutar("/usr/bin/timeout",@punteros()): PosSalir(125)
  EndIf
  If pid>0
    Repeat
      i=PosEsperar(pid,@estado,0)
    Until i>=0 Or ErrorPosix()<>4
    If i>0
      If estado & $7F=0: resultado=(estado>>8)&255: Else: resultado=128+(estado & $7F): EndIf
    EndIf
  EndIf
  For i=0 To 10: FreeMemory(punteros(i)): Next
  ProcedureReturn resultado
EndProcedure
