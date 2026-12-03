EnableExplicit
UseSHA2Fingerprint()
XIncludeFile "00_posix.pbi"
XIncludeFile "01_protocolo.pbi"
XIncludeFile "02_archivos.pbi"
#Control="/run/pbremote-gui/control.sock"
#CacheVisor="/var/cache/pbremote/pruebas"
#Agente="/opt/pbremote/bin/grafico_agente"
Global sesion.s,proyectoSesion.s,carpetaSesion.s,procesoSesion.i,registroSesion.s,nacimiento.i,ultimaActividad.i,modoSesion.s,pruebaSesion.s,proximaLimpieza.i
Procedure.s TokenAleatorio()
  Protected fd.i=PosAbrir("/dev/urandom",$80000,0),Dim datos.a(15),i.i,n.i,leidos.i,token.s
  If fd<0: ProcedureReturn "": EndIf
  While leidos<16
    n=PosLeer(fd,@datos()+leidos,16-leidos)
    If n<0 And ErrorPosix()=4: Continue: EndIf
    If n<=0: Break: EndIf
    leidos+n
  Wend
  PosCerrar(fd)
  If leidos=16
    For i=0 To 15: token+RSet(LCase(Hex(datos(i)&255)),2,"0"): Next
  EndIf
  ProcedureReturn token
EndProcedure
Procedure CerrarSesion()
  If procesoSesion
    If ProgramRunning(procesoSesion): KillProgram(procesoSesion): EndIf
    WaitProgram(procesoSesion): CloseProgram(procesoSesion): procesoSesion=0
  EndIf
  If carpetaSesion<>"": borrar(carpetaSesion): EndIf
  carpetaSesion="": sesion="": proyectoSesion=""
