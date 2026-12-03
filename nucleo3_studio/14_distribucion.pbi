; Presentación GUI. El núcleo y la CLI no incluyen este archivo.
Global distribuyendo.i, ultimoAnchoVentana.i, ultimoAltoVentana.i, ultimoEstadoVentana.i = -1
Procedure Disponer()
  Protected ancho.i=WindowWidth(0), alto.i=WindowHeight(0), w.i,h.i,mitad.i,base.i
  If ancho<100 Or alto<100 Or distribuyendo Or GetWindowState(0)=#PB_Window_Minimize : ProcedureReturn : EndIf
  distribuyendo=#True
  ResizeGadget(#Titulo,16,8,ancho-485,30) : ResizeGadget(#Subtitulo,16,39,ancho-485,22)
  ResizeGadget(#EstadoConexion,ancho-290,12,274,24) : ResizeGadget(#Ajustes,ancho-176,37,160,29)
  ResizeGadget(#Ampliar,ancho-290,37,106,29)
  ResizeGadget(#ZonaGeneral,ancho-454,37,156,29)
  If GetWindowState(0)=#PB_Window_Maximize : SetGadgetText(#Ampliar,"Restaurar") : Else : SetGadgetText(#Ampliar,"Maximizar") : EndIf
  ResizeGadget(#PanelEstado,16,69,ancho-32,40) : PanelEstado::Dibujar(#PanelEstado,@panel,fuentePanel)
  ResizeGadget(#Pestanas,12,117,ancho-24,alto-153)
  ; CONTRATO C52: los controles esenciales permanecen visibles al redimensionar; los tamaños mínimos evitan solapamientos.
  w=GetGadgetAttribute(#Pestanas,#PB_Panel_ItemWidth) : h=GetGadgetAttribute(#Pestanas,#PB_Panel_ItemHeight)
  If w<=0 : w=GadgetWidth(#Pestanas)-12 : EndIf
  If h<=0 : h=GadgetHeight(#Pestanas)-40 : EndIf
  mitad=(w-36)/2 : base=h-174
  ResizeGadget(#EtiquetaProyecto,12,15,62,24) : ResizeGadget(#Proyecto,78,10,w-552,29)
  ResizeGadget(#Crear,w-465,10,134,29) : ResizeGadget(#Proyectos,w-323,10,101,29) : ResizeGadget(#Listar,w-214,10,94,29) : ResizeGadget(#Resultados,w-112,10,100,29)
  ResizeGadget(#LocalTitulo,12,52,mitad,22) : ResizeGadget(#RemotoTitulo,24+mitad,52,mitad,22)
  ResizeGadget(#LocalRuta,12,77,mitad-95,29) : ResizeGadget(#LocalElegir,12+mitad-87,77,87,29)
  ResizeGadget(#RemotoPadre,24+mitad,77,78,29) : ResizeGadget(#NuevaCarpeta,108+mitad,77,110,29) : ResizeGadget(#RemotoRuta,224+mitad,77,mitad-200,29)
  ResizeGadget(#LocalLista,12,114,mitad,base-114) : ResizeGadget(#Lista,24+mitad,114,mitad,base-114)
  SetGadgetItemAttribute(#Lista,0,#PB_ListIcon_ColumnWidth,mitad-153,0)
  ResizeGadget(#SubirLocal,12,base+6,150,30) : ResizeGadget(#Subir,170,base+6,125,30)
  ResizeGadget(#Descargar,24+mitad,base+6,142,30) : ResizeGadget(#Buscar,174+mitad,base+6,mitad-232,30) : ResizeGadget(#BuscarSiguiente,w-86,base+6,74,30)
  ResizeGadget(#EditarRemoto,24+mitad,base+40,90,28)
  ResizeGadget(#RenombrarRemoto,120+mitad,base+40,90,28)
  ResizeGadget(#EliminarRemoto,216+mitad,base+40,80,28)
  ResizeGadget(#VisorRemoto,302+mitad,base+40,mitad-278,28)
  ResizeGadget(#AyudaVista,12,base+73,w-24,23)
  ResizeGadget(#EtiquetaRuta,12,base+102,65,25) : ResizeGadget(#Ruta,80,base+98,w-92,28)
  ResizeGadget(#EtiquetaMotor,12,base+135,60,24) : ResizeGadget(#Motor,72,base+131,65,29)
  ResizeGadget(#EtiquetaFormato,145,base+135,53,24) : ResizeGadget(#Formato,201,base+131,175,29)
  ResizeGadget(#Hilos,382,base+131,64,29) : ResizeGadget(#Optimizar,452,base+131,80,29)
  ResizeGadget(#RevisarSintaxis,w-436,base+128,132,33)
  ResizeGadget(#Compilar,w-296,base+128,140,33) : ResizeGadget(#Ejecutar,w-148,base+128,132,33)
  ; El pie de la pestaña queda separado de la barra de estado global.
  ResizeGadget(#EtiquetaIp,18,24,120,23) : ResizeGadget(#Ip,142,20,190,29)
  ResizeGadget(#EtiquetaPuerto,350,24,60,23) : ResizeGadget(#Puerto,414,20,65,29)
  ResizeGadget(#Estado,497,20,180,29)
  ResizeGadget(#EtiquetaClave,18,72,120,23) : ResizeGadget(#Clave,142,68,w-258,29) : ResizeGadget(#ElegirClave,w-106,68,88,29)
  ResizeGadget(#EtiquetaHosts,18,120,120,23) : ResizeGadget(#Hosts,142,116,w-258,29) : ResizeGadget(#ElegirHosts,w-106,116,88,29)
  ResizeGadget(#AbrirPerfil,142,165,150,32) : ResizeGadget(#GuardarPerfil,304,165,150,32)
  ResizeGadget(#AyudaConexion,18,220,w-36,110)
  ResizeGadget(#SDKResumen,18,23,w-36,30) : ResizeGadget(#SDKEstado,18,65,220,34) : ResizeGadget(#SDKActualizar,250,65,235,34)
  ResizeGadget(#SDKRevertir,18,112,220,34) : ResizeGadget(#SDKWeb,250,112,235,34) : ResizeGadget(#AyudaSDK,18,172,w-36,120)
  ResizeGadget(#EtiquetaRegistro,12,16,w-290,26) : ResizeGadget(#CopiarRegistro,w-262,10,120,32) : ResizeGadget(#LimpiarRegistro,w-134,10,122,32)
  ResizeGadget(#Registro,12,50,w-24,h-64)
  ResizeGadget(#ConsolaResumen,12,12,w-24,28)
  ResizeGadget(#ConsolaDetalle,12,44,w-24,48)
  ResizeGadget(#ConsolaTexto,12,98,w-24,h-252)
  ResizeGadget(#DetallesCompilador,12,h-151,420,23)
  ResizeGadget(#ConsolaAviso,440,h-151,w-452,23)
  ResizeGadget(#ConsolaArtefacto,12,h-128,w-24,22)
  ResizeGadget(#ConsolaExportacion,12,h-106,w-24,22)
  ResizeGadget(#ConsolaDescargar,12,h-82,185,30)
  ResizeGadget(#ConsolaPaquete,205,h-82,210,30)
  ResizeGadget(#ConsolaVolver,12,h-47,160,32)
  ResizeGadget(#ConsolaCopiar,180,h-47,120,32)
  ResizeGadget(#ConsolaGuardar,308,h-47,140,32)
  ResizeGadget(#ConsolaLanzador,456,h-47,185,32)
  ResizeGadget(#Actividad,16,alto-28,ancho-245,24) : ResizeGadget(#Progreso,ancho-216,alto-27,200,18)
  ultimoAnchoVentana=ancho : ultimoAltoVentana=alto : ultimoEstadoVentana=GetWindowState(0)
  distribuyendo=#False
EndProcedure


Procedure AlRedimensionar()
  ; CONTRATO C116: el reajuste de la ventana usa el evento nativo de tamano en tiempo real, despues de crear los controles; no toca el transporte ni la seleccion.
  Disponer()
EndProcedure

Procedure RevisarDistribucion()
  ; Algunas transiciones del gestor de ventanas no emiten SizeWindow o lo hacen antes del cambio efectivo.
  ; Este respaldo solo recalcula cuando cambia la geometría o el estado real.
  If GetWindowState(0)=#PB_Window_Minimize : ProcedureReturn : EndIf
  If WindowWidth(0)<>ultimoAnchoVentana Or WindowHeight(0)<>ultimoAltoVentana Or GetWindowState(0)<>ultimoEstadoVentana
    Disponer()
  EndIf
EndProcedure

Procedure AlternarMaximo()
  If GetWindowState(0)=#PB_Window_Maximize
    SetWindowState(0,#PB_Window_Normal)
  Else
    SetWindowState(0,#PB_Window_Maximize)
  EndIf
  Disponer()
EndProcedure
