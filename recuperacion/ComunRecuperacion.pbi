EnableExplicit
XIncludeFile "../comun/linux/Administracion.pbi"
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
  Protected texto.s=Ejecutar(archivo,parametros,plazo)
  retornoRecuperacion=codigoComando: errorRecuperacion=diagnostico
  If salidaTruncada: retornoRecuperacion=125: errorRecuperacion+" Salida administrativa incompleta": EndIf
  ProcedureReturn texto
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

Procedure.i DestinoLibreRecuperacion(ruta.s)
  ; lstat distingue un enlace roto de una ruta realmente ausente.
  ProcedureReturn Bool(Left(ruta,1)="/" And tipo(ruta)=-2)
EndProcedure
Procedure.i IdentidadLibreRecuperacion(clase.s,valor.s)
  EjecutarRecuperacion("/usr/bin/getent",clase+" "+valor)
  ProcedureReturn Bool(retornoRecuperacion=2)
EndProcedure

Procedure.i IdentidadPerfilRecuperacion(objeto.i,campo.s)
  Protected m.i=GetJSONMember(objeto,campo),valor.q
  If Not m Or JSONType(m)<>#PB_JSON_Number: ProcedureReturn 0: EndIf
  valor=GetJSONInteger(m)
  If valor<1 Or valor>2147483647 Or GetJSONDouble(m)<>valor: ProcedureReturn 0: EndIf
  ProcedureReturn valor
EndProcedure
