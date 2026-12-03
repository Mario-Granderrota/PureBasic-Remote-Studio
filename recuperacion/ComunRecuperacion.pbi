EnableExplicit
UseSHA2Fingerprint()
ImportC ""
  SenalRecuperacion.i(senal.l,manejador.i) As "signal"
  IdentidadEfectiva.l() As "geteuid"
  MascaraRecuperacion.l(mascara.l) As "umask"
  TemporalRecuperacion.i(*ruta) As "mkdtemp"
  AbrirRecuperacion.i(ruta.p-utf8,banderas.l,modo.l) As "open"
  BloquearRecuperacion.l(fd.l,operacion.l) As "flock"
  CerrarRecuperacion.l(fd.l) As "close"
EndImport
Global retornoRecuperacion.i,errorRecuperacion.s
Procedure.s CitaRecuperacion(texto.s)
  If FindString(texto,Chr(34)) Or FindString(texto,Chr(10)) Or FindString(texto,Chr(13)): ProcedureReturn "": EndIf
  ProcedureReturn Chr(34)+texto+Chr(34)
EndProcedure
Procedure.s EjecutarRecuperacion(archivo.s,parametros.s,plazo.i=1800000)
  Protected p.i=RunProgram(archivo,parametros,"",#PB_Program_Open|#PB_Program_Read|#PB_Program_Error|#PB_Program_UTF8),texto.s,err.s,n.i,inicio.i=ElapsedMilliseconds(),*buf=AllocateMemory(65537)
  retornoRecuperacion=125: errorRecuperacion=""
  If Not p Or Not *buf
    If p: KillProgram(p): CloseProgram(p): EndIf
    If *buf: FreeMemory(*buf): EndIf
    ProcedureReturn ""
  EndIf
  Repeat
    n=AvailableProgramOutput(p): If n>65536: n=65536: EndIf
    If n>0
      n=ReadProgramData(p,*buf,n): PokeA(*buf+n,0)
      If Len(texto)<1048576: texto+PeekS(*buf,-1,#PB_UTF8): EndIf
    EndIf
    err=ReadProgramError(p): If Len(errorRecuperacion)<65536 And err<>"": errorRecuperacion+err+Chr(10): EndIf
    If Not ProgramRunning(p) And AvailableProgramOutput(p)=0: Break: EndIf
    If ElapsedMilliseconds()-inicio>plazo: KillProgram(p): errorRecuperacion+"Plazo agotado": Break: EndIf
    Delay(10)
  ForEver
  WaitProgram(p): retornoRecuperacion=ProgramExitCode(p): CloseProgram(p): FreeMemory(*buf)
  ProcedureReturn Trim(Trim(Trim(texto,Chr(10)),Chr(13)))
EndProcedure
Procedure.s LeerRecuperacion(ruta.s)
  Protected f.i=ReadFile(#PB_Any,ruta),texto.s,n.i,*buf
  If Not f: ProcedureReturn "": EndIf
  n=Lof(f)
  If n>=0 And n<1048576
    *buf=AllocateMemory(n+1)
    If *buf: ReadData(f,*buf,n): texto=PeekS(*buf,-1,#PB_UTF8): FreeMemory(*buf): EndIf
  EndIf
  CloseFile(f): ProcedureReturn texto
EndProcedure
Procedure.i NombreCuentaRecuperacion(n.s)
  Protected i.i,c.i
  If n="" Or Len(n)>64 Or n="root": ProcedureReturn #False: EndIf
  For i=1 To Len(n)
    c=Asc(Mid(n,i,1)): If Not ((c>=65 And c<=90) Or (c>=97 And c<=122) Or (c>=48 And c<=57) Or c=45 Or c=95): ProcedureReturn #False: EndIf
  Next
  ProcedureReturn #True
EndProcedure
Procedure.s CadenaRecuperacion(r.i,nombre.s)
  Protected m.i=GetJSONMember(r,nombre)
  If m And JSONType(m)=#PB_JSON_String: ProcedureReturn GetJSONString(m): EndIf
  ProcedureReturn ""
EndProcedure
Procedure.i RutaNucleoRecuperacion(ruta.s)
  If FindString("|opt/pbremote|opt/purebasic|etc/pbremote|srv/pbremote|var/lib/pbremote-ssh|home/pbremote|root/Zona_De_Trabajo|etc/systemd/system/pbremote.socket|etc/systemd/system/pbremote@.service|etc/systemd/system/pbremote-gui.service|etc/systemd/system/pbremote-zona.socket|etc/systemd/system/pbremote-zona@.service|etc/systemd/system/pbremote-gui.service.d|etc/systemd/system/pbremote@.service.d|","|"+ruta+"|"): ProcedureReturn #True: EndIf
  ; SDK resuelto desde /opt/purebasic si este es un enlace a otra carpeta /opt.
  If Left(ruta,4)="opt/" And Not FindString(Mid(ruta,5),"/") And Left(Mid(ruta,5),9)="purebasic" And Not FindString(ruta,".."): ProcedureReturn #True: EndIf
  ProcedureReturn #False
EndProcedure
