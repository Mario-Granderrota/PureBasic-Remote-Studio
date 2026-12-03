XIncludeFile "25_zona_modelo.pbi"
Global ventanaZona.i,listaZona.i,rutaZona.i,padreZona.i,recargarZona.i,anteriorZona.i,siguienteZona.i,verZona.i,descargarZona.i,estadoZona.i
Global ordenZona.i,descendenteZona.i,localZona.i,detalleZona.i
Global ventanaVistaZona.i,textoVistaZona.i,zonaRuta.s,zonaVersion.s,zonaDesde.q,zonaSiguiente.q=-1,zonaArchivo.s,zonaConexion.s
Global Dim nombresZona.s(255)
Global NewList filasZona.ZonaVista::Entrada()
Procedure.s ZonaRutaSeleccionada()
  Protected fila.i=GetGadgetState(listaZona),nombre.s
  If fila<0 Or fila>255: ProcedureReturn "": EndIf
  nombre=nombresZona(fila): If zonaRuta<>"": nombre=zonaRuta+"/"+nombre: EndIf
  ProcedureReturn nombre
EndProcedure
Procedure DetalleSeleccionZona()
  Protected fila.i=GetGadgetState(listaZona),texto.s
  DisableGadget(verZona,1): DisableGadget(descargarZona,1)
  If fila<0 Or fila>255: SetGadgetText(detalleZona,"Selecciona un archivo para ver su tamaño exacto y sus fechas."): ProcedureReturn: EndIf
  ForEach filasZona()
    If filasZona()\nombre=nombresZona(fila)
      texto=ZonaVista::NombreVisible(ZonaRutaSeleccionada())
      If filasZona()\tipo="archivo": texto+" · "+Str(filasZona()\tam)+" bytes": EndIf
      texto+Chr(10)+"Modificado: "+ZonaVista::Fecha(filasZona()\modificado,filasZona()\hayModificado,GetGadgetState(localZona))
      texto+" · Creado en VPS: "+ZonaVista::Fecha(filasZona()\creado,filasZona()\hayCreado,GetGadgetState(localZona))
      If GetGadgetState(localZona): texto+" · Hora local de Windows": Else: texto+" · UTC": EndIf
      SetGadgetText(detalleZona,texto)
      DisableGadget(verZona,Bool(filasZona()\tipo<>"archivo" And filasZona()\tipo<>"carpeta"))
      DisableGadget(descargarZona,Bool(filasZona()\tipo<>"archivo"))
      Break
    EndIf
  Next
EndProcedure
Procedure DibujarZona()
  Protected seleccion.s,i.i,local.i=GetGadgetState(localZona),texto.s
  If GetGadgetState(listaZona)>=0: seleccion=nombresZona(GetGadgetState(listaZona)): EndIf
  ZonaVista::Ordenar(filasZona(),GetGadgetState(ordenZona),GetGadgetState(descendenteZona))
  ClearGadgetItems(listaZona)
  For i=0 To 255: nombresZona(i)="": Next
  i=0
  ForEach filasZona()
    nombresZona(i)=filasZona()\nombre
    texto=ZonaVista::NombreVisible(filasZona()\nombre)+Chr(10)+filasZona()\tipo+Chr(10)+ZonaVista::Tamano(filasZona()\tam,filasZona()\tipo)
    texto+Chr(10)+ZonaVista::Fecha(filasZona()\modificado,filasZona()\hayModificado,local)
    texto+Chr(10)+ZonaVista::Fecha(filasZona()\creado,filasZona()\hayCreado,local)
    AddGadgetItem(listaZona,-1,texto)
    If filasZona()\nombre=seleccion: SetGadgetState(listaZona,i): EndIf
    i+1
  Next
  If local
    SetGadgetItemText(listaZona,-1,"Modificado (local)",3): SetGadgetItemText(listaZona,-1,"Creado en VPS (local)",4)
  Else
    SetGadgetItemText(listaZona,-1,"Modificado (UTC)",3): SetGadgetItemText(listaZona,-1,"Creado en VPS (UTC)",4)
  EndIf
  DisableGadget(anteriorZona,Bool(zonaDesde=0)): DisableGadget(siguienteZona,Bool(zonaSiguiente<0)): DisableGadget(padreZona,Bool(zonaRuta=""))
  SetGadgetText(estadoZona,"Página "+Str(zonaDesde/256+1)+" · "+Str(ListSize(filasZona()))+" elementos · Carpetas primero · Orden aplicado a esta página.")
  DetalleSeleccionZona()
