EnableExplicit
UseSHA2Fingerprint()
XIncludeFile "00_posix.pbi"
XIncludeFile "01_protocolo.pbi"
Global salidaTruncada.i
Global diagnostico.s,codigoComando.i,bloqueoInstalacion.i=-1,bloqueoOperacion.i=-1
Procedure.s Comillas(valor.s)
  If FindString(valor,Chr(34)) Or FindString(valor,Chr(10)) Or FindString(valor,Chr(13)): ProcedureReturn "": EndIf
  ProcedureReturn Chr(34)+valor+Chr(34)
EndProcedure
; Recortar solamente delimitadores externos de la salida administrativa.
; LeerTexto conserva los bytes de los archivos; no normalizar datos de usuario.
Procedure.s LimpiarSalida(texto.s)
  Protected inicio.i=1,fin.i=Len(texto),blancos.s=Chr(9)+Chr(10)+Chr(13)+" "
  While inicio<=fin And FindString(blancos,Mid(texto,inicio,1)): inicio+1: Wend
  While fin>=inicio And FindString(blancos,Mid(texto,fin,1)): fin-1: Wend
  If inicio>fin: ProcedureReturn "": EndIf
  ProcedureReturn Mid(texto,inicio,fin-inicio+1)
EndProcedure
Procedure.s Ejecutar(archivo.s,parametros.s,plazo.i=35000)
  Protected p.i=RunProgram(archivo,parametros,"",#PB_Program_Open|#PB_Program_Read|#PB_Program_Error|#PB_Program_UTF8),texto.s,error.s,n.i,inicio.i,total.i,copiar.i,*captura=AllocateMemory(65537),*buf=AllocateMemory(65537)
  codigoComando=125: diagnostico="": salidaTruncada=0
  If Not p Or Not *buf Or Not *captura
    If p: KillProgram(p): CloseProgram(p): EndIf
    If *buf: FreeMemory(*buf): EndIf
    If *captura: FreeMemory(*captura): EndIf
    diagnostico="No se pudo ejecutar "+archivo: ProcedureReturn ""
  EndIf
  inicio=ElapsedMilliseconds()
  Repeat
    n=AvailableProgramOutput(p)
    If n>0
      If n>65536: n=65536: EndIf
      n=ReadProgramData(p,*buf,n)
      If n>0
        copiar=n: If copiar>65536-total: copiar=65536-total: salidaTruncada=1: EndIf
        If copiar>0: CopyMemory(*buf,*captura+total,copiar): total+copiar: EndIf
      EndIf
    EndIf
    error=ReadProgramError(p): If error<>"" And Len(diagnostico)<65536: diagnostico+error+Chr(10): EndIf
    If Not ProgramRunning(p) And AvailableProgramOutput(p)=0: Break: EndIf
    If ElapsedMilliseconds()-inicio>plazo: KillProgram(p): diagnostico+"Plazo agotado": Break: EndIf
    Delay(10)
  ForEver
  WaitProgram(p): codigoComando=ProgramExitCode(p): CloseProgram(p): FreeMemory(*buf)
  texto=PeekS(*captura,total,#PB_UTF8|#PB_ByteLength): FreeMemory(*captura)
  ProcedureReturn LimpiarSalida(texto)
EndProcedure
Procedure.s LeerTexto(ruta.s)
  Protected f.i=ReadFile(#PB_Any,ruta),texto.s,tam.i,*buf
  If Not f: ProcedureReturn "": EndIf
  tam=Lof(f)
  If tam>=0 And tam<1024*1024
    *buf=AllocateMemory(tam+1)
    If *buf
      If ReadData(f,*buf,tam)=tam: texto=PeekS(*buf,-1,#PB_UTF8): EndIf
      FreeMemory(*buf)
    EndIf
  EndIf
  CloseFile(f): ProcedureReturn texto
EndProcedure
Procedure.i PublicarInstalacion(ruta.s,contenido.s,modo.i)
  Protected *nombre=UTF8(GetPathPart(ruta)+".pbremote071-XXXXXX"),fd.i,temporal.s,*bytes=UTF8(contenido),ok.i
  If Not *nombre Or Not *bytes
    If *nombre: FreeMemory(*nombre): EndIf
    If *bytes: FreeMemory(*bytes): EndIf
    ProcedureReturn #False
  EndIf
  fd=PosTemporal(*nombre): temporal=PeekS(*nombre,-1,#PB_UTF8): FreeMemory(*nombre)
  If fd>=0
    ok=Bool(EnviarFD(fd,*bytes,StringByteLength(contenido,#PB_UTF8)) And PosSincronizar(fd)=0): PosCerrar(fd)
    If ok: ok=Bool(PosPermisos(temporal,modo)=0 And PosRenombrar(temporal,ruta)=0 And SincronizarDirectorio(RTrim(GetPathPart(ruta),"/"))): EndIf
  EndIf
  FreeMemory(*bytes): PosQuitar(temporal): ProcedureReturn ok
EndProcedure
Procedure.i PublicarBinario(origen.s,destino.s,modo.i)
  Protected *nombre=UTF8(GetPathPart(destino)+".pbremote071-XXXXXX"),fd.i,temporal.s,ok.i
  If Not *nombre: ProcedureReturn #False: EndIf
  fd=PosTemporal(*nombre): temporal=PeekS(*nombre,-1,#PB_UTF8): FreeMemory(*nombre)
  If fd<0: ProcedureReturn #False: EndIf
  PosCerrar(fd)
  ok=Bool(CopyFile(origen,temporal) And Len(FileFingerprint(origen,#PB_Cipher_SHA2,256))=64 And LCase(FileFingerprint(origen,#PB_Cipher_SHA2,256))=LCase(FileFingerprint(temporal,#PB_Cipher_SHA2,256)))
  If ok
    fd=PosAbrir(temporal,$A0000,0)
    If fd>=0: ok=Bool(PosSincronizar(fd)=0): PosCerrar(fd): Else: ok=#False: EndIf
  EndIf
  If ok: ok=Bool(PosPermisos(temporal,modo)=0 And PosRenombrar(temporal,destino)=0 And SincronizarDirectorio(RTrim(GetPathPart(destino),"/"))): EndIf
  PosQuitar(temporal): ProcedureReturn ok
EndProcedure
Procedure.s SolicitarVPSUnaVez(texto.s,esperado.i=1)
  Protected fd.i=ConectarLocal("/run/pbremote.sock",180),*buf,*envio=UTF8(texto),n.i=-1,lf.a=10,j.i,r.i,m.i,resultado.s
  If fd>=0 And *envio
    *buf=AllocateMemory(12*1024*1024+1)
    If *buf
      If EnviarFD(fd,*envio,StringByteLength(texto,#PB_UTF8),1) And EnviarFD(fd,@lf,1,1)
        PosApagar(fd,1): n=LeerTramaFD(fd,*buf,12*1024*1024)
      EndIf
      If n>=0
        resultado=PeekS(*buf,-1,#PB_UTF8): j=Analizar(resultado)
        If j
          r=JSONValue(j): m=GetJSONMember(r,"ok")
          If Not m Or JSONType(m)<>#PB_JSON_Boolean Or GetJSONBoolean(m)<>esperado: diagnostico=resultado: resultado="": EndIf
          FreeJSON(j)
        Else: resultado=""
        EndIf
      EndIf
      FreeMemory(*buf)
    EndIf
  EndIf
  If fd>=0: PosCerrar(fd): EndIf
  If *envio: FreeMemory(*envio): EndIf
  If resultado="" And diagnostico="": diagnostico="No se confirma la respuesta del gestor": EndIf
  ProcedureReturn resultado
EndProcedure
Procedure.s SolicitarVPS(texto.s,esperado.i=1)
  Protected resultado.s,inicio.i=ElapsedMilliseconds(),j.i,m.i,ocupado.i
  Repeat
    diagnostico="": resultado=SolicitarVPSUnaVez(texto,esperado)
    If resultado<>"" Or esperado<>1: ProcedureReturn resultado: EndIf
    ocupado=0: j=Analizar(diagnostico)
    If j
      m=GetJSONMember(JSONValue(j),"mensaje")
      If m And JSONType(m)=#PB_JSON_String: ocupado=Bool(GetJSONString(m)="Servidor ocupado"): EndIf
      FreeJSON(j)
    EndIf
    ; Solo repetir un rechazo explicito anterior a la operacion; nunca un envio incierto.
    If Not ocupado Or ElapsedMilliseconds()-inicio>=5000: ProcedureReturn "": EndIf
    Delay(50)
  ForEver
EndProcedure

; Compartido por los instaladores: esperar al cierre de la ultima peticion RPC.
Procedure.i BloquearOperacionesAdmin(plazo.i=5000,ruta.s="/var/cache/pbremote/operaciones.lock")
  Protected inicio.i=ElapsedMilliseconds(),numeroError.i
  If bloqueoOperacion>=0: PosCerrar(bloqueoOperacion): bloqueoOperacion=-1: EndIf
  bloqueoOperacion=PosAbrir(ruta,$A0000,0)
  If bloqueoOperacion<0: diagnostico="No se pudo abrir el bloqueo de operaciones": ProcedureReturn 0: EndIf
  Repeat
    If PosBloquear(bloqueoOperacion,6)=0: ProcedureReturn 1: EndIf
    numeroError=ErrorPosix()
    If (numeroError<>11 And numeroError<>4) Or ElapsedMilliseconds()-inicio>=plazo: Break: EndIf
    Delay(50)
  ForEver
  PosCerrar(bloqueoOperacion): bloqueoOperacion=-1
  diagnostico="No se obtuvo el bloqueo de operaciones dentro del plazo": ProcedureReturn 0
EndProcedure
Procedure.i SimularDependenciasAdmin(argumentos.s)
  Protected texto.s
  SetEnvironmentVariable("LC_ALL","C")
  texto=Ejecutar("/usr/bin/apt-get","-s "+argumentos,1800000)
  If codigoComando Or salidaTruncada: diagnostico="La simulacion apt fallo o su salida esta incompleta": ProcedureReturn 0: EndIf
  If FindString(texto,"Inst python") Or FindString(texto,"Inst libpython") Or FindString(texto,"Inst pypy")
    diagnostico="La simulacion apt incorpora Python": ProcedureReturn 0
  EndIf
  ProcedureReturn 1
EndProcedure

; Solo retirar publicaciones registradas por esta invocacion.
Procedure.i RetirarCreacionAdmin(ruta.s,propia.i,arbol.i=0)
  If Not propia Or tipo(ruta)=-2: ProcedureReturn 1: EndIf
  If arbol
    If tipo(ruta)<>-1: ProcedureReturn 0: EndIf
    ProcedureReturn borrar(ruta)
  EndIf
  ProcedureReturn Bool(PosQuitar(ruta)=0)
EndProcedure
