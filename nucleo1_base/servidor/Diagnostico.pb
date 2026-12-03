EnableExplicit
XIncludeFile "../../comun/linux/Administracion.pbi"
XIncludeFile "../../comun/linux/VerificarPantalla.pbi"
Global carpetaRespaldo.s,errorVisor.s,proyectoSonda.s,sesionSonda.s,proyectoCreado.i
Procedure.i HexadecimalVisor(texto.s,tam.i)
  Protected i.i
  If Len(texto)<>tam: ProcedureReturn 0: EndIf
  For i=1 To tam
    If Not FindString("0123456789abcdef",Mid(texto,i,1)): ProcedureReturn 0: EndIf
  Next
  ProcedureReturn 1
EndProcedure
Procedure.s CampoVisor(respuestaTexto.s,nombre.s)
  Protected j.i=Analizar(respuestaTexto),m.i,resultado.s
  If j
    m=GetJSONMember(JSONValue(j),nombre)
    If m And JSONType(m)=#PB_JSON_String: resultado=GetJSONString(m): EndIf
    FreeJSON(j)
  EndIf
  ProcedureReturn resultado
EndProcedure
Procedure.s PedidoVisor(op.s)
  Protected j.i=CreateJSON(#PB_Any),r.i,resultado.s
  If Not j: ProcedureReturn "": EndIf
  r=SetJSONObject(JSONValue(j))
  SetJSONInteger(AddJSONMember(r,"v"),0): SetJSONString(AddJSONMember(r,"op"),op)
  SetJSONString(AddJSONMember(r,"proyecto"),proyectoSonda)
  Select op
    Case "subir"
      Protected fuente.s=LeerTexto("/opt/pbremote/datos/PruebaCaptura.pb"),*bytes=UTF8(fuente),tam.i=StringByteLength(fuente,#PB_UTF8)
      If Not *bytes Or tam<1: FreeJSON(j): ProcedureReturn "": EndIf
      SetJSONString(AddJSONMember(r,"ruta"),"PruebaCaptura.pb")
      SetJSONString(AddJSONMember(r,"datos"),Base64Encoder(*bytes,tam))
      SetJSONString(AddJSONMember(r,"sha256"),LCase(Fingerprint(*bytes,tam,#PB_Cipher_SHA2,256)))
      SetJSONString(AddJSONMember(r,"anterior"),""): FreeMemory(*bytes)
    Case "compilar"
      SetJSONString(AddJSONMember(r,"ruta"),"PruebaCaptura.pb")
      SetJSONString(AddJSONMember(r,"motor"),"c"): SetJSONString(AddJSONMember(r,"formato"),"gui")
      SetJSONBoolean(AddJSONMember(r,"hilos"),#False): SetJSONBoolean(AddJSONMember(r,"optimizar"),#False)
    Case "gui_cerrar","gui_ver"
      SetJSONString(AddJSONMember(r,"sesion"),sesionSonda)
    Case "revision","borrar"
      SetJSONString(AddJSONMember(r,"ambito"),"proyecto"): SetJSONString(AddJSONMember(r,"ruta"),"")
  EndSelect
  resultado=ComposeJSON(j): FreeJSON(j): ProcedureReturn resultado
EndProcedure
Procedure.i LimpiarSondaVisor()
  Protected texto.s,j.i,r.i,revision.s,ok.i=1
  If sesionSonda<>""
    If SolicitarVPS(PedidoVisor("gui_cerrar"))="": ok=0: Else: sesionSonda="": EndIf
  EndIf
  If proyectoCreado
    texto=SolicitarVPS(PedidoVisor("revision")): revision=CampoVisor(texto,"revision")
    If Not HexadecimalVisor(revision,64): ProcedureReturn 0: EndIf
    j=Analizar(PedidoVisor("borrar"))
    If Not j: ProcedureReturn 0: EndIf
    r=JSONValue(j): SetJSONString(AddJSONMember(r,"revision"),revision)
    texto=ComposeJSON(j): FreeJSON(j)
    If SolicitarVPS(texto)="": ok=0: Else: proyectoCreado=0: EndIf
  EndIf
  ProcedureReturn ok
EndProcedure
Procedure.i EnteroCabeceraVisor(*p)
  ProcedureReturn (PeekA(*p)&255)*16777216+(PeekA(*p+1)&255)*65536+(PeekA(*p+2)&255)*256+(PeekA(*p+3)&255)
EndProcedure
Procedure.i VerificarPantallaVisor(texto.s)
  Protected j.i=Analizar(texto),r.i,m.i,tam.i,n.i,datos.s,hash.s,*png,ok.i
  If Not j: ProcedureReturn 0: EndIf
  r=JSONValue(j): m=GetJSONMember(r,"tam")
  If m And JSONType(m)=#PB_JSON_Number: tam=GetJSONInteger(m): EndIf
  m=GetJSONMember(r,"activo")
  If Not m Or JSONType(m)<>#PB_JSON_Boolean Or Not GetJSONBoolean(m): FreeJSON(j): ProcedureReturn 0: EndIf
  datos=CampoVisor(texto,"datos"): hash=CampoVisor(texto,"sha256")
  If tam>=40 And tam<=2*1024*1024 And HexadecimalVisor(hash,64)
    *png=AllocateMemory(tam+1)
    If *png
      n=Base64Decoder(datos,*png,tam+1)
      If n=tam And Base64Encoder(*png,tam)=datos And LCase(Fingerprint(*png,tam,#PB_Cipher_SHA2,256))=hash
        ok=MarcadorPantalla(*png,tam)
      EndIf
      FreeMemory(*png)
    EndIf
  EndIf
  FreeJSON(j): ProcedureReturn ok
EndProcedure
Procedure.i ProbarVisor()
  Protected texto.s,j.i,r.i,m.i,ruta.s,codigo.i=-1,inicio.i
  proyectoSonda="Sonda_Visor_"+Str(Date())+"_"+Right(carpetaRespaldo,6)
  If SolicitarVPS(PedidoVisor("crear"))="": errorVisor="No se pudo crear el proyecto exclusivo de comprobacion: "+diagnostico: ProcedureReturn 0: EndIf
  proyectoCreado=1
  If SolicitarVPS(PedidoVisor("subir"))="": errorVisor="No se pudo cargar la fuente de comprobacion: "+diagnostico: ProcedureReturn 0: EndIf
  PrintN("Compilando un programa grafico de comprobacion en el aislamiento existente...")
  texto=SolicitarVPS(PedidoVisor("compilar"))
  j=Analizar(texto)
  If j
    m=GetJSONMember(JSONValue(j),"codigo")
    If m And JSONType(m)=#PB_JSON_Number: codigo=GetJSONInteger(m): EndIf
    FreeJSON(j)
  EndIf
  ruta=CampoVisor(texto,"ruta")
  If codigo<>0 Or Len(ruta)<>68 Or Right(ruta,4)<>".elf" Or Not HexadecimalVisor(Left(ruta,64),64)
    errorVisor="Fallo de compilacion de la comprobacion. "+diagnostico+" "+texto: ProcedureReturn 0
  EndIf
  j=Analizar(PedidoVisor("gui_iniciar"))
  If Not j: errorVisor="Sin memoria para preparar la prueba": ProcedureReturn 0: EndIf
  r=JSONValue(j): SetJSONString(AddJSONMember(r,"ruta"),ruta): texto=ComposeJSON(j): FreeJSON(j)
  PrintN("Abriendo el programa y solicitando una captura X11 real de 800x600...")
  texto=SolicitarVPS(texto): sesionSonda=CampoVisor(texto,"sesion")
  inicio=ElapsedMilliseconds()
  While HexadecimalVisor(sesionSonda,32) And Not VerificarPantallaVisor(texto) And ElapsedMilliseconds()-inicio<5000
    Delay(150): texto=SolicitarVPS(PedidoVisor("gui_ver"))
    If texto="": Break: EndIf
  Wend
  If Not HexadecimalVisor(sesionSonda,32) Or Not VerificarPantallaVisor(texto)
    errorVisor="El programa grafico no permanece activo o no se confirma su captura. "+diagnostico
    If texto<>""
      j=Analizar(texto)
      If j
        m=GetJSONMember(JSONValue(j),"codigo")
        If m And JSONType(m)=#PB_JSON_Number: errorVisor+" Retorno del programa: "+Str(GetJSONInteger(m)): EndIf
        FreeJSON(j)
      EndIf
      errorVisor+" "+CampoVisor(texto,"registro")
    EndIf
    ProcedureReturn 0
  EndIf
  ProcedureReturn 1
EndProcedure
OpenConsole(): PosSenal(13,1)
Define texto.s,j.i,r.i,m.i,completo.i=Bool(ProgramParameter(0)="--completo"),ok.i
texto=SolicitarVPS(~"{\"v\":0,\"op\":\"estado\"}")
j=Analizar(texto)
If Not j: PrintN("No se confirma el gestor: "+diagnostico): End 1: EndIf
r=JSONValue(j): m=GetJSONMember(r,"sandbox_operativo")
ok=Bool(m And JSONType(m)=#PB_JSON_Boolean And GetJSONBoolean(m)): FreeJSON(j)
If Not ok: PrintN("El aislamiento de trabajos no supera la prueba real: "+CampoVisor(texto,"diagnostico_sandbox")): End 1: EndIf
texto=SolicitarVPS(~"{\"v\":0,\"op\":\"zona_listar\",\"ruta\":\"\",\"desde\":0,\"version\":\"\"}")
If texto="": PrintN("No se confirma la zona de trabajo: "+diagnostico): End 1: EndIf
PrintN("CORRECTO: gestor, zona de trabajo y aislamiento nativo operativos.")
If completo
  carpetaRespaldo=Str(Date())+Hex(Random(2147483647))
  ok=ProbarVisor()
  If Not LimpiarSondaVisor(): PrintN("Limpieza pendiente del proyecto propio: "+proyectoSonda): ok=0: EndIf
  If Not ok: PrintN("PRUEBA COMPLETA NO CONFIRMADA: "+errorVisor): End 1: EndIf
  PrintN("CORRECTO: compilacion C, programa grafico activo y captura 800x600 con el color del programa verificados en el VPS.")
EndIf