EndProcedure
Procedure RedimensionarZona()
  Protected ancho.i=WindowWidth(ventanaZona),alto.i=WindowHeight(ventanaZona),anchoNombre.i=ancho-620
  If anchoNombre<340: anchoNombre=340: EndIf
  ResizeGadget(rutaZona,10,10,ancho-20,28): ResizeGadget(listaZona,10,122,ancho-20,alto-267)
  SetGadgetItemAttribute(listaZona,0,#PB_ListIcon_ColumnWidth,anchoNombre,0)
  ResizeGadget(verZona,10,alto-135,160,30): ResizeGadget(descargarZona,180,alto-135,185,30)
  ResizeGadget(detalleZona,10,alto-96,ancho-20,52): ResizeGadget(estadoZona,10,alto-39,ancho-20,29)
EndProcedure
Procedure CargarZona(reiniciar.i=1)
  If hilo: ProcedureReturn: EndIf
  If reiniciar: zonaDesde=0: zonaVersion="": EndIf
  DisableGadget(verZona,1): DisableGadget(descargarZona,1)
  ClearGadgetItems(listaZona): ClearList(filasZona())
  SetGadgetText(detalleZona,""): SetGadgetText(estadoZona,"Cargando zona de trabajo…")
  Iniciar("zona_listar")
EndProcedure
Procedure AbrirZona()
  If hilo: ProcedureReturn: EndIf
  If Not ventanaZona
    zonaRuta="": zonaConexion=IdentidadConexion()
    ventanaZona=OpenWindow(#PB_Any,0,0,1060,680,"Zona de trabajo completa del VPS",#PB_Window_SystemMenu|#PB_Window_ScreenCentered|#PB_Window_SizeGadget|#PB_Window_MaximizeGadget,WindowID(0))
    WindowBounds(ventanaZona,960,500,#PB_Ignore,#PB_Ignore)
    rutaZona=StringGadget(#PB_Any,10,10,1040,28,"",#PB_String_ReadOnly)
    padreZona=ButtonGadget(#PB_Any,10,48,125,28,"Carpeta superior")
    recargarZona=ButtonGadget(#PB_Any,145,48,100,28,"Actualizar")
    anteriorZona=ButtonGadget(#PB_Any,255,48,90,28,"Anterior")
    siguienteZona=ButtonGadget(#PB_Any,355,48,90,28,"Siguiente")
    TextGadget(#PB_Any,10,88,85,24,"Ordenar por:")
    ordenZona=ComboBoxGadget(#PB_Any,105,82,170,28)
    AddGadgetItem(ordenZona,-1,"Nombre"): AddGadgetItem(ordenZona,-1,"Modificado"): AddGadgetItem(ordenZona,-1,"Creado en VPS")
    AddGadgetItem(ordenZona,-1,"Tamaño"): AddGadgetItem(ordenZona,-1,"Tipo"): SetGadgetState(ordenZona,1)
    descendenteZona=CheckBoxGadget(#PB_Any,290,82,140,28,"Descendente"): SetGadgetState(descendenteZona,1)
    localZona=CheckBoxGadget(#PB_Any,445,82,230,28,"Hora local de Windows"): SetGadgetState(localZona,1)
    listaZona=ListIconGadget(#PB_Any,10,122,1040,413,"Nombre",440,#PB_ListIcon_FullRowSelect|#PB_ListIcon_AlwaysShowSelection|#PB_ListIcon_GridLines)
    AddGadgetColumn(listaZona,1,"Tipo",85): AddGadgetColumn(listaZona,2,"Tamaño",95)
    AddGadgetColumn(listaZona,3,"Modificado (local)",180): AddGadgetColumn(listaZona,4,"Creado en VPS (local)",190)
    verZona=ButtonGadget(#PB_Any,10,545,160,30,"Ver contenido")
    descargarZona=ButtonGadget(#PB_Any,180,545,185,30,"Descargar archivo…")
    detalleZona=TextGadget(#PB_Any,10,584,1040,52,"")
    estadoZona=TextGadget(#PB_Any,10,641,1040,29,"")
    GadgetToolTip(localZona,"Convierte las fechas UTC usando la zona horaria configurada en Windows, incluido el horario de verano de cada fecha.")
    GadgetToolTip(listaZona,"Doble clic: abrir carpeta o ver archivo. Creado en VPS corresponde a esta copia; si el servidor no lo proporciona, aparece No disponible.")
    RedimensionarZona()
  ElseIf zonaConexion<>IdentidadConexion()
    MessageRequester("Zona remota","Cierra esta ventana y vuelve a abrirla con la conexión actual."): ProcedureReturn
  EndIf
  SetActiveWindow(ventanaZona): CargarZona()
EndProcedure
Procedure.i MostrarZona(r.i)
  Protected m.i
  If Not ventanaZona: ProcedureReturn 0: EndIf
  If Not ZonaVista::LeerListado(r,filasZona())
    ClearGadgetItems(listaZona): SetGadgetText(estadoZona,"Listado rechazado: datos no válidos"): ProcedureReturn 0
  EndIf
  zonaVersion=Protocolo::Cadena(r,"version"): m=GetJSONMember(r,"siguiente"): zonaSiguiente=-1
  If m And JSONType(m)=#PB_JSON_Number: zonaSiguiente=GetJSONInteger(m): EndIf
  SetGadgetText(rutaZona,Protocolo::Cadena(r,"raiz")+"/"+zonaRuta)
  DibujarZona(): ProcedureReturn 1
EndProcedure
Procedure VistaZona(r.i)
  Protected tam.i,m.i,*buf,datos.s=Protocolo::Cadena(r,"datos"),n.i,texto.s,linea.s,i.i,k.i,c.i,total.q,limite.i,finLinea.i
  m=GetJSONMember(r,"tam"): If Not m Or JSONType(m)<>#PB_JSON_Number: ProcedureReturn: EndIf
  tam=GetJSONInteger(m): If tam<0 Or tam>262144 Or GetJSONDouble(m)<>tam: ProcedureReturn: EndIf
  *buf=AllocateMemory(tam+4): If Not *buf: ProcedureReturn: EndIf
  n=Base64Decoder(datos,*buf,tam+1): If datos="": n=0: EndIf
  If n<>tam Or Base64Encoder(*buf,tam)<>datos Or LCase(Fingerprint(*buf,tam,#PB_Cipher_SHA2,256))<>Protocolo::Cadena(r,"sha256"): FreeMemory(*buf): ProcedureReturn: EndIf
  texto=Archivos::TextoUTF8(*buf,tam)
  If tam>0 And texto=""
    limite=tam: If limite>4096: limite=4096: EndIf
    texto="Vista hexadecimal de los primeros "+Str(limite)+" bytes:"+Chr(10)
    For i=0 To limite-1 Step 16
      linea=RSet(Hex(i),8,"0")+"  "
      finLinea=i+15: If finLinea>=tam: finLinea=tam-1: EndIf
      For k=i To finLinea: linea+RSet(Hex(PeekA(*buf+k)&255),2,"0")+" ": Next
      texto+linea+Chr(10)
    Next
  EndIf
  FreeMemory(*buf): m=GetJSONMember(r,"total"): If m: total=GetJSONInteger(m): EndIf
  If total>tam: texto+Chr(10)+"[Vista parcial. Usa Descargar para obtener el archivo completo.]": EndIf
  If Not ventanaVistaZona
    ventanaVistaZona=OpenWindow(#PB_Any,0,0,900,610,"Contenido remoto · solo lectura",#PB_Window_SystemMenu|#PB_Window_ScreenCentered,WindowID(ventanaZona))
    textoVistaZona=EditorGadget(#PB_Any,10,10,880,590,#PB_Editor_ReadOnly|#PB_Editor_WordWrap)
  EndIf
  SetWindowTitle(ventanaVistaZona,"Solo lectura: "+zonaArchivo): SetGadgetText(textoVistaZona,texto): SetActiveWindow(ventanaVistaZona)
EndProcedure
Procedure AccionZona(descargar.i)
  Protected fila.i=GetGadgetState(listaZona),tipo.s,local.s,nombre.s
  If hilo Or fila<0 Or zonaConexion<>IdentidadConexion(): ProcedureReturn: EndIf
  tipo=GetGadgetItemText(listaZona,fila,1): zonaArchivo=ZonaRutaSeleccionada()
  If tipo="carpeta"
    zonaRuta=zonaArchivo: CargarZona(): ProcedureReturn
  EndIf
  If tipo<>"archivo": MessageRequester("Zona remota","Los enlaces y archivos especiales se muestran, pero no se abren ni se siguen."): ProcedureReturn: EndIf
  If descargar
    nombre=nombresZona(fila)
    If Not Lotes::NombreValido(nombre): nombre="archivo_remoto.bin": EndIf
    local=SaveFileRequester("Guardar archivo remoto completo",GetHomeDirectory()+nombre,"Todos|*.*",0)
    If local<>"": Iniciar("zona_descargar",local): EndIf
  Else: Iniciar("zona_leer")
  EndIf
EndProcedure
Procedure EventosZona(control.i)
  If Not ventanaZona Or hilo: ProcedureReturn: EndIf
  Select control
    Case padreZona: zonaRuta=CarpetaPadre(zonaRuta): CargarZona()
    Case recargarZona: CargarZona()
    Case anteriorZona
      If zonaDesde>=256: zonaDesde-256: CargarZona(0): EndIf
    Case siguienteZona
      If zonaSiguiente>=0: zonaDesde=zonaSiguiente: CargarZona(0): EndIf
    Case ordenZona,descendenteZona,localZona: DibujarZona()
    Case verZona: AccionZona(0)
    Case descargarZona: AccionZona(1)
    Case listaZona
      If EventType()=#PB_EventType_LeftDoubleClick: AccionZona(0): Else: DetalleSeleccionZona(): EndIf
  EndSelect
EndProcedure
