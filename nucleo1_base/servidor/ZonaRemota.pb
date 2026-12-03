EnableExplicit
UseSHA2Fingerprint()
XIncludeFile "00_posix.pbi"
XIncludeFile "01_protocolo.pbi"
#ZonaRaiz="/root/Zona_De_Trabajo"
#BloqueZona=262144
ImportC ""
  ZonaEstadoExtendido.l(fd.l,ruta.p-utf8,banderas.l,mascara.l,*datos) As "statx"
  ZonaEstado.l(fd.l,*estado.EstadoPosix) As "fstat"
  ZonaPosicion.i(fd.l,desplazamiento.q,origen.l) As "lseek"
EndImport
Procedure.i ZonaNombre(nombre.s)
  ProcedureReturn Bool(nombre<>"" And nombre<>"." And nombre<>".." And Not FindString(nombre,"/") And StringByteLength(nombre,#PB_UTF8)<=255)
EndProcedure
Procedure.i ZonaAbrir(ruta.s,directorio.i)
  Protected fd.i=PosAbrir(#ZonaRaiz,$B0000,0),nuevo.i,i.i,n.i,parte.s,banderas.i
  If fd<0: ProcedureReturn -1: EndIf
  If ruta=""
    If directorio: ProcedureReturn fd: EndIf
    PosCerrar(fd): ProcedureReturn -1
  EndIf
  n=CountString(ruta,"/")+1
  If n>64 Or StringByteLength(ruta,#PB_UTF8)>4096: PosCerrar(fd): ProcedureReturn -1: EndIf
  For i=1 To n
    parte=StringField(ruta,i,"/")
    If Not ZonaNombre(parte): PosCerrar(fd): ProcedureReturn -1: EndIf
    banderas=$A0800 ; NOFOLLOW, CLOEXEC, NONBLOCK: no seguir enlaces ni bloquear en dispositivos.
    If i<n Or directorio: banderas | $10000: EndIf
    nuevo=PosAbrirEn(fd,parte,banderas,0): PosCerrar(fd): fd=nuevo
    If fd<0: Break: EndIf
  Next
  ProcedureReturn fd
EndProcedure
Procedure.s ZonaVersion(*s.EstadoPosix)
  Protected texto.s=Str(*s\dispositivo)+":"+Str(*s\nodo)+":"+Str(*s\tam)+":"+Str(*s\cambio)+":"+Str(*s\cambioNano)+":"+Str(*s\creacion)+":"+Str(*s\creacionNano),*p=UTF8(texto),h.s
  If *p: h=LCase(Fingerprint(*p,StringByteLength(texto,#PB_UTF8),#PB_Cipher_SHA2,256)): FreeMemory(*p): EndIf
  ProcedureReturn h
EndProcedure
Procedure ZonaCreacion(fd.i,nombre.s,*estado.EstadoPosix,entradaJSON.i)
  ; statx tiene ABI Linux de 256 bytes. Desplazamientos verificados contra linux/stat.h.
  Protected Dim datos.a(255),mascara.l
  If ZonaEstadoExtendido(fd,nombre,$900,$901,@datos())=0
    mascara=PeekL(@datos())
    ; No seguir enlaces y rechazar un cambio de inodo entre ambas consultas.
    If mascara & $901=$901 And PeekQ(@datos()+32)=*estado\nodo And (PeekU(@datos()+28) & $F000)=(*estado\modo & $F000)
      SetJSONInteger(AddJSONMember(entradaJSON,"creado"),PeekQ(@datos()+80))
    EndIf
  EndIf
EndProcedure
Procedure.i ZonaListar()
  Protected fd.i=ZonaAbrir(Cadena("ruta"),1),d.i,*e,nombre.s,s.EstadoPosix,antes.EstadoPosix,despues.EstadoPosix,arr.i,e.i,indice.i,inicio.q,contados.i,tipo.s
  If fd<0: ProcedureReturn Fallo("Directorio inaccesible o enlace no permitido"): EndIf
  inicio=GetJSONInteger(GetJSONMember(entrada,"desde"))
  If inicio<0 Or inicio>1000000: PosCerrar(fd): ProcedureReturn Fallo("Pagina no valida"): EndIf
  If ZonaEstado(fd,@antes): PosCerrar(fd): ProcedureReturn Fallo("No se pudo revisar el directorio"): EndIf
  If Cadena("version")<>"" And Cadena("version")<>ZonaVersion(@antes): PosCerrar(fd): ProcedureReturn Fallo("El directorio ha cambiado; actualiza desde el principio"): EndIf
  d=PosDirectorioFD(fd): If Not d: PosCerrar(fd): ProcedureReturn Fallo("No se pudo enumerar"): EndIf
  arr=SetJSONArray(AddJSONMember(salida,"entradas"))
  Repeat
    *e=PosSiguiente(d): If Not *e: Break: EndIf
    nombre=PeekS(*e+19,-1,#PB_UTF8): If nombre="." Or nombre="..": Continue: EndIf
    If indice<inicio: indice+1: Continue: EndIf
    If contados=256: Break: EndIf
    If PosEstadoEn(fd,nombre,@s,256): PosCerrarDirectorio(d): ProcedureReturn Fallo("El directorio cambio durante el listado"): EndIf
    Select s\modo & $F000
      Case $4000: tipo="carpeta"
      Case $8000: tipo="archivo"
      Case $A000: tipo="enlace"
      Default: tipo="especial"
    EndSelect
    e=SetJSONObject(AddJSONElement(arr)): SetJSONString(AddJSONMember(e,"ruta"),nombre)
    SetJSONString(AddJSONMember(e,"tipo"),tipo): SetJSONInteger(AddJSONMember(e,"tam"),s\tam)
    SetJSONInteger(AddJSONMember(e,"modificado"),s\cambio): ZonaCreacion(fd,nombre,@s,e): contados+1: indice+1
  ForEver
  If ZonaEstado(fd,@despues): PosCerrarDirectorio(d): ProcedureReturn Fallo("Revision de directorio fallida"): EndIf
  PosCerrarDirectorio(d)
  If ZonaVersion(@antes)<>ZonaVersion(@despues): ProcedureReturn Fallo("El directorio cambio durante el listado"): EndIf
  Texto("version",ZonaVersion(@antes)): Texto("revision_zona","0.9.3"): Texto("raiz",#ZonaRaiz): Numero("siguiente",-1)
  If *e: Numero("siguiente",indice): EndIf
  ProcedureReturn 1
EndProcedure
Procedure.i ZonaLeer()
  Protected fd.i=ZonaAbrir(Cadena("ruta"),0),s.EstadoPosix,despues.EstadoPosix,inicio.q,cantidad.q,resto.q,leidos.i,n.i,*buf,h.s
  If fd<0: ProcedureReturn Fallo("Archivo inaccesible o enlace no permitido"): EndIf
  If ZonaEstado(fd,@s) Or s\modo & $F000<>$8000: PosCerrar(fd): ProcedureReturn Fallo("Solo se leen archivos regulares"): EndIf
  h=ZonaVersion(@s): inicio=GetJSONInteger(GetJSONMember(entrada,"desde")): cantidad=GetJSONInteger(GetJSONMember(entrada,"cantidad"))
  If inicio<0 Or inicio>s\tam Or cantidad<1 Or cantidad>#BloqueZona Or (Cadena("version")<>"" And Cadena("version")<>h)
    PosCerrar(fd): ProcedureReturn Fallo("Archivo modificado o bloque no valido")
  EndIf
  resto=s\tam-inicio: If cantidad>resto: cantidad=resto: EndIf
  *buf=AllocateMemory(cantidad+1): If Not *buf: PosCerrar(fd): ProcedureReturn Fallo("Sin memoria"): EndIf
  If ZonaPosicion(fd,inicio,0)<>inicio: FreeMemory(*buf): PosCerrar(fd): ProcedureReturn Fallo("Posicion no disponible"): EndIf
  While leidos<cantidad
    n=PosLeer(fd,*buf+leidos,cantidad-leidos)
    If n<0 And ErrorPosix()=4: Continue: EndIf
    If n<=0: Break: EndIf
    leidos+n
  Wend
  n=ZonaEstado(fd,@despues): PosCerrar(fd)
  If n Or leidos<>cantidad Or ZonaVersion(@despues)<>h: FreeMemory(*buf): ProcedureReturn Fallo("Archivo modificado durante la lectura"): EndIf
  Texto("datos",Base64Encoder(*buf,leidos)): Texto("sha256",LCase(Fingerprint(*buf,leidos,#PB_Cipher_SHA2,256)))
  Texto("version",h): Numero("tam",leidos): Numero("total",s\tam): Numero("desde",inicio)
  Logico("fin",Bool(inicio+leidos=s\tam)): FreeMemory(*buf): ProcedureReturn 1
EndProcedure
Procedure.i ZonaOperar()
  Protected m.i,op.s=Cadena("op"),campos.s="ruta desde version"
  If op="zona_leer": campos+" cantidad": ElseIf op<>"zona_listar": ProcedureReturn Fallo("Operacion no permitida"): EndIf
  If Not Esquema(campos) Or Not EsCadena("ruta") Or Not EsCadena("version"): ProcedureReturn Fallo("Campos no validos"): EndIf
  m=GetJSONMember(entrada,"v"): If Not m Or JSONType(m)<>#PB_JSON_Number Or GetJSONDouble(m)<>0: ProcedureReturn Fallo("Protocolo no valido"): EndIf
  m=GetJSONMember(entrada,"desde"): If Not m Or JSONType(m)<>#PB_JSON_Number Or GetJSONDouble(m)<>GetJSONInteger(m): ProcedureReturn Fallo("Posicion no valida"): EndIf
  If op="zona_leer"
    m=GetJSONMember(entrada,"cantidad"): If Not m Or JSONType(m)<>#PB_JSON_Number Or GetJSONDouble(m)<>GetJSONInteger(m): ProcedureReturn Fallo("Cantidad no valida"): EndIf
    ProcedureReturn ZonaLeer()
  EndIf
  ProcedureReturn ZonaListar()
EndProcedure
CompilerIf Not Defined(SondaZona,#PB_Constant)
If ProgramParameter(0)="--version": OpenConsole(): PrintN("ZonaRemota PureBasic 0.9.3"): End: EndIf
PosUmask(63): PosSenal(13,1): PosAlarma(25)
Define *buf=AllocateMemory(16385),n.i,ok.i,texto.s,*envio
If Not *buf: End 1: EndIf
n=LeerTramaFD(0,*buf,16384)
respuesta=CreateJSON(#PB_Any): salida=SetJSONObject(JSONValue(respuesta))
If n>=0
  peticion=Analizar(PeekS(*buf,-1,#PB_UTF8))
  If peticion: entrada=JSONValue(peticion): ok=ZonaOperar(): FreeJSON(peticion): EndIf
EndIf
FreeMemory(*buf)
If Not ok: salida=SetJSONObject(JSONValue(respuesta)): Texto("mensaje",errorTexto): EndIf
Numero("v",0): Logico("ok",ok): texto=ComposeJSON(respuesta): FreeJSON(respuesta): *envio=UTF8(texto)
If *envio: enviar_trama(*envio,StringByteLength(texto,#PB_UTF8)): FreeMemory(*envio): EndIf
End Bool(Not ok)
CompilerEndIf
