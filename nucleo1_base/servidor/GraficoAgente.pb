EnableExplicit
UseSHA2Fingerprint()
XIncludeFile "00_posix.pbi"
XIncludeFile "01_protocolo.pbi"
#Ancho=800
#Alto=600
Structure ImagenX Align #PB_Structure_AlignC
  ancho.l: alto.l: desplazamiento.l: formato.l
  *datos
  orden.l: unidad.l: ordenBitmap.l: relleno.l: profundidad.l: bytesLinea.l: bitsPixel.l
  mascaraRoja.i: mascaraVerde.i: mascaraAzul.i
  *datosUsuario
  *crearImagen: *destruirImagen: *leerPixel: *escribirPixel: *subImagen: *sumarPixel
EndStructure
Global errorCaptura.s
Global errorArranque.s
ImportC "-l:libX11.so.6"
  XApertura.i(nombre.p-ascii) As "XOpenDisplay"
  XRaiz.i(pantalla.i) As "XDefaultRootWindow"
  XCaptura.i(pantalla.i,ventana.i,x.l,y.l,ancho.l,alto.l,planos.i,formato.l) As "XGetImage"
  XDestruir.l(*imagen) As "XDestroyImage"
  XCerrar.l(pantalla.i) As "XCloseDisplay"
  XSincronizar.l(pantalla.i,descartar.l) As "XSync"
  XCodigo.a(pantalla.i,simbolo.i) As "XKeysymToKeycode"
  XSimbolo.i(nombre.p-ascii) As "XStringToKeysym"
EndImport
ImportC "-l:libXtst.so.6"
  XMovimiento.l(pantalla.i,pantallaNumero.l,x.l,y.l,demora.i) As "XTestFakeMotionEvent"
  XBoton.l(pantalla.i,boton.l,pulsado.l,demora.i) As "XTestFakeButtonEvent"
  XTecla.l(pantalla.i,codigo.l,pulsado.l,demora.i) As "XTestFakeKeyEvent"
EndImport
ImportC "-l:libz.so.1"
  ZComprimir.l(*destino,*tamDestino,*origen,tam.i,nivel.l) As "compress2"
  ZCRC.l(inicial.l,*datos,tam.l) As "crc32"
EndImport
ImportC ""
  PosMatar.l(pid.l,senal.l) As "kill"
  PosCanalArranque.l(*canal,banderas.l) As "pipe2"
EndImport
Procedure EscribirBE(*p,valor.q)
  PokeA(*p,(valor>>24)&255): PokeA(*p+1,(valor>>16)&255): PokeA(*p+2,(valor>>8)&255): PokeA(*p+3,valor&255)