EndProcedure
Procedure LimpiarPruebasCaducadas()
  Protected d.i=ExamineDirectory(#PB_Any,"/var/cache/pbremote/pruebas","prueba-*"),n.s,r.s
  If Not d: ProcedureReturn: EndIf
  While NextDirectoryEntry(d)
    n=DirectoryEntryName(d): r="/var/cache/pbremote/pruebas/"+n
    If Left(n,7)="prueba-" And tipo(r)=-1 And Date()-GetFileDate(r,#PB_Date_Modified)>3600: borrar(r): EndIf
  Wend
  FinishDirectory(d)
EndProcedure
Procedure LimpiarVisoresCaducados()
  Protected d.i=ExamineDirectory(#PB_Any,#CacheVisor,"visor-*"),n.s,r.s,i.i,valido.i
  If Not d: ProcedureReturn: EndIf
  While NextDirectoryEntry(d)
    n=DirectoryEntryName(d): r=#CacheVisor+"/"+n: valido=Bool(Len(n)=38 And Left(n,6)="visor-")
    For i=7 To Len(n)
      If Not FindString("0123456789abcdef",Mid(n,i,1)): valido=0: Break: EndIf
    Next
    If valido And r<>carpetaSesion And tipo(r)=-1 And Date()-GetFileDate(r,#PB_Date_Modified)>3600: borrar(r): EndIf
  Wend
  FinishDirectory(d)
EndProcedure
Procedure CaducarSesion()
  If ElapsedMilliseconds()>=proximaLimpieza: LimpiarPruebasCaducadas(): LimpiarVisoresCaducados(): proximaLimpieza=ElapsedMilliseconds()+60000: EndIf
  If sesion<>"" And (ElapsedMilliseconds()-ultimaActividad>300000 Or ElapsedMilliseconds()-nacimiento>900000): CerrarSesion(): EndIf
EndProcedure
Procedure.i ComprobarCampos(campos.s)
  ProcedureReturn Bool(Esquema(campos))
EndProcedure
Procedure.i ValidarOrden()
  Protected m.i,op.s=Cadena("op"),campos.s="proyecto sesion",i.i,k.s
  If JSONType(entrada)<>#PB_JSON_Object Or Not EsCadena("op"): ProcedureReturn Fallo("Orden invalida"): EndIf
  m=GetJSONMember(entrada,"v")
  If Not m Or JSONType(m)<>#PB_JSON_Number Or GetJSONDouble(m)<>0: ProcedureReturn Fallo("Protocolo invalido"): EndIf
  Select op
    Case "gui_iniciar": campos="proyecto ruta"
    Case "prueba_iniciar": campos="proyecto ruta prueba formato"
    Case "gui_ver","gui_cerrar"
    Case "gui_evento": campos="proyecto sesion tipo x y tecla"
    Default: ProcedureReturn Fallo("Operacion no autorizada")
  EndSelect
  If Not Esquema(campos) Or Not EsCadena("proyecto") Or Not Nombre(Cadena("proyecto")): ProcedureReturn Fallo("Proyecto o campos invalidos"): EndIf
  If op="gui_iniciar" Or op="prueba_iniciar"
    If Not EsCadena("ruta") Or Len(Cadena("ruta"))<>68 Or Right(Cadena("ruta"),4)<>".elf" Or Not HuellaValida(Left(Cadena("ruta"),64)): ProcedureReturn Fallo("Resultado invalido"): EndIf
  Else
    If Not EsCadena("sesion") Or Len(Cadena("sesion"))<>32: ProcedureReturn Fallo("Sesion invalida"): EndIf
    For i=1 To 32: If Not FindString("0123456789abcdef",Mid(Cadena("sesion"),i,1)): ProcedureReturn Fallo("Sesion invalida"): EndIf: Next
  EndIf
  If op="prueba_iniciar"
    If Not EsCadena("prueba") Or Not EsCadena("formato"): ProcedureReturn Fallo("Prueba no valida"): EndIf
    k=Cadena("prueba")
    If Len(k)<>13 Or Left(k,7)<>"prueba-": ProcedureReturn Fallo("Prueba no valida"): EndIf
    For i=8 To 13: If Not FindString("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789",Mid(k,i,1)): ProcedureReturn Fallo("Prueba no valida"): EndIf: Next
    If Cadena("formato")<>"consola" And Cadena("formato")<>"gui": ProcedureReturn Fallo("Formato no valido"): EndIf
  EndIf
  If op="gui_evento"
    If modoSesion="consola"
      If Not EsCadena("tecla") Or StringByteLength(Cadena("tecla"),#PB_UTF8)>4096: ProcedureReturn Fallo("Entrada de consola excesiva"): EndIf
      ProcedureReturn #True
    EndIf
    If Not EsCadena("tipo") Or Not EsCadena("tecla") Or Len(Cadena("tecla"))>20: ProcedureReturn Fallo("Evento invalido"): EndIf
    For i=1 To 2
      k=StringField("x y",i," "): m=GetJSONMember(entrada,k)
      If Not m Or JSONType(m)<>#PB_JSON_Number Or GetJSONDouble(m)<>GetJSONInteger(m) Or GetJSONInteger(m)<0: ProcedureReturn Fallo("Coordenadas invalidas"): EndIf
      If (i=1 And GetJSONInteger(m)>=800) Or (i=2 And GetJSONInteger(m)>=600): ProcedureReturn Fallo("Coordenadas fuera de pantalla"): EndIf
    Next
    Select Cadena("tipo")
      Case "izquierdo","derecho"
      Case "tecla"
        k=Cadena("tecla")
        If Not (Len(k)=1 And Asc(k)>=32 And Asc(k)<=126) And Not (k<>"" And FindString("|Return|Tab|BackSpace|Delete|Escape|Left|Right|Up|Down|Home|End|space|","|"+k+"|")): ProcedureReturn Fallo("Tecla no admitida"): EndIf
      Default: ProcedureReturn Fallo("Evento no admitido")
    EndSelect
  EndIf
  ProcedureReturn #True
EndProcedure
Procedure.s ArgumentosAislamiento(carpeta.s)
  Protected argumentos.s,r.s,i.i,q.s=Chr(34)
  argumentos="--unshare-all --die-with-parent --new-session --cap-drop ALL --clearenv --setenv PATH /usr/bin:/bin --setenv LANG C.UTF-8 --ro-bind /usr /usr --proc /proc --dev /dev --tmpfs /tmp --dir /trabajo "
  argumentos+"--setenv HOME /tmp --setenv TERM dumb --ro-bind "+q+carpeta+"/programa"+q+" /trabajo/programa --bind "+q+carpeta+"/datos"+q+" /datos --chdir /datos --ro-bind "+#Agente+" /agente "
  If modoSesion="consola": argumentos=ReplaceString(argumentos,#Agente,"/opt/pbremote/bin/consola_agente"): EndIf
  For i=1 To 6
    r=StringField("/bin|/lib|/lib64|/etc/ld.so.cache|/etc/fonts|/etc/alternatives",i,"|")
    If FileSize(r)<>-1: argumentos+"--ro-bind "+r+" "+r+" ": EndIf
  Next
  ProcedureReturn argumentos+"-- /agente"
EndProcedure
Procedure.i CrearSesion()
  Protected proyecto.s=Cadena("proyecto"),ruta.s=Cadena("ruta"),base.s=#Raiz+"proyectos/"+proyecto,destino.s=#Raiz+"resultados/"+proyecto
  Protected t.i,*datos,h.s,archivo.i,ok.i,meta.i,rMeta.i,raizPrueba.s
  If sesion<>"": ProcedureReturn Fallo("Ya hay un visor activo; cierralo antes de abrir otro"): EndIf
  If Not Segura(#Raiz+"proyectos",proyecto) Or Not Segura(#Raiz+"resultados",proyecto) Or tipo(base)<>-1 Or Not Segura(destino,ruta): ProcedureReturn Fallo("Proyecto inseguro"): EndIf
  modoSesion="gui": pruebaSesion=""
  If Cadena("op")="prueba_iniciar"
    raizPrueba="/var/cache/pbremote/pruebas/"+Cadena("prueba")
    If tipo(raizPrueba)<>-1 Or tipo(raizPrueba+"/PRUEBA.json")<0: ProcedureReturn Fallo("Prueba temporal inexistente"): EndIf
    meta=LoadJSON(#PB_Any,raizPrueba+"/PRUEBA.json")
    If Not meta: ProcedureReturn Fallo("Prueba temporal no valida"): EndIf
    rMeta=JSONValue(meta)
    ok=Bool(GetJSONString(GetJSONMember(rMeta,"proyecto"))=proyecto And GetJSONString(GetJSONMember(rMeta,"ruta"))=ruta And GetJSONString(GetJSONMember(rMeta,"formato"))=Cadena("formato"))
    FreeJSON(meta): If Not ok: ProcedureReturn Fallo("No coincide la instantanea de prueba"): EndIf
    destino=raizPrueba: base=raizPrueba+"/fuentes": modoSesion=Cadena("formato"): pruebaSesion=raizPrueba
  EndIf
  *datos=Leer(destino+"/"+ruta,@t)
  If Not *datos: ProcedureReturn Fallo("Resultado no disponible"): EndIf
  h=LCase(Fingerprint(*datos,t,#PB_Cipher_SHA2,256))
  If ruta<>h+".elf" Or t<64 Or PeekL(*datos)<>$464C457F Or PeekA(*datos+4)<>2 Or PeekA(*datos+5)<>1 Or PeekU(*datos+18)<>62 Or (PeekU(*datos+16)<>2 And PeekU(*datos+16)<>3)
    FreeMemory(*datos): ProcedureReturn Fallo("ELF no autorizado")
  EndIf
  Protected montaje.EspacioPosix
  If tipo(#CacheVisor)<>-1 Or PosEspacio(#CacheVisor,@montaje) Or montaje\valores[9] & 8
    FreeMemory(*datos): ProcedureReturn Fallo("La cache de pruebas no existe o su montaje impide ejecutar programas (noexec): "+#CacheVisor)
  EndIf
  sesion=TokenAleatorio(): carpetaSesion=#CacheVisor+"/visor-"+sesion
  If sesion="" Or Not CreateDirectory(carpetaSesion) Or Not CreateDirectory(carpetaSesion+"/datos")
    FreeMemory(*datos): CerrarSesion(): ProcedureReturn Fallo("No se pudo crear la sesion")
  EndIf
  archivo=CreateFile(#PB_Any,carpetaSesion+"/programa")
  If archivo
    ok=Bool(WriteData(archivo,*datos,t)=t): CloseFile(archivo)
  EndIf
  FreeMemory(*datos)
  If Not ok Or PosPermisos(carpetaSesion+"/programa",320) Or Not Inventariar(base+"/") Or bytesInventario>32*1024*1024
    CerrarSesion(): ProcedureReturn Fallo("No se pudo preparar la copia privada")
  EndIf
  ForEach inventario()
    ruta=inventario()\ruta
    If inventario()\tam=-1
      ok=CreateDirectory(carpetaSesion+"/datos/"+ruta)
    Else
      h=Hash(base+"/"+ruta): ok=Bool(h<>"" And CopyFile(base+"/"+ruta,carpetaSesion+"/datos/"+ruta))
      If ok: ok=Bool(Hash(carpetaSesion+"/datos/"+ruta)=h): EndIf
    EndIf
    If Not ok: CerrarSesion(): ProcedureReturn Fallo("Copia de recursos incompleta"): EndIf
  Next
  If pruebaSesion<>"": borrar(pruebaSesion): pruebaSesion="": EndIf
  registroSesion="": proyectoSesion=proyecto: nacimiento=ElapsedMilliseconds(): ultimaActividad=nacimiento
  procesoSesion=RunProgram("/usr/bin/bwrap",ArgumentosAislamiento(carpetaSesion),"",#PB_Program_Open|#PB_Program_Read|#PB_Program_Write|#PB_Program_Error|#PB_Program_UTF8)
  If Not procesoSesion: CerrarSesion(): ProcedureReturn Fallo("No se pudo iniciar bubblewrap"): EndIf
  ProcedureReturn #True
EndProcedure
Procedure.i PedirCaptura()
  Protected j.i,r.i,m.i,k.s,texto.s,orden.i,datos.s,huella.s,tam.i,*buf,*decodificado,n.i,leidos.i,inicio.i,lf.i=-1,i.i,detalle.s
  orden=CreateJSON(#PB_Any): r=SetJSONObject(JSONValue(orden))
  k="ver": If Cadena("op")="gui_evento": k="evento": EndIf
  SetJSONString(AddJSONMember(r,"op"),k)
  If k="evento"
    SetJSONString(AddJSONMember(r,"tipo"),Cadena("tipo")): SetJSONString(AddJSONMember(r,"tecla"),Cadena("tecla"))
    SetJSONInteger(AddJSONMember(r,"x"),GetJSONInteger(GetJSONMember(entrada,"x"))): SetJSONInteger(AddJSONMember(r,"y"),GetJSONInteger(GetJSONMember(entrada,"y")))
  EndIf
  texto=ComposeJSON(orden)+Chr(10): FreeJSON(orden): *buf=UTF8(texto)
  If Not *buf: ProcedureReturn Fallo("Sin memoria"): EndIf
  n=WriteProgramData(procesoSesion,*buf,StringByteLength(texto,#PB_UTF8)): FreeMemory(*buf)
  If n<>StringByteLength(texto,#PB_UTF8): ProcedureReturn Fallo("El agente no acepta ordenes"): EndIf
  *buf=AllocateMemory(4*1024*1024+1): If Not *buf: ProcedureReturn Fallo("Sin memoria"): EndIf
  inicio=ElapsedMilliseconds()
  Repeat
    n=AvailableProgramOutput(procesoSesion)
    If n>0
      If leidos+n>4*1024*1024: Break: EndIf
      n=ReadProgramData(procesoSesion,*buf+leidos,n)
      If n>0
        For i=0 To n-1
          If PeekA(*buf+leidos+i)=10: lf=leidos+i: EndIf
        Next
        leidos+n
      EndIf
    EndIf
    detalle=ReadProgramError(procesoSesion)
    If detalle<>"" And Len(registroSesion)<32768: registroSesion+Left(detalle,32768-Len(registroSesion))+Chr(10): EndIf
    If lf>=0 Or Not ProgramRunning(procesoSesion) Or ElapsedMilliseconds()-inicio>6500: Break: EndIf
    Delay(10)
  ForEver
  If lf=leidos-1 And lf>0: PokeA(*buf+lf,0): j=Analizar(PeekS(*buf,-1,#PB_UTF8)): EndIf
  FreeMemory(*buf)
  If Not j: ProcedureReturn Fallo("El agente no responde o la captura excede el plazo. "+registroSesion): EndIf
  r=JSONValue(j): m=GetJSONMember(r,"ok")
  If Not m Or JSONType(m)<>#PB_JSON_Boolean Or Not GetJSONBoolean(m)
    m=GetJSONMember(r,"mensaje"): If m And JSONType(m)=#PB_JSON_String: texto=GetJSONString(m): Else: texto="Captura rechazada": EndIf
    FreeJSON(j): ProcedureReturn Fallo(texto)
  EndIf
  m=GetJSONMember(r,"tam"): If m And JSONType(m)=#PB_JSON_Number: tam=GetJSONInteger(m): EndIf
  m=GetJSONMember(r,"datos"): If m And JSONType(m)=#PB_JSON_String: datos=GetJSONString(m): EndIf
  m=GetJSONMember(r,"sha256"): If m And JSONType(m)=#PB_JSON_String: huella=GetJSONString(m): EndIf
  If (modoSesion<>"consola" And tam<32) Or tam<0 Or tam>2*1024*1024 Or Not HuellaValida(huella): FreeJSON(j): ProcedureReturn Fallo("Captura invalida"): EndIf
  *decodificado=AllocateMemory(tam+1)
  If Not *decodificado: FreeJSON(j): ProcedureReturn Fallo("Sin memoria"): EndIf
  n=Base64Decoder(datos,*decodificado,tam+1)
  i=Bool(n=tam And Base64Encoder(*decodificado,tam)=datos And LCase(Fingerprint(*decodificado,tam,#PB_Cipher_SHA2,256))=huella)
  FreeMemory(*decodificado)
  If Not i: FreeJSON(j): ProcedureReturn Fallo("Captura no verificable"): EndIf
  If ExamineJSONMembers(r)
    While NextJSONMember(r)
      k=JSONMemberKey(r): m=JSONMemberValue(r)
      If k="v" Or k="ok": Continue: EndIf
      Select JSONType(m)
        Case #PB_JSON_String: Texto(k,GetJSONString(m))
        Case #PB_JSON_Number: Numero(k,GetJSONInteger(m))
        Case #PB_JSON_Boolean: Logico(k,GetJSONBoolean(m))
      EndSelect
    Wend
  EndIf
  FreeJSON(j): Texto("sesion",sesion): Texto("mensaje","Prueba Linux nativa PureBasic"): Texto("modo",modoSesion)
  ultimaActividad=ElapsedMilliseconds(): ProcedureReturn #True
EndProcedure
Procedure.i OperarVisor()
  If Not ValidarOrden(): ProcedureReturn #False: EndIf
  CaducarSesion()
  If Cadena("op")="gui_iniciar" Or Cadena("op")="prueba_iniciar"
    If Not CrearSesion(): ProcedureReturn #False: EndIf
  Else
    If sesion="" Or Cadena("sesion")<>sesion Or Cadena("proyecto")<>proyectoSesion: ProcedureReturn Fallo("Sesion inexistente o caducada"): EndIf
    If Cadena("op")="gui_cerrar"
      Texto("registro",registroSesion): CerrarSesion(): Texto("mensaje","Sesion grafica terminada"): ProcedureReturn #True
    EndIf
  EndIf
  If Not PedirCaptura(): CerrarSesion(): ProcedureReturn #False: EndIf
  ProcedureReturn #True
EndProcedure
CompilerIf Not Defined(SondaServicio,#PB_Constant)
If ProgramParameter(0)="--version": OpenConsole(): PrintN("GraficoServicio PureBasic 0.9.2"): End: EndIf
PosUmask(63): PosSenal(13,1)
Define listener.i,cliente.i,u.DireccionLocal,s.EstadoPosix,plazo.PlazoPosix,Dim credenciales.l(2),tamCredenciales.l=12
Define *buf=AllocateMemory(4097),*enviar,n.i,ok.i,texto.s,lf.a=10
If Not *buf: End 1: EndIf
If PosEstado(#Control,@s)=0
  If s\modo & $F000<>$C000: End 1: EndIf
  PosQuitar(#Control)
EndIf
listener=PosSocket(1,$80801,0): If listener<0: End 1: EndIf
u\familia=1: PokeS(@u\ruta[0],#Control,-1,#PB_UTF8)
If PosVincular(listener,@u,SizeOf(DireccionLocal)) Or PosEscuchar(listener,4): PosCerrar(listener): End 1: EndIf
Repeat
  CaducarSesion(): cliente=PosAceptar(listener,0,0,$80000)
  If cliente<0: Delay(100): Continue: EndIf
  plazo\segundos=8: PosOpcion(cliente,1,20,@plazo,SizeOf(PlazoPosix)): PosOpcion(cliente,1,21,@plazo,SizeOf(PlazoPosix))
  respuesta=CreateJSON(#PB_Any): salida=SetJSONObject(JSONValue(respuesta)): errorTexto="": ok=#False
  tamCredenciales=12
  If PosObtenerOpcion(cliente,1,17,@credenciales(),@tamCredenciales)=0 And credenciales(1)=PosUsuario()
    n=LeerTramaFD(cliente,*buf,4096)
    If n>=0
      peticion=Analizar(PeekS(*buf,-1,#PB_UTF8))
      If peticion: entrada=JSONValue(peticion): ok=OperarVisor(): FreeJSON(peticion): EndIf
    EndIf
  Else: errorTexto="Usuario no autorizado"
  EndIf
  If Not ok
    salida=SetJSONObject(JSONValue(respuesta)): If errorTexto="": errorTexto="Peticion invalida": EndIf
    Texto("mensaje",errorTexto)
  EndIf
  Numero("v",0): Logico("ok",ok): texto=ComposeJSON(respuesta): FreeJSON(respuesta): *enviar=UTF8(texto)
  If *enviar: EnviarFD(cliente,*enviar,StringByteLength(texto,#PB_UTF8),1): EnviarFD(cliente,@lf,1,1): FreeMemory(*enviar): EndIf
  PosCerrar(cliente)
ForEver
CompilerEndIf
