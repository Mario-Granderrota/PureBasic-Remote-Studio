UsePNGImageDecoder()
Global modoVisor.s,botonInterrumpirVisor.i,liberarVisorPendiente.i
Global ventanaVisor.i,lienzoVisor.i,estadoVisor.i,botonCerrarVisor.i,comboTeclaVisor.i,botonTeclaVisor.i,imagenVisor.i
Global sesionVisor.s,proyectoVisor.s,conexionVisor.s,proximoVisor.i,cerrarVisorPendiente.i,salirTrasVisor.i
Structure EventoVisor
  tipo.s: x.i: y.i: tecla.s
EndStructure
Global NewList eventosVisor.EventoVisor()
Procedure CerrarVisorLocal()
  If ventanaVisor And IsWindow(ventanaVisor): CloseWindow(ventanaVisor): EndIf
  If imagenVisor: FreeImage(imagenVisor): EndIf
  ventanaVisor=0: imagenVisor=0: sesionVisor="": modoVisor="": liberarVisorPendiente=0: cerrarVisorPendiente=#False: ClearList(eventosVisor())
EndProcedure
Procedure SolicitarCerrarVisor()
  If sesionVisor="": CerrarVisorLocal(): ProcedureReturn: EndIf
  cerrarVisorPendiente=#True: ClearList(eventosVisor())
  If ventanaVisor: SetGadgetText(estadoVisor,"Cerrando la sesion del VPS…"): EndIf
EndProcedure
Procedure EncolarVisor(tipo.s,x.i=0,y.i=0,tecla.s="")
  If sesionVisor="" Or cerrarVisorPendiente Or ListSize(eventosVisor())>=64: ProcedureReturn: EndIf
  AddElement(eventosVisor()): eventosVisor()\tipo=tipo: eventosVisor()\x=x: eventosVisor()\y=y: eventosVisor()\tecla=tecla