EndProcedure
Procedure.i BloquePNG(*p,tipo.s,*datos,tam.i)
  EscribirBE(*p,tam): PokeS(*p+4,tipo,4,#PB_Ascii)
  If tam: CopyMemory(*datos,*p+8,tam): EndIf
  EscribirBE(*p+8+tam,ZCRC(0,*p+4,tam+4)&$FFFFFFFF)
  ProcedureReturn tam+12
EndProcedure
Procedure.i CodificarPNG(*imagen.ImagenX,*tam.Integer)
  Protected *rgb,*comprimido,*png,capacidad.i=(#Ancho*3+1)*#Alto+65536,n.i,x.i,y.i,*origen,*destino,offset.i
  Protected Dim cabecera.a(12)
  If Not *imagen: errorCaptura="XGetImage no devolvio una imagen": ProcedureReturn 0: EndIf
  If *imagen\ancho<>#Ancho Or *imagen\alto<>#Alto Or *imagen\bitsPixel<>32 Or *imagen\orden<>0 Or *imagen\bytesLinea<#Ancho*4 Or *imagen\mascaraRoja<>$FF0000 Or *imagen\mascaraVerde<>$FF00 Or *imagen\mascaraAzul<>$FF
    errorCaptura="Formato XImage no admitido: "+Str(*imagen\ancho)+"x"+Str(*imagen\alto)+", bpp="+Str(*imagen\bitsPixel)+", orden="+Str(*imagen\orden)+", bytes_linea="+Str(*imagen\bytesLinea)+", mascaras="+Hex(*imagen\mascaraRoja)+"/"+Hex(*imagen\mascaraVerde)+"/"+Hex(*imagen\mascaraAzul)
    ProcedureReturn 0
  EndIf
  If Not *imagen\datos: errorCaptura="La imagen X11 no tiene datos": ProcedureReturn 0: EndIf
  errorCaptura="No se pudo reservar memoria o comprimir la imagen"
  *rgb=AllocateMemory((#Ancho*3+1)*#Alto): *comprimido=AllocateMemory(capacidad)
  If *rgb And *comprimido
    For y=0 To #Alto-1
      *origen=*imagen\datos+y**imagen\bytesLinea: *destino=*rgb+y*(#Ancho*3+1)+1
      For x=0 To #Ancho-1
        PokeA(*destino,PeekA(*origen+2)): PokeA(*destino+1,PeekA(*origen+1)): PokeA(*destino+2,PeekA(*origen))
        *origen+4: *destino+3
      Next
    Next
    If ZComprimir(*comprimido,@capacidad,*rgb,(#Ancho*3+1)*#Alto,3)=0
      *png=AllocateMemory(capacidad+80)
      If *png
        PokeA(*png,137): PokeS(*png+1,"PNG",3,#PB_Ascii)
        PokeA(*png+4,13): PokeA(*png+5,10): PokeA(*png+6,26): PokeA(*png+7,10)
        EscribirBE(@cabecera(),#Ancho): EscribirBE(@cabecera()+4,#Alto): cabecera(8)=8: cabecera(9)=2
        offset=8: offset+BloquePNG(*png+offset,"IHDR",@cabecera(),13)
        offset+BloquePNG(*png+offset,"IDAT",*comprimido,capacidad)
        offset+BloquePNG(*png+offset,"IEND",0,0): *tam\i=offset
      EndIf
    EndIf
  EndIf
  If *rgb: FreeMemory(*rgb): EndIf
  If *comprimido: FreeMemory(*comprimido): EndIf
  If *png: errorCaptura="": EndIf
  ProcedureReturn *png
EndProcedure
Procedure.i CapturarPNG(pantalla.i,*tam.Integer)
  Protected *imagen.ImagenX=XCaptura(pantalla,XRaiz(pantalla),0,0,#Ancho,#Alto,$FFFFFFFF,2),*png
  If Not *imagen: errorCaptura="XGetImage fallo al obtener la imagen de la ventana raiz": ProcedureReturn 0: EndIf
  *png=CodificarPNG(*imagen,*tam): XDestruir(*imagen): ProcedureReturn *png
EndProcedure
Procedure.i LanzarHijo(archivo.s,parametros.s)
  Protected Dim argumentos.i(16),Dim canal.l(1),i.i,n.i=CountString(parametros,"|")+1,pid.i,fd.i,errorSistema.l,leidos.i
  errorArranque=""
  If parametros="": n=0: EndIf
  If n>15: errorArranque="Demasiados argumentos de arranque": ProcedureReturn -1: EndIf
  If PosCanalArranque(@canal(),$80000): errorArranque="No se pudo crear el canal de diagnostico de arranque; POSIX "+Str(ErrorPosix()): ProcedureReturn -1: EndIf
  argumentos(0)=UTF8(archivo)
  For i=1 To n: argumentos(i)=UTF8(StringField(parametros,i,"|")): Next
  pid=PosFork()
  If pid=0
    PosCerrar(canal(0))
    fd=PosAbrir("/dev/null",0,0)
    If fd<0 Or PosDuplicar(fd,0)<0 Or PosDuplicar(2,1)<0
      errorSistema=ErrorPosix(): PosEscribir(canal(1),@errorSistema,4): PosSalir(125)
    EndIf
    If fd>2: PosCerrar(fd): EndIf
    ; Mantener solo el descriptor de diagnostico, con CLOEXEC: el padre ve EOF al ejecutar.
    If canal(1)>3: PosCerrarRango(3,canal(1)-1,0): EndIf
    PosCerrarRango(canal(1)+1,-1,0)
    PosEjecutar(archivo,@argumentos())
    errorSistema=ErrorPosix(): PosEscribir(canal(1),@errorSistema,4): PosSalir(125)
  EndIf
  If pid<0: errorArranque="No se pudo crear el proceso; POSIX "+Str(ErrorPosix()): EndIf
  PosCerrar(canal(1))
  If pid>0
    Repeat
      leidos=PosLeer(canal(0),@errorSistema,4)
    Until leidos>=0 Or ErrorPosix()<>4
    If leidos<>0
      errorArranque="No se pudo ejecutar "+archivo+"; error POSIX "+Str(errorSistema)
      If errorSistema=13: errorArranque+" (permiso denegado; comprueba permisos y montaje noexec)": EndIf
      If errorSistema=2: errorArranque+" (archivo o interprete ELF inexistente)": EndIf
      Protected estadoArranque.l
      PosEsperar(pid,@estadoArranque,0): pid=-1
    EndIf
  EndIf
  PosCerrar(canal(0))
  For i=0 To n: If argumentos(i): FreeMemory(argumentos(i)): EndIf: Next
  ProcedureReturn pid
EndProcedure
Procedure.i TeclaPermitida(tecla.s)
  If Len(tecla)=1 And Asc(tecla)>=32 And Asc(tecla)<=126: ProcedureReturn #True: EndIf
  ProcedureReturn Bool(FindString("|Return|Tab|BackSpace|Delete|Escape|Left|Right|Up|Down|Home|End|space|","|"+tecla+"|")>0 And tecla<>"")
EndProcedure
Procedure.i PulsarTecla(pantalla.i,tecla.s)
  Protected simbolo.i,codigo.i,modificador.i,mayuscula.i,c.i
  If Not TeclaPermitida(tecla): ProcedureReturn #False: EndIf
  If Len(tecla)=1: simbolo=Asc(tecla): Else: simbolo=XSimbolo(tecla): EndIf
  codigo=XCodigo(pantalla,simbolo): If Not codigo: ProcedureReturn #False: EndIf
  c=Asc(tecla): mayuscula=Bool(Len(tecla)=1 And ((c>=65 And c<=90) Or FindString(~"~!@#$%^&*()_+{}|:\"<>?",tecla)))
  modificador=XCodigo(pantalla,XSimbolo("Shift_L"))
  If mayuscula: XTecla(pantalla,modificador,1,0): EndIf
  XTecla(pantalla,codigo,1,0): XTecla(pantalla,codigo,0,0)
  If mayuscula: XTecla(pantalla,modificador,0,0): EndIf
  ProcedureReturn #True
EndProcedure
CompilerIf Not Defined(SondaAgente,#PB_Constant)
If ProgramParameter(0)="--version": OpenConsole(): PrintN("GraficoAgente PureBasic 0.9.2 (XImage y diagnostico de arranque)"): End: EndIf
SetEnvironmentVariable("DISPLAY",":99"): SetEnvironmentVariable("HOME","/tmp"): SetEnvironmentVariable("GDK_BACKEND","x11")
SetEnvironmentVariable("XDG_RUNTIME_DIR","/tmp"): SetEnvironmentVariable("LANG","C.UTF-8")
If tipo("/tmp/.X11-unix")=-2: CreateDirectory("/tmp/.X11-unix"): PosPermisos("/tmp/.X11-unix",1023): EndIf
Define servidor.i=LanzarHijo("/usr/bin/Xvfb",":99|-screen|0|800x600x24|-nolisten|tcp|-noreset"),pantalla.i,i.i,programa.i,estado.l,terminado.i,codigo.i
Define *buf=AllocateMemory(4097),n.i,texto.s,op.s,tipoEvento.s,x.i,y.i,m.i,*imagen,tam.i,*json
If servidor<=0 Or Not *buf: End 1: EndIf
For i=0 To 59
  pantalla=XApertura(":99"): If pantalla: Break: EndIf
  If PosEsperar(servidor,@estado,1)>0: servidor=0: Break: EndIf
  Delay(50)
Next
If pantalla
  programa=LanzarHijo("/trabajo/programa",""): If programa<=0: terminado=1: codigo=125: EndIf
  Delay(350)
  Repeat
    n=LeerTramaFD(0,*buf,4096): If n<0: Break: EndIf
    peticion=Analizar(PeekS(*buf,-1,#PB_UTF8)): respuesta=CreateJSON(#PB_Any): salida=SetJSONObject(JSONValue(respuesta)): errorTexto=""
    If peticion
      entrada=JSONValue(peticion): op=Cadena("op")
      If op="evento"
        tipoEvento=Cadena("tipo"): x=GetJSONInteger(GetJSONMember(entrada,"x")): y=GetJSONInteger(GetJSONMember(entrada,"y"))
        If tipoEvento="izquierdo" Or tipoEvento="derecho"
          If x>=0 And x<#Ancho And y>=0 And y<#Alto
            XMovimiento(pantalla,-1,x,y,0): i=1: If tipoEvento="derecho": i=3: EndIf
            XBoton(pantalla,i,1,0): XBoton(pantalla,i,0,0)
          Else: errorTexto="Coordenadas invalidas"
          EndIf
        ElseIf tipoEvento="tecla"
          If Not PulsarTecla(pantalla,Cadena("tecla")): errorTexto="Tecla no admitida": EndIf
        Else: errorTexto="Evento no admitido"
        EndIf
        XSincronizar(pantalla,0): Delay(60)
      ElseIf op<>"ver": errorTexto="Operacion no admitida"
      EndIf
      If Not terminado And PosEsperar(programa,@estado,1)>0
        terminado=1: If estado & $7F=0: codigo=(estado>>8)&255: Else: codigo=128+(estado & $7F): EndIf
      EndIf
      If errorTexto=""
        *imagen=CapturarPNG(pantalla,@tam)
        If *imagen
          Texto("datos",Base64Encoder(*imagen,tam)): Texto("sha256",LCase(Fingerprint(*imagen,tam,#PB_Cipher_SHA2,256)))
          Numero("tam",tam): Numero("ancho",#Ancho): Numero("alto",#Alto): Numero("codigo",codigo): Logico("activo",Bool(Not terminado))
          If errorArranque<>"": Texto("registro",errorArranque): EndIf
          FreeMemory(*imagen)
        Else: errorTexto="No se pudo capturar la pantalla: "+errorCaptura
        EndIf
      EndIf
      FreeJSON(peticion)
    Else: errorTexto="Orden invalida"
    EndIf
    Logico("ok",Bool(errorTexto="")): If errorTexto<>"": Texto("mensaje",errorTexto): EndIf
    texto=ComposeJSON(respuesta): FreeJSON(respuesta): *json=UTF8(texto)
    If Not *json: Break: EndIf
    i=enviar_trama(*json,StringByteLength(texto,#PB_UTF8)): FreeMemory(*json): If Not i: Break: EndIf
  ForEver
EndIf
If programa>0 And Not terminado: PosMatar(programa,9): PosEsperar(programa,@estado,0): EndIf
If pantalla: XCerrar(pantalla): EndIf
If servidor>0: PosMatar(servidor,9): PosEsperar(servidor,@estado,0): EndIf
FreeMemory(*buf)
If Not pantalla: End 1: EndIf
CompilerEndIf
