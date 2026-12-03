Global destinoCreacion.s,modoCreacion.i,formatoCreacion.s
Procedure.i ElegirModoCreacion()
  Protected ventana.i,combo.i,aceptar.i,cancelar.i,event.i,resultado.i=-1,seguir.i=1
  ventana=OpenWindow(#PB_Any,0,0,690,245,"Crear salida para Linux x64",#PB_Window_SystemMenu|#PB_Window_ScreenCentered,WindowID(0))
  If Not ventana: ProcedureReturn -1: EndIf
  TextGadget(#PB_Any,16,16,658,44,"Elige lo que quieres guardar. Se compilara el archivo .pb seleccionado y se descargara su ejecutable verificado.")
  combo=ComboBoxGadget(#PB_Any,16,70,658,30)
  AddGadgetItem(combo,-1,"Un solo .sh con el ejecutable integrado")
  AddGadgetItem(combo,-1,"Biblioteca compartida Linux .so")
  AddGadgetItem(combo,-1,"Ejecutable .elf y lanzador .sh, juntos (opcion avanzada)")
  AddGadgetItem(combo,-1,"Solo ejecutable Linux .elf")
  SetGadgetState(combo,0)
  TextGadget(#PB_Any,16,114,658,56,"El .sh integrado contiene el binario; conserva las bibliotecas Linux necesarias. Los recursos externos (imagenes, datos, etc.) se suministran aparte, junto al .sh.")
  aceptar=ButtonGadget(#PB_Any,386,191,140,32,"Continuar…")
  cancelar=ButtonGadget(#PB_Any,536,191,138,32,"Cancelar")
  DisableWindow(0,1)
  Repeat
    event=WaitWindowEvent()
    If EventWindow()=ventana
      If event=#PB_Event_CloseWindow: seguir=0: EndIf
      If event=#PB_Event_Gadget
        If EventGadget()=cancelar: seguir=0: EndIf
        If EventGadget()=aceptar
          Select GetGadgetState(combo)
            Case 0: resultado=SalidasLinux::#Integrado
            Case 1: resultado=3
            Case 2: resultado=SalidasLinux::#Pareja
            Case 3: resultado=SalidasLinux::#Binario
          EndSelect
          seguir=0
        EndIf
      EndIf
    EndIf
  Until Not seguir
  CloseWindow(ventana): DisableWindow(0,0): SetActiveWindow(0)
  ProcedureReturn resultado
EndProcedure
Procedure.i ElegirDestinoCreacion(formato.s,nombre.s)
  Protected extension.s="elf",filtro.s,destino.s,modo.i=SalidasLinux::#Binario
  modo=ElegirModoCreacion(): If modo<0: ProcedureReturn #False: EndIf
  formatoCreacion=formato
  If modo=3
    extension="so": formatoCreacion="so": modo=SalidasLinux::#Binario
  Else
    If formato="so": formatoCreacion="consola": EndIf
    If modo=SalidasLinux::#Integrado: extension="sh": EndIf
  EndIf
  filtro="Salida Linux ."+extension+"|*."+extension
  destino=SaveFileRequester("Guardar salida Linux en Windows",GetHomeDirectory()+GetFilePart(nombre,#PB_FileSystem_NoExtension)+"."+extension,filtro,0)
  If destino="": ProcedureReturn #False: EndIf
  If GetExtensionPart(destino)="": destino+"."+extension: EndIf
  If LCase(GetExtensionPart(destino))<>extension: MessageRequester("Extension","Elige un archivo ."+extension+" para esta salida."): ProcedureReturn #False: EndIf
  If FileSize(destino)<>-1: MessageRequester("Destino","El archivo ya existe. Elige otro nombre para conservarlo."): ProcedureReturn #False: EndIf
  If modo=SalidasLinux::#Pareja And FileSize(RutaLanzador(destino))<>-1: MessageRequester("Destino","Ya existe el lanzador .sh. Elige otro nombre."): ProcedureReturn #False: EndIf
  destinoCreacion=destino: modoCreacion=modo: ProcedureReturn #True
EndProcedure
Procedure CrearSalida()
  Protected ruta.s=GetGadgetText(#Ruta),formato.s=FormatoInterno(GetGadgetState(#Formato))
  If hilo Or Not vistaConfirmada Or origenVista<>"proyecto" Or LCase(GetExtensionPart(ruta))<>"pb": ProcedureReturn: EndIf
  If sesionVisor<>"": MessageRequester("Prueba en curso","Deten la prueba actual antes de crear otra salida."): ProcedureReturn: EndIf
  If EditorModificado(): MessageRequester("Cambios pendientes","Guarda el archivo del editor antes de crear la salida."): ProcedureReturn: EndIf
  If Not ElegirDestinoCreacion(formato,ruta): ProcedureReturn: EndIf
  creacionPendiente=1: soloSintaxis=0: Iniciar("compilar")
  If Not hilo: creacionPendiente=0: EndIf
EndProcedure
Procedure RegistrarSalida(r.i)
  salidaProyecto=tarea\proyecto: salidaRuta=Protocolo::Cadena(r,"ruta"): salidaFormato=tarea\formato
  salidaNombre=GetFilePart(tarea\ruta,#PB_FileSystem_NoExtension)+"."+GetExtensionPart(salidaRuta)
  salidaConexion=IdentidadConexion()
EndProcedure
Procedure.i SalidaDisponible()
  ProcedureReturn Bool(salidaProyecto<>"" And salidaConexion=IdentidadConexion() And RutaArtefactoValida(salidaRuta))
EndProcedure
Procedure ExportarSalidaDisponible()
  If hilo Or Not SalidaDisponible(): ProcedureReturn: EndIf
  If Not ElegirDestinoCreacion(salidaFormato,salidaNombre): ProcedureReturn: EndIf
  If formatoCreacion<>salidaFormato
    MessageRequester("Recompilacion necesaria","Para cambiar entre programa y biblioteca selecciona el .pb y usa Crear salida."): ProcedureReturn
  EndIf
  Flujo::Iniciar(@flujoActual,Flujo::#Exportacion,salidaProyecto,salidaNombre,salidaFormato)
  flujoActual\estado=Flujo::#Descargando: flujoActual\resumen="GUARDANDO LA SALIDA ELEGIDA"
  Iniciar("descargar_salida")
EndProcedure
Procedure.i FinalizarCreacion(correcto.i)
  Protected archivos.s=destinoCreacion,ok.i=correcto,intermedio.s=tarea\local
  If ok
    Select modoCreacion
      Case SalidasLinux::#Pareja
        ok=SalidasLinux::CrearLanzador(intermedio,RutaLanzador(destinoCreacion))
        archivos+Chr(10)+RutaLanzador(destinoCreacion)
      Case SalidasLinux::#Integrado
        ok=SalidasLinux::CrearIntegrado(intermedio,destinoCreacion)
        DeleteFile(intermedio)
    EndSelect
  EndIf
  creacionPendiente=0
  If ok
    Flujo::Guardado(@flujoActual,archivos)
    If modoCreacion<>SalidasLinux::#Binario: flujoActual\detalle="Salida guardada. En Linux ejecuta el .sh con sh. El lanzador verifica el binario y prepara el permiso de ejecucion.": EndIf
  Else
    If correcto And modoCreacion=SalidasLinux::#Pareja
      Flujo::Fallar(@flujoActual,"El ejecutable se ha guardado en "+intermedio+", pero no se pudo crear el lanzador .sh.")
    Else
      Flujo::Fallar(@flujoActual,"No se pudo completar la salida solicitada. "+tarea\errorTransporte)
    EndIf
  EndIf
  estadoExportacion=flujoActual\detalle: MostrarFlujo(): ProcedureReturn ok
EndProcedure

Procedure ProbarCodigo()
  If hilo Or sesionVisor<>"": ProcedureReturn: EndIf
  If EditorModificado(): MessageRequester("Cambios pendientes","Guarda el archivo del editor antes de probar."): ProcedureReturn: EndIf
  If ventanaVisor: CerrarVisorLocal(): EndIf
  soloSintaxis=0: creacionPendiente=0: Iniciar("probar")
EndProcedure