EndProcedure
Procedure.i MostrarConsolaVisor(r.i)
  Protected m.i=GetJSONMember(r,"tam"),tam.i,datos.s=Protocolo::Cadena(r,"datos"),*buf,n.i,i.i,texto.s,activo.i,codigo.i
  If Not m Or JSONType(m)<>#PB_JSON_Number: ProcedureReturn #False: EndIf
  tam=GetJSONInteger(m): If tam<0 Or tam>262144 Or GetJSONDouble(m)<>tam: ProcedureReturn #False: EndIf
  *buf=AllocateMemory(tam+4): If Not *buf: ProcedureReturn #False: EndIf
  n=Base64Decoder(datos,*buf,tam+1): If datos="": n=0: EndIf
  If n<>tam Or Base64Encoder(*buf,tam)<>datos Or LCase(Fingerprint(*buf,tam,#PB_Cipher_SHA2,256))<>Protocolo::Cadena(r,"sha256")
    FreeMemory(*buf): ProcedureReturn #False
  EndIf
  For i=0 To tam-1
    n=PeekA(*buf+i)&255
    If n<32 And n<>9 And n<>10 And n<>13: PokeA(*buf+i,63): EndIf
  Next
  texto=PeekS(*buf,tam,#PB_UTF8): FreeMemory(*buf)
  If Not ventanaVisor
    ventanaVisor=OpenWindow(#PB_Any,0,0,920,650,"Prueba Linux · consola interactiva",#PB_Window_SystemMenu|#PB_Window_ScreenCentered,WindowID(0))
    If Not ventanaVisor: ProcedureReturn #False: EndIf
    lienzoVisor=EditorGadget(#PB_Any,10,10,900,520,#PB_Editor_ReadOnly)
    comboTeclaVisor=StringGadget(#PB_Any,10,540,650,28,"")
    botonTeclaVisor=ButtonGadget(#PB_Any,670,540,110,28,"Enviar linea")
    botonInterrumpirVisor=ButtonGadget(#PB_Any,790,540,120,28,"Ctrl+C")
    estadoVisor=TextGadget(#PB_Any,10,580,680,55,"")
    botonCerrarVisor=ButtonGadget(#PB_Any,700,592,210,32,"Detener prueba")
    SetGadgetAttribute(comboTeclaVisor,#PB_String_MaximumLength,512)
    conexionVisor=IdentidadConexion(): proyectoVisor=tarea\proyecto
  EndIf
  modoVisor="consola": sesionVisor=Protocolo::Cadena(r,"sesion")
  If Len(sesionVisor)<>32: ProcedureReturn #False: EndIf
  SetGadgetText(lienzoVisor,texto): SetGadgetState(lienzoVisor,Len(texto))
  flujoActual\programa=texto
  m=GetJSONMember(r,"activo"): If m And JSONType(m)=#PB_JSON_Boolean: activo=GetJSONBoolean(m): EndIf
  m=GetJSONMember(r,"codigo"): If m And JSONType(m)=#PB_JSON_Number: codigo=GetJSONInteger(m): EndIf
  If activo
    SetGadgetText(estadoVisor,"EN EJECUCION · entrada por lineas · terminal PTY · se muestran hasta 256 KiB recientes")
  Else
    SetGadgetText(estadoVisor,"FINALIZADO · retorno "+Str(codigo)+" · liberando temporales de la prueba")
    DisableGadget(comboTeclaVisor,1): DisableGadget(botonTeclaVisor,1): DisableGadget(botonInterrumpirVisor,1): liberarVisorPendiente=1
  EndIf
  proximoVisor=ElapsedMilliseconds()+500: ProcedureReturn #True
EndProcedure
Procedure.i MostrarVisor(r.i)
  Protected tam.i,m.i,n.i,*buf,datos.s=Protocolo::Cadena(r,"datos"),nueva.i,token.s=Protocolo::Cadena(r,"sesion")
  If Protocolo::Cadena(r,"modo")="consola": ProcedureReturn MostrarConsolaVisor(r): EndIf
  modoVisor="gui"
  m=GetJSONMember(r,"tam"): If Not m Or JSONType(m)<>#PB_JSON_Number: ProcedureReturn: EndIf
  tam=GetJSONInteger(m)
  If tam<32 Or tam>4*1024*1024 Or GetJSONDouble(m)<>tam Or Len(token)<>32: ProcedureReturn: EndIf
  *buf=AllocateMemory(tam+1): If Not *buf: ProcedureReturn: EndIf
  n=Base64Decoder(datos,*buf,tam+1)
  If n<>tam Or Base64Encoder(*buf,tam)<>datos Or LCase(Fingerprint(*buf,tam,#PB_Cipher_SHA2,256))<>Protocolo::Cadena(r,"sha256")
    FreeMemory(*buf): ProcedureReturn
  EndIf
  ; Limitar dimensiones antes de invocar el decodificador PNG.
  If PeekA(*buf)<>137 Or PeekS(*buf+1,3,#PB_Ascii)<>"PNG" Or PeekA(*buf+16)<>0 Or PeekA(*buf+17)<>0 Or PeekA(*buf+18)<>3 Or PeekA(*buf+19)<>32 Or PeekA(*buf+20)<>0 Or PeekA(*buf+21)<>0 Or PeekA(*buf+22)<>2 Or PeekA(*buf+23)<>88
    FreeMemory(*buf): ProcedureReturn
  EndIf
  nueva=CatchImage(#PB_Any,*buf,tam): FreeMemory(*buf): If Not nueva: ProcedureReturn: EndIf
  If ImageWidth(nueva)<>800 Or ImageHeight(nueva)<>600: FreeImage(nueva): ProcedureReturn: EndIf
  If Not ventanaVisor
    ventanaVisor=OpenWindow(#PB_Any,0,0,820,700,"Ventana Linux en el VPS · visor interactivo",#PB_Window_SystemMenu|#PB_Window_ScreenCentered,WindowID(0))
    If Not ventanaVisor: FreeImage(nueva): ProcedureReturn: EndIf
    lienzoVisor=CanvasGadget(#PB_Any,10,10,800,600,#PB_Canvas_Keyboard|#PB_Canvas_DrawFocus)
    estadoVisor=TextGadget(#PB_Any,10,618,800,32,"")
    comboTeclaVisor=ComboBoxGadget(#PB_Any,10,660,150,28)
    For n=1 To 12: AddGadgetItem(comboTeclaVisor,-1,StringField("Return|Tab|BackSpace|Delete|Escape|Left|Right|Up|Down|Home|End|space",n,"|")): Next
    SetGadgetState(comboTeclaVisor,0)
    botonTeclaVisor=ButtonGadget(#PB_Any,170,660,150,28,"Enviar tecla")
    botonCerrarVisor=ButtonGadget(#PB_Any,620,660,190,28,"Terminar sesion Linux")
    conexionVisor=IdentidadConexion(): proyectoVisor=tarea\proyecto
  EndIf
  sesionVisor=token
  If imagenVisor: FreeImage(imagenVisor): EndIf
  imagenVisor=nueva
  If StartDrawing(CanvasOutput(lienzoVisor)): DrawImage(ImageID(imagenVisor),0,0): StopDrawing(): EndIf
  m=GetJSONMember(r,"activo")
  If m And GetJSONBoolean(m)
    SetGadgetText(estadoVisor,"800 × 600 · clic izquierdo/derecho y teclado ASCII · actualizacion aproximada cada segundo")
  Else
    SetGadgetText(estadoVisor,"El programa ha terminado. Se conserva la ultima imagen y se liberan los temporales."): liberarVisorPendiente=1
  EndIf
  proximoVisor=ElapsedMilliseconds()+1000
  ProcedureReturn #True
EndProcedure
Procedure ProcesarVisor()
  If hilo Or sesionVisor="" Or refresco<>"": ProcedureReturn: EndIf
  If conexionVisor<>IdentidadConexion()
    MessageRequester("Visor","La conexion cambio. El visor se cierra localmente; la sesion caducara en el VPS tras cinco minutos sin actividad.")
    CerrarVisorLocal(): ProcedureReturn
  EndIf
  If cerrarVisorPendiente Or liberarVisorPendiente
    Iniciar("gui_cerrar")
  ElseIf FirstElement(eventosVisor())
    Iniciar("gui_evento")
  ElseIf ElapsedMilliseconds()>=proximoVisor
    Iniciar("gui_ver")
  EndIf
EndProcedure
Procedure EventoLienzo()
  If modoVisor<>"gui": ProcedureReturn: EndIf
  Protected tecla.i,nombre.s
  Select EventType()
    Case #PB_EventType_LeftButtonDown, #PB_EventType_RightButtonDown
      nombre="izquierdo": If EventType()=#PB_EventType_RightButtonDown: nombre="derecho": EndIf
      EncolarVisor(nombre,GetGadgetAttribute(lienzoVisor,#PB_Canvas_MouseX),GetGadgetAttribute(lienzoVisor,#PB_Canvas_MouseY))
    Case #PB_EventType_Input
      tecla=GetGadgetAttribute(lienzoVisor,#PB_Canvas_Input)
      If tecla>=32 And tecla<=126
        nombre=Chr(tecla): If tecla=32: nombre="space": EndIf
        EncolarVisor("tecla",0,0,nombre)
      EndIf
    Case #PB_EventType_KeyDown
      tecla=GetGadgetAttribute(lienzoVisor,#PB_Canvas_Key)
      Select tecla
        Case #PB_Shortcut_Return: nombre="Return"
        Case #PB_Shortcut_Tab: nombre="Tab"
        Case #PB_Shortcut_Back: nombre="BackSpace"
        Case #PB_Shortcut_Delete: nombre="Delete"
        Case #PB_Shortcut_Escape: nombre="Escape"
        Case #PB_Shortcut_Left: nombre="Left"
        Case #PB_Shortcut_Right: nombre="Right"
        Case #PB_Shortcut_Up: nombre="Up"
        Case #PB_Shortcut_Down: nombre="Down"
      EndSelect
      If nombre<>"": EncolarVisor("tecla",0,0,nombre): EndIf
  EndSelect
EndProcedure
