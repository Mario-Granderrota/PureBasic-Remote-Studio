EnableExplicit
UseSHA2Fingerprint()
XIncludeFile "12_nucleo.pbi"
XIncludeFile "13_panel_estado.pbi"
UseModule Modelo
XIncludeFile "22_flujo.pbi"

#EventoAvanceSDK = #PB_Event_FirstCustomValue + 1
Enumeration
  #Ip
  #Puerto
  #Clave
  #Hosts
  #ElegirClave
  #ElegirHosts
  #Proyecto
  #Crear
  #Proyectos
  #Listar
  #Resultados
  #Lista
  #Ruta
  #Motor
  #Formato
  #Hilos
  #Optimizar
  #Subir
  #Descargar
  #Compilar
  #Ejecutar
  #Estado
  #Registro
  #Actividad
  #SDKEstado
  #SDKActualizar
  #SDKRevertir
  #SDKWeb
  #SDKResumen
  #Titulo
  #Subtitulo
  #EstadoConexion
  #EtiquetaIp
  #EtiquetaPuerto
  #EtiquetaClave
  #EtiquetaHosts
  #EtiquetaProyecto
  #Vista
  #EtiquetaRuta
  #AyudaVista
  #EtiquetaMotor
  #EtiquetaFormato
  #EtiquetaRegistro
  #CopiarRegistro
  #LimpiarRegistro
  #Progreso
  #Ajustes
  #GuardarPerfil
  #AbrirPerfil
  #PanelEstado
  #Buscar
  #BuscarSiguiente
  #Pestanas
  #LocalLista
  #LocalRuta
  #LocalElegir
  #LocalTitulo
  #RemotoTitulo
  #SubirLocal
  #RemotoPadre
  #RemotoRuta
  #AyudaConexion
  #AyudaSDK
  #Ampliar
  #NuevaCarpeta
  #ConsolaResumen
  #ConsolaDetalle
  #ConsolaTexto
  #ConsolaCopiar
  #ConsolaGuardar
  #ConsolaVolver
  #ConsolaLanzador
  #ConsolaAviso
  #ConsolaDescargar
  #ConsolaPaquete
  #ConsolaArtefacto
  #ConsolaExportacion
  #EditarRemoto
  #RenombrarRemoto
  #EliminarRemoto
  #VisorRemoto
  #ZonaGeneral
  #RevisarSintaxis
  #DetallesCompilador
EndEnumeration
#TabExplorador = 0
#TabConexion = 1
#TabSDK = 2
#TabActividad = 3
#TabConsola = 4
Structure EntradaRemota
  ruta.s
  tipo.s
  tam.q
EndStructure
Global NewList entradasRemotas.EntradaRemota()
Global carpetaRemota.s, vistaConfirmada.i, iconoCarpeta.i, iconoArchivo.i, admiteCarpetas.i, sdkFijo.i

Global panel.PanelEstado::Contexto, fuentePanel.i
Global tarea.Solicitud, hilo.i, origenVista.s = "proyectos"
Global sdkActivo.s, sdkAnterior.s, sdkVersion.s, sdkEdicion.s
Global refresco.s, rutaPendiente.s
Global proyectoVista.s, inicioTrabajo.i, historial.s, nombreTrabajo.s, ajustesAbiertos.i = #True, ultimoSegundo.i, avanceSDK.i = -1
Global ultimoProyectoResultado.s, ultimaRutaResultado.s, ultimoNombreResultado.s
Global pruebaPendiente.s,formatoPrueba.s,proyectoPrueba.s,rutaPrueba.s
Global archivosPorSubir.s,proyectoPorSubir.s
Global gestionOperacion.s,gestionProyecto.s,gestionRuta.s,gestionAmbito.s,gestionRevision.s,gestionNuevo.s
Global menuRevision.i
Global soloSintaxis.i,creacionPendiente.i,flujoActual.Flujo::Contexto
Global textoConsola.s, lanzadorPendiente.s, estadoExportacion.s
Declare Disponer()
Declare ActualizarControles()
Declare RestablecerVista()
Declare RestablecerConexion()
Declare Anotar(mensaje.s)
Declare.s NombreOperacion(op.s)
Declare.s FormatoInterno(indice.i)
Declare Iniciar(op.s, local.s = "", corregir.i = 0)
Declare DibujarListado()
Declare.s RutaFila(indice.i)
Declare MostrarPestana(indice.i)
Declare MostrarFlujo()
Declare.s CarpetaPadre(ruta.s)
XIncludeFile "15_consola.pbi"
XIncludeFile "16_exportacion.pbi"
XIncludeFile "18_editor.pbi"
XIncludeFile "19_visor.pbi"
XIncludeFile "20_zona.pbi"
XIncludeFile "24_creacion.pbi"
Procedure MostrarPestana(indice.i)
  SetGadgetState(#Pestanas,indice)
  ajustesAbiertos=Bool(indice=#TabConexion)
  Disponer()
EndProcedure
Procedure.s RutaLocal(indice.i)
  Protected directorio.s=GetGadgetText(#LocalLista), nombre.s
  If indice<0 Or indice>=CountGadgetItems(#LocalLista) Or directorio="" : ProcedureReturn "" : EndIf
  If Not (GetGadgetItemState(#LocalLista,indice) & (#PB_Explorer_File|#PB_Explorer_Directory)) : ProcedureReturn "" : EndIf
  nombre=GetGadgetItemText(#LocalLista,indice)
  If nombre="" Or nombre="." Or nombre=".." : ProcedureReturn "" : EndIf
  If Right(directorio,1)<>"/" And Right(directorio,1)<>Chr(92)
    CompilerIf #PB_Compiler_OS=#PB_OS_Windows
      directorio+Chr(92)
    CompilerElse
      directorio+"/"
    CompilerEndIf
  EndIf
  If FileSize(directorio+nombre)=-1 : ProcedureReturn "" : EndIf
  ProcedureReturn directorio+nombre
EndProcedure
Procedure ArrastreLocal()
  Protected fichero.s,ruta.s
  If hilo: ProcedureReturn: EndIf
  ExamineDraggedItems()
  While NextDraggedItem()
    ruta=RutaLocal(DraggedItemIndex())
    If ruta<>""
      If fichero<>"": fichero+Chr(10): EndIf
      fichero+ruta
    EndIf
  Wend
  If fichero<>"": DragFiles(fichero,#PB_Drag_Copy): EndIf
EndProcedure
Procedure.s CarpetaPadre(ruta.s)
  Protected i.i=Len(ruta)
  While i>0 And Mid(ruta,i,1)<>"/" : i-1 : Wend
  If i>0 : ProcedureReturn Left(ruta,i-1) : EndIf
  ProcedureReturn ""
EndProcedure
Procedure PrepararIconos()
  iconoCarpeta=CreateImage(#PB_Any,16,16,32,#PB_Image_Transparent)
  If iconoCarpeta And StartDrawing(ImageOutput(iconoCarpeta))
    DrawingMode(#PB_2DDrawing_AlphaBlend)
    Box(1,3,7,3,RGBA(203,149,42,255)) : RoundBox(1,5,14,9,2,2,RGBA(235,185,69,255))
    StopDrawing()
  EndIf
  iconoArchivo=CreateImage(#PB_Any,16,16,32,#PB_Image_Transparent)
  If iconoArchivo And StartDrawing(ImageOutput(iconoArchivo))
    DrawingMode(#PB_2DDrawing_AlphaBlend)
    RoundBox(3,1,11,14,2,2,RGBA(109,145,176,255)) : Box(4,2,9,12,RGBA(235,244,251,255))
    Box(6,5,5,1,RGBA(100,134,160,255)) : Box(6,8,5,1,RGBA(100,134,160,255)) : Box(6,11,4,1,RGBA(100,134,160,255))
    StopDrawing()
  EndIf
EndProcedure
Procedure DibujarListado()
  Protected prefijo.s, fila.s, icono.i, existe.i, pase.i, nombre.s
  ClearGadgetItems(#Lista) : SetGadgetText(#Ruta,"")
  If carpetaRemota<>""
    ForEach entradasRemotas()
      If entradasRemotas()\ruta=carpetaRemota And entradasRemotas()\tipo="carpeta" : existe=#True : Break : EndIf
    Next
    If Not existe : carpetaRemota="" : EndIf
  EndIf
  If carpetaRemota<>"" : prefijo=carpetaRemota+"/" : EndIf
  ; CONTRATO C113: navegar solo por el listado remoto validado; mantener rutas completas y descartar selecciones anteriores.
  For pase=0 To 1
    ForEach entradasRemotas()
      If Bool(entradasRemotas()\tipo="archivo")<>pase : Continue : EndIf
      If origenVista<>"proyecto" Or (Left(entradasRemotas()\ruta,Len(prefijo))=prefijo And Not FindString(Mid(entradasRemotas()\ruta,Len(prefijo)+1),"/"))
        icono=0
        If entradasRemotas()\tipo="carpeta"
          If iconoCarpeta : icono=ImageID(iconoCarpeta) : EndIf
        Else
          If iconoArchivo : icono=ImageID(iconoArchivo) : EndIf
        EndIf
        nombre=entradasRemotas()\ruta
        If origenVista="proyecto" : nombre=Mid(nombre,Len(prefijo)+1) : EndIf
        fila=nombre+#LF$+entradasRemotas()\tipo+#LF$+Str(entradasRemotas()\tam)
        AddGadgetItem(#Lista,-1,fila,icono)
      EndIf
    Next
  Next
  If origenVista="proyectos"
    SetGadgetText(#RemotoRuta,"/proyectos/")
  ElseIf origenVista="resultado"
    SetGadgetText(#RemotoRuta,"/resultados/"+proyectoVista+"/")
  Else
    SetGadgetText(#RemotoRuta,"/proyectos/"+proyectoVista+"/"+carpetaRemota)
  EndIf
EndProcedure
Procedure SubirDesdeExplorador(fichero.s,destino.s="")
  If hilo Or fichero="": ProcedureReturn: EndIf
  If Not vistaConfirmada Or origenVista<>"proyecto" Or proyectoVista<>Trim(GetGadgetText(#Proyecto))
    MessageRequester("Destino remoto","Abre un proyecto y pulsa Fuentes antes de arrastrar archivos o carpetas al VPS."): ProcedureReturn
  EndIf
  If destino="": destino=carpetaRemota: EndIf
  SetGadgetText(#Ruta,destino)
  Iniciar("subir_arbol",fichero)
EndProcedure
Procedure SoltarEnListado(ficheros.s)
  Protected fila.i=GetGadgetState(#Lista),destino.s
  CompilerIf #PB_Compiler_OS=#PB_OS_Windows
    Structure PuntoSoltar
      x.l: y.l: banderas.l: fila.l: subfila.l: grupo.l
    EndStructure
    Protected punto.PuntoSoltar,objetivo.i
    punto\x=EventDropX(): punto\y=EventDropY()
    objetivo=SendMessage_(GadgetID(#Lista),$1012,0,@punto)
    fila=objetivo
  CompilerEndIf
  If Not vistaConfirmada Or ficheros="": ProcedureReturn: EndIf
  If origenVista="proyectos"
    If fila<0: MessageRequester("Destino","Suelta la carpeta sobre un proyecto o abre primero el proyecto."): ProcedureReturn: EndIf
    archivosPorSubir=ficheros: proyectoPorSubir=RutaFila(fila)
    SetGadgetText(#Proyecto,proyectoPorSubir): Iniciar("listar")
  ElseIf origenVista="proyecto"
    destino=carpetaRemota
    If fila>=0 And GetGadgetItemText(#Lista,fila,1)="carpeta": destino=RutaFila(fila): EndIf
    SubirDesdeExplorador(ficheros,destino)
  EndIf
EndProcedure
Procedure PrepararGestion(operacion.s)
  Protected fila.i=GetGadgetState(#Lista)
  If hilo Or Not vistaConfirmada Or fila<0: ProcedureReturn: EndIf
  gestionOperacion=operacion: gestionNuevo="": gestionRevision=""
  gestionProyecto=proyectoVista: gestionRuta=RutaFila(fila)
  Select origenVista
    Case "proyectos": gestionProyecto=gestionRuta: gestionRuta="": gestionAmbito="proyecto"
    Case "proyecto": gestionAmbito="fuente"
    Case "resultado": gestionAmbito="resultado"
  EndSelect
  If ventanaVisor Or ventanaEditor
    MessageRequester("Gestion remota","Cierra el editor y el visor antes de borrar o renombrar elementos."): ProcedureReturn
  EndIf
  If operacion="renombrar"
    gestionNuevo=InputRequester("Cambiar nombre","Nuevo nombre, sin carpetas:",GetFilePart(RutaFila(fila)))
    If Not Lotes::NombreValido(gestionNuevo): MessageRequester("Nombre","Nombre no portable o vacio."): ProcedureReturn: EndIf
    If origenVista="resultado": MessageRequester("Resultado","Los binarios se identifican por SHA-256. Descargalos con el nombre que prefieras; el nombre remoto debe conservarse."): ProcedureReturn: EndIf
  EndIf
  Iniciar("revision")
EndProcedure
; El nombre visible es local a la carpeta; todas las peticiones conservan la ruta completa.
Procedure.s RutaFila(indice.i)
  If indice<0 Or indice>=CountGadgetItems(#Lista) : ProcedureReturn "" : EndIf
  Protected nombre.s=GetGadgetItemText(#Lista,indice,0)
  If origenVista="proyecto" And carpetaRemota<>"" : ProcedureReturn carpetaRemota+"/"+nombre : EndIf
  ProcedureReturn nombre
EndProcedure
Procedure NavegarPadre()
  If hilo Or Not vistaConfirmada: ProcedureReturn: EndIf
  If origenVista="proyectos": AbrirZona(): ProcedureReturn: EndIf
  If carpetaRemota<>"" And origenVista="proyecto"
    carpetaRemota=CarpetaPadre(carpetaRemota) : DibujarListado()
  Else
    Iniciar("proyectos")
  EndIf
EndProcedure
Procedure SeleccionarFila(indice.i)
  If indice<0 Or indice>=CountGadgetItems(#Lista) : SetGadgetText(#Ruta,"") : ProcedureReturn : EndIf
  If origenVista="proyectos"
    SetGadgetText(#Proyecto,GetGadgetItemText(#Lista,indice,0))
  ElseIf GetGadgetItemText(#Lista,indice,1)="archivo"
    SetGadgetText(#Ruta,RutaFila(indice))
  Else : SetGadgetText(#Ruta,"") : EndIf
EndProcedure
Procedure.i BuscarFila(texto.s)
  ; CONTRATO C104: la busqueda es local y no muta archivos ni modifica el orden del listado confirmado.
  Protected total.i=CountGadgetItems(#Lista), inicio.i=GetGadgetState(#Lista), i.i, fila.i
  texto=LCase(Trim(texto))
  If texto="" Or total=0 : ProcedureReturn #False : EndIf
  For i=1 To total
    fila=(inicio+i)%total
    If FindString(LCase(RutaFila(fila)),texto)
      SetGadgetState(#Lista,fila) : SeleccionarFila(fila) : ProcedureReturn #True
    EndIf
  Next
  ProcedureReturn #False
EndProcedure
Procedure GestionarPerfil(guardar.i)
  Protected ruta.s, j.i, r.i, miembro.i, ip.s, clave.s, hosts.s, puerto.i, temporal.s, correcto.i, base.s, error.s, perfil.Solicitud
  ; CONTRATO C60: el perfil compartido solo contiene parámetros y rutas locales; nunca copia claves, tokens ni autoriza un host por sí mismo.
  If guardar
    ip=Trim(GetGadgetText(#Ip)) : puerto=Val(GetGadgetText(#Puerto))
    clave=Conexion::Resolver(Conexion::Directorio(ProgramFilename()),GetGadgetText(#Clave)) : hosts=Conexion::Resolver(Conexion::Directorio(ProgramFilename()),GetGadgetText(#Hosts))
    If Not Conexion::IPValida(ip) Or puerto<1 Or puerto>65535 Or Not Conexion::RutasSSHValidas(clave,hosts)
      MessageRequester("Perfil de conexión","Completa los datos de conexión y selecciona los archivos SSH antes de guardar.") : ProcedureReturn
    EndIf
    ruta=SaveFileRequester("Guardar perfil para el cliente y la automatización",Conexion::Directorio(ProgramFilename())+"conexion.json","JSON|*.json",0)
    If ruta="" : ProcedureReturn : EndIf
    If LCase(GetExtensionPart(ruta))<>"json" : ruta+".json" : EndIf
    If FileSize(ruta)<>-1 : MessageRequester("Perfil","Elige un archivo nuevo; no se sobrescriben perfiles.") : ProcedureReturn : EndIf
    ruta=Perfil::RutaAbsoluta(ruta) : If ruta="" : ProcedureReturn : EndIf
    base=Conexion::Directorio(ruta)
    j=CreateJSON(#PB_Any)
    If Not j : MessageRequester("Perfil","Sin memoria") : ProcedureReturn : EndIf
    r=SetJSONObject(JSONValue(j))
    Protocolo::Agregar(r,"ip",ip) : SetJSONInteger(AddJSONMember(r,"puerto"),puerto) : Protocolo::Agregar(r,"clave",Conexion::Relativa(base,clave)) : Protocolo::Agregar(r,"hosts",Conexion::Relativa(base,hosts))
    temporal=ruta+".pbremote-"+Str(Random(2147483647))+".tmp"
    If FileSize(temporal)=-1
      If SaveJSON(j,temporal,#PB_JSON_PrettyPrint)
        correcto=Archivos::PublicarDescarga(temporal,ruta)
      EndIf
      If Not correcto : DeleteFile(temporal) : EndIf
    EndIf
    FreeJSON(j)
    If correcto : Anotar("Perfil guardado para GUI y pbremote-cli: "+ruta) : Else : MessageRequester("Perfil","No se pudo guardar el perfil") : EndIf
  Else
    ruta=OpenFileRequester("Abrir perfil de conexión",Conexion::Directorio(ProgramFilename())+"conexion.json","JSON|*.json",0)
    If ruta="" : ProcedureReturn : EndIf
    error=Perfil::Leer(ruta,@perfil)
    If error<>"" : MessageRequester("Perfil",error) : ProcedureReturn : EndIf
    ip=perfil\ip : puerto=perfil\puerto : clave=perfil\clave : hosts=perfil\hosts
    If MessageRequester("Revisar perfil","VPS: "+ip+":"+Str(puerto)+#LF$+"Clave: "+clave+#LF$+"Identidad SSH: "+hosts+#LF$+"¿Cargar estos parámetros? La identidad se verificará al conectar.",#PB_MessageRequester_YesNo)<>#PB_MessageRequester_Yes : ProcedureReturn : EndIf
    SetGadgetText(#Ip,ip) : SetGadgetText(#Puerto,Str(puerto)) : SetGadgetText(#Clave,clave) : SetGadgetText(#Hosts,hosts)
    RestablecerConexion() : Anotar("Perfil cargado; comprueba la conexión.")
  EndIf
EndProcedure
Procedure NotificarAvance(valor.i)
  PostEvent(#EventoAvanceSDK,0,0,0,valor)
EndProcedure
Procedure HiloTrabajo(*s.Solicitud)
  Servicio::Trabajar(*s)
EndProcedure
Procedure Iniciar(op.s, local.s = "", corregir.i = 0)
  If hilo : ProcedureReturn : EndIf
  If op="probar" Or op="compilar"
    If sesionVisor<>"": MessageRequester("Prueba en curso","Deten o cierra la prueba actual antes de iniciar otra accion de codigo."): ProcedureReturn: EndIf
    If ventanaVisor: CerrarVisorLocal(): EndIf
    salidaConexion=""
  EndIf
  If op="subir" Or op="probar" Or op="compilar" Or op="descargar" Or op="ejecutar" Or op="mkdir" Or op="subir_arbol" Or op="leer_texto"
    If Not vistaConfirmada Or proyectoVista<>Trim(GetGadgetText(#Proyecto)) Or origenVista="proyectos"
      MessageRequester("Seleccionar proyecto","Actualiza las fuentes o resultados del proyecto antes de realizar esta operación.") : ProcedureReturn
    EndIf
    If ((op="subir" Or op="probar" Or op="compilar" Or op="mkdir" Or op="subir_arbol" Or op="leer_texto") And origenVista<>"proyecto") Or (op="ejecutar" And origenVista<>"resultado") : ProcedureReturn : EndIf
  EndIf
  tarea\ip = Trim(GetGadgetText(#Ip))
  tarea\puerto = Val(GetGadgetText(#Puerto))
  tarea\clave = Conexion::Resolver(Conexion::Directorio(ProgramFilename()),GetGadgetText(#Clave))
  tarea\hosts = Conexion::Resolver(Conexion::Directorio(ProgramFilename()),GetGadgetText(#Hosts))
  If op="subir_arbol" And local="": local=archivosPorSubir: archivosPorSubir="": EndIf
  tarea\op = op
  ; Las nuevas subidas no reemplazan; el editor envia la huella descargada como precondicion.
  tarea\anterior = "": tarea\huellaLocal=""
  tarea\avance = @NotificarAvance()
  tarea\activo = sdkActivo
  tarea\corregir = corregir
  tarea\proyecto = Trim(GetGadgetText(#Proyecto))
  tarea\ruta = Trim(GetGadgetText(#Ruta))
  tarea\local = local
  tarea\origen = origenVista
  tarea\motor = LCase(GetGadgetText(#Motor))
  tarea\formato = FormatoInterno(GetGadgetState(#Formato))
  tarea\hilos = GetGadgetState(#Hilos)
  tarea\optimizar = GetGadgetState(#Optimizar)
  If op="compilar" And creacionPendiente: tarea\formato=formatoCreacion: EndIf
  If op="compilar" And soloSintaxis: tarea\formato="check": EndIf
  If Left(op,5)="zona_"
    tarea\proyecto="": tarea\ruta=zonaArchivo: tarea\version="": tarea\desplazamiento=0: tarea\cantidad=262144
    If op="zona_listar": tarea\ruta=zonaRuta: tarea\version=zonaVersion: tarea\desplazamiento=zonaDesde: EndIf
  EndIf
  If op="descargar_salida"
    If Not SalidaDisponible(): MessageRequester("Salida","La salida ya no corresponde a esta conexion."): ProcedureReturn: EndIf
    tarea\proyecto=salidaProyecto: tarea\ruta=salidaRuta: tarea\origen="resultado": tarea\local=destinoCreacion
    If modoCreacion=SalidasLinux::#Integrado: tarea\local=destinoCreacion+".pbremote-"+Str(Random(2147483647))+".elf": EndIf
  EndIf
  If op="prueba_iniciar"
    tarea\proyecto=proyectoPrueba: tarea\ruta=rutaPrueba: tarea\prueba=pruebaPendiente: tarea\formato=formatoPrueba
  EndIf
  If op="revision" Or op="borrar" Or op="renombrar"
    tarea\proyecto=gestionProyecto: tarea\ruta=gestionRuta: tarea\ambito=gestionAmbito: tarea\revision=gestionRevision: tarea\nuevo=gestionNuevo
  EndIf
  If op="guardar_texto"
    tarea\proyecto=editorProyecto: tarea\ruta=editorRuta: tarea\anterior=editorHuella
    tarea\contenido=ReplaceString(NormalizarTexto(GetGadgetText(campoEditor)),#LF$,editorSalto)
    If editorBOM: tarea\contenido=Chr($FEFF)+tarea\contenido: EndIf
  EndIf
  If op="gui_ver" Or op="gui_evento" Or op="gui_cerrar"
    tarea\proyecto=proyectoVisor: tarea\sesion=sesionVisor
    If op="gui_evento" And FirstElement(eventosVisor())
      tarea\tipo=eventosVisor()\tipo: tarea\x=eventosVisor()\x: tarea\y=eventosVisor()\y: tarea\tecla=eventosVisor()\tecla
      DeleteElement(eventosVisor())
    EndIf
  EndIf
  If op = "subir" And tarea\ruta = "" : tarea\ruta = GetFilePart(local) : EndIf
  If Not Conexion::IPValida(tarea\ip) Or tarea\puerto < 1 Or tarea\puerto > 65535 Or Not Conexion::RutasSSHValidas(tarea\clave,tarea\hosts)
    MostrarPestana(#TabConexion)
    MessageRequester("Configurar conexión","Indica la IP privada del VPS, el puerto SSH, la clave privada y el archivo known_hosts verificado.")
    ProcedureReturn
  EndIf
  If op <> "estado" And op <> "proyectos" And Left(op,4) <> "sdk_" And Left(op,5)<>"zona_" And tarea\proyecto = ""
    MessageRequester("Seleccionar proyecto","Escribe el nombre del proyecto o elígelo en Proyectos.")
    ProcedureReturn
  EndIf
  ; CONTRATO C22: el hilo de trabajo no toca gadgets y la interfaz no espera sincrónicamente a SSH.
  hilo = CreateThread(@HiloTrabajo(),@tarea)
  If hilo
    inicioTrabajo = ElapsedMilliseconds() : ultimoSegundo = -1 : avanceSDK = -1
    nombreTrabajo = NombreOperacion(op)
    SetGadgetText(#Actividad,nombreTrabajo + "…")
    SetGadgetState(#Progreso,0)
    HideGadget(#Progreso,#False)
    If op<>"sdk_actualizar" : SetGadgetState(#Progreso,#PB_ProgressBar_Unknown) : EndIf
    If EsTrabajoConsola(op)
      If op="probar": Flujo::Iniciar(@flujoActual,Flujo::#Prueba,tarea\proyecto,tarea\ruta,tarea\formato)
      ElseIf op="compilar"
        If soloSintaxis: Flujo::Iniciar(@flujoActual,Flujo::#Revision,tarea\proyecto,tarea\ruta,"check")
        ElseIf creacionPendiente: Flujo::Iniciar(@flujoActual,Flujo::#Exportacion,tarea\proyecto,tarea\ruta,tarea\formato)
        Else: Flujo::Iniciar(@flujoActual,Flujo::#Compilacion,tarea\proyecto,tarea\ruta,tarea\formato)
        EndIf
      EndIf
      ConsolaInicio()
      MostrarPestana(#TabConsola)
    EndIf
    ActualizarControles()
  Else : SetGadgetText(#Actividad,"No se pudo iniciar el trabajo") : EndIf
EndProcedure
Procedure MostrarResultado()
  Protected j.i, r.i, miembro.i, arr.i, elemento.i, i.i, mensaje.s, ruta.s, correcto.i
  refresco = ""
  If (tarea\op="gui_ver" Or tarea\op="gui_evento") And tarea\errorTransporte<>""
    Flujo::Fallar(@flujoActual,"Comunicacion con la prueba perdida: "+tarea\errorTransporte): MostrarFlujo()
    Anotar("Visor: "+tarea\errorTransporte): CerrarVisorLocal(): salirTrasVisor=#False: ProcedureReturn
  EndIf
  If tarea\respuesta = "" Or tarea\errorTransporte <> ""
    If ventanaZona And Left(tarea\op,5)="zona_": SetGadgetText(estadoZona,"No se completó: "+tarea\errorTransporte): EndIf
    If tarea\op="descargar" : FinalizarExportacion(#False) : EndIf
    If tarea\op="descargar_salida": FinalizarCreacion(#False): EndIf
    If EsTrabajoConsola(tarea\op) : ConsolaError(tarea\errorTransporte) : EndIf
    If tarea\op="guardar_texto" And ventanaEditor: SetGadgetText(estadoEditor,"Guardado no confirmado. Se conservan tus cambios; cierra y vuelve a abrir para revisar el VPS."): EndIf
    If tarea\op="gui_cerrar" Or tarea\op="prueba_iniciar": Flujo::Fallar(@flujoActual,tarea\errorTransporte): MostrarFlujo(): EndIf
    If tarea\op="gui_cerrar": CerrarVisorLocal(): salirTrasVisor=#False: EndIf
    archivosPorSubir=""
    rutaPendiente = ""
    RestablecerVista()
    If Left(tarea\op,4) = "sdk_"
      sdkActivo = "" : sdkAnterior = ""
      SetGadgetText(#SDKResumen,"SDK VPS: consulta de nuevo el estado")
    EndIf
    PanelEstado::Restablecer(@panel) : panel\conexion=-1
    PanelEstado::Dibujar(#PanelEstado,@panel,fuentePanel)
    SetGadgetText(#EstadoConexion,"Sin respuesta verificada")
    Anotar("ERROR · " + NombreOperacion(tarea\op) + #LF$ + tarea\errorTransporte)
    SetGadgetText(#Actividad,"No se completó: " + NombreOperacion(tarea\op))
    ProcedureReturn
  EndIf
  j = ParseJSON(#PB_Any,tarea\respuesta)
  If Not j
    If tarea\op="descargar" : FinalizarExportacion(#False) : EndIf
    If tarea\op="descargar_salida": FinalizarCreacion(#False): EndIf
    If EsTrabajoConsola(tarea\op) : ConsolaError("Respuesta incorrecta") : EndIf
    RestablecerVista() : Anotar("ERROR · respuesta incorrecta") : SetGadgetText(#Actividad,"respuesta incorrecta") : ProcedureReturn
  EndIf
  r = JSONValue(j)
  miembro = GetJSONMember(r,"ok")
  mensaje = Protocolo::Cadena(r,"mensaje")
  If ventanaZona And Left(tarea\op,5)="zona_" And (Not miembro Or Not GetJSONBoolean(miembro)): SetGadgetText(estadoZona,"No se completó: "+mensaje): EndIf
  correcto = Bool(miembro And GetJSONBoolean(miembro))
  If correcto And tarea\op="compilar"
    miembro=GetJSONMember(r,"codigo")
    If miembro And JSONType(miembro)=#PB_JSON_Number And GetJSONDouble(miembro)=0
      If Not CompilacionPublicada(r,tarea\formato)
        correcto=#False : mensaje="El servidor no ha confirmado un artefacto del formato solicitado."
        Protocolo::Agregar(r,"mensaje",mensaje)
      EndIf
    EndIf
  EndIf
  If EsTrabajoConsola(tarea\op): ConsolaResultado(r,correcto): EndIf
  SetGadgetText(#EstadoConexion,"Última respuesta SSH verificada")
  panel\conexion=1
  If tarea\op="sdk_actualizar" Or tarea\op="sdk_revertir" : panel\c=0 : panel\asm=0 : EndIf
  If tarea\op="descargar" : FinalizarExportacion(correcto) : EndIf
  If tarea\op="descargar_salida": correcto=FinalizarCreacion(correcto): If Not correcto: mensaje=flujoActual\detalle: EndIf: EndIf
  If correcto
    Select tarea\op
      Case "zona_listar": correcto=MostrarZona(r): If Not correcto: mensaje="Listado de zona no válido": EndIf
      Case "zona_leer": VistaZona(r)
      Case "zona_descargar": If ventanaZona: SetGadgetText(estadoZona,mensaje): EndIf
      Case "probar"
        miembro=GetJSONMember(r,"codigo")
        If miembro And JSONType(miembro)=#PB_JSON_Number And GetJSONDouble(miembro)=0
          pruebaPendiente=Protocolo::Cadena(r,"prueba"): formatoPrueba=tarea\formato: proyectoPrueba=tarea\proyecto: rutaPrueba=Protocolo::Cadena(r,"ruta")
          If pruebaPendiente<>"" And rutaPrueba<>"": refresco="prueba_iniciar": EndIf
        EndIf
      Case "leer_texto": MostrarEditor(r)
      Case "guardar_texto"
        EditorGuardado(r): refresco="listar"
      Case "gui_iniciar", "prueba_iniciar", "gui_ver", "gui_evento"
        If Not MostrarVisor(r)
          correcto=#False: mensaje="No se pudo verificar o mostrar la captura. La sesion remota caducara sin actividad."
        Else
          If Not Flujo::Ejecucion(@flujoActual,r): correcto=#False: mensaje=flujoActual\detalle: EndIf
          MostrarFlujo()
        EndIf
      Case "gui_cerrar"
        If cerrarVisorPendiente: Flujo::Detener(@flujoActual): EndIf
        If Protocolo::Cadena(r,"registro")<>"": flujoActual\programa+Chr(10)+Protocolo::Cadena(r,"registro"): EndIf
        MostrarFlujo()
        Anotar(Protocolo::Cadena(r,"registro"))
        If liberarVisorPendiente And Not cerrarVisorPendiente
          sesionVisor="": liberarVisorPendiente=0: SetGadgetText(botonCerrarVisor,"Cerrar resultado")
          SetGadgetText(estadoVisor,ReplaceString(ReplaceString(GetGadgetText(estadoVisor),"liberando temporales de la prueba","temporales retirados"),"se liberan los temporales","temporales retirados"))
        Else: CerrarVisorLocal()
        EndIf
      Case "revision"
        gestionRevision=Protocolo::Cadena(r,"revision")
        If Len(gestionRevision)=64
          If gestionOperacion<>"borrar" Or MessageRequester("Eliminar definitivamente","Se eliminara "+gestionAmbito+": "+gestionProyecto+" / "+gestionRuta+#LF$+"Se incluyen sus subcarpetas. En un proyecto tambien se borran sus resultados. No hay papelera. ¿Continuar?",#PB_MessageRequester_YesNo)=#PB_MessageRequester_Yes
            refresco=gestionOperacion
          EndIf
        EndIf
      Case "borrar", "renombrar"
        If gestionAmbito="proyecto"
          RestablecerVista(): refresco="proyectos"
        ElseIf gestionAmbito="resultado"
          refresco="resultados"
        Else
          carpetaRemota="": refresco="listar"
        EndIf
      Case "crear", "subir", "mkdir", "subir_arbol"
        refresco = "listar"
      Case "listar", "resultados", "proyectos"
        arr = GetJSONMember(r,"entradas")
        If Protocolo::ListadoValido(arr,tarea\op)
          If tarea\op<>"listar" Or proyectoVista<>tarea\proyecto Or origenVista<>"proyecto" : carpetaRemota="" : EndIf
          ClearList(entradasRemotas())
          For i = 0 To JSONArraySize(arr)-1
            elemento = GetJSONElement(arr,i)
            miembro = GetJSONMember(elemento,"tam")
            If miembro
              AddElement(entradasRemotas())
              entradasRemotas()\ruta=Protocolo::Cadena(elemento,"ruta") : entradasRemotas()\tipo=Protocolo::Cadena(elemento,"tipo") : entradasRemotas()\tam=GetJSONInteger(miembro)
            EndIf
          Next
          If tarea\op = "resultados" : origenVista = "resultado" : ElseIf tarea\op = "listar" : origenVista = "proyecto" : Else : origenVista = "proyectos" : EndIf
          proyectoVista = tarea\proyecto
          If origenVista="proyectos" : proyectoVista="" : SetGadgetText(#Proyecto,"") : EndIf
          vistaConfirmada=#True : DibujarListado()
          If tarea\op = "resultados" And rutaPendiente <> ""
            For i = 0 To CountGadgetItems(#Lista)-1
              If GetGadgetItemText(#Lista,i,0) = rutaPendiente : SetGadgetState(#Lista,i) : SetGadgetText(#Ruta,rutaPendiente) : Break : EndIf
            Next
          EndIf
          rutaPendiente = ""
          mensaje = Str(CountGadgetItems(#Lista)) + " elementos"
          If tarea\op="listar" And archivosPorSubir<>"" And proyectoVista=proyectoPorSubir
            carpetaRemota="": SetGadgetText(#Ruta,""): refresco="subir_arbol"
          EndIf
        Else
          correcto=#False : mensaje="Listado remoto no válido" : RestablecerVista()
        EndIf
      Case "compilar", "ejecutar"
        miembro = GetJSONMember(r,"codigo")
        ; CONTRATO C48: una respuesta SSH correcta no implica que la compilación o ejecución haya tenido éxito.
        If miembro And JSONType(miembro) = #PB_JSON_Number
          If GetJSONDouble(miembro) <> 0 : correcto = #False : EndIf
          mensaje + #LF$ + "Código de salida: " + Str(GetJSONInteger(miembro))
        Else : correcto = #False : EndIf
        mensaje + #LF$ + Protocolo::Cadena(r,"registro")
        ruta = Protocolo::Cadena(r,"ruta")
        If ruta <> "" : mensaje + #LF$ + "Resultado: " + ruta + #LF$ + "SHA-256: " + Protocolo::Cadena(r,"sha256") : EndIf
        ; CONTRATO C53: actualizar la vista tras publicar; seleccionar solo el artefacto devuelto y confirmado en el listado.
        If correcto And tarea\op = "compilar" And ruta <> ""
          RegistrarSalida(r)
          ultimoProyectoResultado=tarea\proyecto: ultimaRutaResultado=ruta: ultimoNombreResultado=salidaNombre
          If creacionPendiente: refresco="descargar_salida": EndIf
        EndIf
      Case "sdk_estado", "sdk_actualizar", "sdk_revertir"
        sdkVersion = Protocolo::Cadena(r,"version") : sdkEdicion = Protocolo::Cadena(r,"edicion")
        sdkActivo = Protocolo::Cadena(r,"activo") : sdkAnterior = Protocolo::Cadena(r,"anterior")
        mensaje = mensaje + #LF$ + "SDK: " + sdkVersion + " · " + sdkEdicion
        miembro = GetJSONMember(r,"correccion")
        If miembro And GetJSONBoolean(miembro) : mensaje + #LF$ + "Adaptador privado GCC activo para este SDK." : EndIf
        If sdkVersion = "" : SetGadgetText(#SDKResumen,"SDK VPS: no instalado") : Else : SetGadgetText(#SDKResumen,"SDK VPS: " + sdkVersion + " · " + sdkEdicion) : EndIf
        ruta = Protocolo::Cadena(r,"publicada")
        If tarea\op = "sdk_estado"
          If SDK::NumeroVersion(ruta) < 0 : mensaje + #LF$ + "Versión publicada: desconocida (consulta HTTPS no concluyente)."
          ElseIf sdkVersion = "" : mensaje + #LF$ + "Versión pública disponible para la primera instalación: " + ruta
          ElseIf SDK::NumeroVersion(sdkVersion) < 0 : mensaje + #LF$ + "Versión instalada no reconocida; no se puede comparar."
          ElseIf SDK::NumeroVersion(ruta) > SDK::NumeroVersion(sdkVersion) : mensaje + #LF$ + "Actualización disponible: " + ruta : SetGadgetText(#SDKResumen,"SDK VPS: " + sdkVersion + "  |  Disponible: " + ruta)
          Else : mensaje + #LF$ + "Última versión publicada: " + ruta + " · sin actualización superior detectada."
          EndIf
          If sdkAnterior <> "" : mensaje + #LF$ + "Versión anterior conservada; puedes revertir." : EndIf
        EndIf
        mensaje + #LF$ + ComposeJSON(j,#PB_JSON_PrettyPrint)
      Case "estado"
        panel\disco=-1 : panel\aislamiento=0 : panel\c=0 : panel\asm=0
        miembro=GetJSONMember(r,"libre")
        If miembro And JSONType(miembro)=#PB_JSON_Number
          If GetJSONDouble(miembro)>=0 And GetJSONDouble(miembro)=GetJSONInteger(miembro) : panel\disco=GetJSONInteger(miembro) : EndIf
        EndIf
        miembro=GetJSONMember(r,"c_instalado")
        If miembro And JSONType(miembro)=#PB_JSON_Boolean : panel\c=2*GetJSONBoolean(miembro)-1 : EndIf
        miembro=GetJSONMember(r,"asm_instalado")
        If miembro And JSONType(miembro)=#PB_JSON_Boolean : panel\asm=2*GetJSONBoolean(miembro)-1 : EndIf
        miembro=GetJSONMember(r,"sandbox_operativo")
        If miembro And JSONType(miembro)=#PB_JSON_Boolean : panel\aislamiento=2*GetJSONBoolean(miembro)-1 : EndIf
        miembro = GetJSONMember(r,"sandbox_operativo")
        If miembro And GetJSONBoolean(miembro)
          mensaje = "Conexión SSH comprobada. Aislamiento disponible."
        Else
          mensaje = "Conexión SSH comprobada. Aislamiento NO disponible: compilación bloqueada." + #LF$ + Protocolo::Cadena(r,"diagnostico_sandbox")
        EndIf
        mensaje + #LF$ + ComposeJSON(j,#PB_JSON_PrettyPrint)
        admiteCarpetas=#False
        arr=GetJSONMember(r,"capacidades")
        If arr And JSONType(arr)=#PB_JSON_Array
          For i=0 To JSONArraySize(arr)-1
            elemento=GetJSONElement(arr,i)
            If JSONType(elemento)=#PB_JSON_String And GetJSONString(elemento)="mkdir" : admiteCarpetas=#True : EndIf
          Next
        EndIf
        sdkFijo=Bool(FindString(Protocolo::Cadena(r,"revision_gestor"),"-piloto")>0)
        If sdkFijo : SetGadgetText(#SDKResumen,"SDK fijo en el VPS: actualización remota aún no disponible") : EndIf
        RestablecerVista()
        MostrarPestana(#TabExplorador)
        refresco="proyectos"
    EndSelect
  EndIf
  If Not correcto And tarea\op="compilar": creacionPendiente=0: EndIf
  If Not correcto And tarea\op="prueba_iniciar"
    Flujo::Fallar(@flujoActual,"No se pudo abrir la prueba: "+mensaje): MostrarFlujo()
  EndIf
  If Not correcto And Left(tarea\op,4)="gui_"
    Flujo::Fallar(@flujoActual,mensaje): MostrarFlujo(): CerrarVisorLocal(): salirTrasVisor=#False
  EndIf
  If Not correcto And tarea\op="guardar_texto" And ventanaEditor: SetGadgetText(estadoEditor,"No guardado: "+mensaje+". Tus cambios siguen en el editor."): EndIf
  If correcto
    SetGadgetText(#Actividad,"Finalizado · " + NombreOperacion(tarea\op))
    If tarea\op<>"gui_ver" And tarea\op<>"gui_evento": Anotar("OK · " + NombreOperacion(tarea\op) + #LF$ + mensaje): EndIf
  Else
    rutaPendiente = ""
    If tarea\op="mkdir" : SetGadgetText(#Ruta,"") : EndIf
    If tarea\op="listar" Or tarea\op="resultados" Or tarea\op="proyectos" : archivosPorSubir="": RestablecerVista() : EndIf
    SetGadgetText(#Actividad,"No se completó · " + NombreOperacion(tarea\op))
    Anotar("ERROR · " + NombreOperacion(tarea\op) + #LF$ + mensaje)
  EndIf
  If tarea\op="gui_ver" Or tarea\op="gui_evento": proximoVisor=ElapsedMilliseconds()+1000: EndIf
  PanelEstado::Dibujar(#PanelEstado,@panel,fuentePanel)
  FreeJSON(j)
EndProcedure
Procedure.s NombreOperacion(op.s)
  Select op
    Case "estado" : ProcedureReturn "Comprobar conexión"
    Case "proyectos" : ProcedureReturn "Listar proyectos"
    Case "listar" : ProcedureReturn "Consultar fuentes"
    Case "resultados" : ProcedureReturn "Consultar resultados"
    Case "crear" : ProcedureReturn "Crear proyecto"
    Case "mkdir" : ProcedureReturn "Crear carpeta"
    Case "subir_arbol": ProcedureReturn "Subir carpetas y archivos"
    Case "leer_texto": ProcedureReturn "Abrir texto remoto"
    Case "guardar_texto": ProcedureReturn "Guardar texto remoto"
    Case "revision": ProcedureReturn "Revisar elemento"
    Case "borrar": ProcedureReturn "Eliminar elemento"
    Case "renombrar": ProcedureReturn "Cambiar nombre"
    Case "gui_iniciar": ProcedureReturn "Abrir ventana Linux"
    Case "gui_ver": ProcedureReturn "Actualizar ventana Linux"
    Case "gui_evento": ProcedureReturn "Controlar ventana Linux"
    Case "gui_cerrar": ProcedureReturn "Terminar ventana Linux"
    Case "subir" : ProcedureReturn "Subir archivo"
    Case "descargar_salida": ProcedureReturn "Guardar salida Linux"
    Case "descargar" : ProcedureReturn "Descargar archivo"
    Case "zona_listar": ProcedureReturn "Leer zona de trabajo"
    Case "zona_leer": ProcedureReturn "Ver archivo remoto"
    Case "zona_descargar": ProcedureReturn "Descargar archivo remoto"
    Case "probar": ProcedureReturn "Compilar para probar en Linux"
    Case "prueba_iniciar": ProcedureReturn "Iniciar prueba en Linux"
    Case "compilar" : ProcedureReturn "Compilar"
    Case "ejecutar" : ProcedureReturn "Ejecutar prueba aislada"
    Case "sdk_estado" : ProcedureReturn "Comprobar versión de PureBasic"
    Case "sdk_actualizar" : ProcedureReturn "Instalar SDK"
    Case "sdk_revertir" : ProcedureReturn "Restaurar SDK"
  EndSelect
  ProcedureReturn op
EndProcedure
Procedure.s FormatoInterno(indice.i)
  Select indice
    Case 0 : ProcedureReturn "consola"
    Case 1 : ProcedureReturn "gui"
    Case 2 : ProcedureReturn "so"
  EndSelect
  ProcedureReturn ""
EndProcedure
Procedure Anotar(mensaje.s)
  ; CONTRATO C49: el diagnóstico queda disponible al cambiar de vista; se limita el historial local para no agotar memoria.
  historial = FormatDate("%hh:%ii:%ss",Date()) + "  " + mensaje + #LF$ + #LF$ + historial
  If Len(historial) > 65536 : historial = Left(historial,64000) + #LF$ + "[Historial anterior recortado]" : EndIf
  SetGadgetText(#Registro,historial)
EndProcedure
Procedure RestablecerVista()
  ; CONTRATO C50: cambiar de proyecto invalida la selección y la lista; nunca reutilizar resultados de otro proyecto.
  ClearGadgetItems(#Lista) : ClearList(entradasRemotas()) : carpetaRemota="" : vistaConfirmada=#False : SetGadgetText(#RemotoRuta,"/proyectos/ (sin consultar)") : rutaPendiente = "" : refresco = ""
  origenVista = "proyectos" : proyectoVista = ""
  SetGadgetText(#Ruta,"")
EndProcedure
Procedure RestablecerConexion()
  PanelEstado::Restablecer(@panel) : PanelEstado::Dibujar(#PanelEstado,@panel,fuentePanel)
  admiteCarpetas=#False : sdkFijo=#False
  ultimoProyectoResultado="" : ultimaRutaResultado="" : ultimoNombreResultado=""
  lanzadorPendiente="" : estadoExportacion="": salidaConexion="": salidaProyecto="": creacionPendiente=0
  sdkActivo = "" : sdkAnterior = "" : sdkVersion = "" : sdkEdicion = ""
  SetGadgetText(#SDKResumen,"PureBasic en el VPS: consulta pendiente")
  SetGadgetText(#EstadoConexion,"Conexión sin comprobar")
  RestablecerVista()
EndProcedure
Procedure ActualizarControles()
  Protected ocupado.i = Bool(hilo), proyecto.i = Bool(Trim(GetGadgetText(#Proyecto)) <> ""), ruta.s = Trim(GetGadgetText(#Ruta)), i.i, valido.i
  ; CONTRATO C51: un trabajo activo bloquea toda operación que pueda modificar sus parámetros; los controles de copia del registro siguen accesibles.
  For i = #Ip To #Estado
    DisableGadget(i,ocupado)
  Next
  DisableGadget(#Buscar,Bool(ocupado Or CountGadgetItems(#Lista)=0)) : DisableGadget(#BuscarSiguiente,Bool(ocupado Or CountGadgetItems(#Lista)=0))
  DisableGadget(#GuardarPerfil,ocupado) : DisableGadget(#AbrirPerfil,ocupado)
  DisableGadget(#SDKWeb,ocupado) : DisableGadget(#SDKEstado,ocupado) : DisableGadget(#SDKActualizar,Bool(ocupado Or sdkFijo)) : DisableGadget(#SDKRevertir,Bool(ocupado Or sdkActivo = "" Or sdkAnterior = ""))
  DisableGadget(#Crear,Bool(ocupado Or panel\conexion<>1)) : DisableGadget(#Listar,Bool(ocupado Or Not proyecto)) : DisableGadget(#Resultados,Bool(ocupado Or Not proyecto))
  valido = Bool(proyecto And origenVista = "proyecto" And vistaConfirmada And proyectoVista=Trim(GetGadgetText(#Proyecto)))
  DisableGadget(#SubirLocal,Bool(ocupado Or Not valido Or RutaLocal(GetGadgetState(#LocalLista))=""))
  DisableGadget(#LocalElegir,ocupado) : DisableGadget(#LocalLista,ocupado)
  DisableGadget(#RemotoPadre,Bool(ocupado Or Not vistaConfirmada))
  DisableGadget(#ZonaGeneral,ocupado)
  DisableGadget(#NuevaCarpeta,Bool(ocupado Or Not valido Or Not admiteCarpetas))
  If admiteCarpetas
    GadgetToolTip(#NuevaCarpeta,"Crea una carpeta vacía dentro del proyecto y la ruta visibles.")
  Else
    GadgetToolTip(#NuevaCarpeta,"Necesita un gestor que anuncie la capacidad mkdir (Debian 0.6.1).")
  EndIf
  DisableGadget(#EditarRemoto,Bool(ocupado Or Not valido Or GetGadgetState(#Lista)<0))
  DisableGadget(#RenombrarRemoto,Bool(ocupado Or Not vistaConfirmada Or GetGadgetState(#Lista)<0 Or origenVista="resultado"))
  DisableGadget(#EliminarRemoto,Bool(ocupado Or Not vistaConfirmada Or GetGadgetState(#Lista)<0))
  DisableGadget(#VisorRemoto,ocupado)
  If ventanaEditor: DisableGadget(guardarEditor,ocupado): DisableGadget(campoEditor,ocupado): EndIf
  ActualizarExportacion()
  DisableGadget(#ConsolaLanzador,ocupado)
  DisableGadget(#ConsolaCopiar,Bool(textoConsola="")) : DisableGadget(#ConsolaGuardar,Bool(textoConsola=""))
  DisableGadget(#Subir,Bool(ocupado Or Not valido))
  DisableGadget(#RevisarSintaxis,Bool(ocupado Or sesionVisor<>"" Or Not valido Or LCase(GetExtensionPart(ruta))<>"pb"))
  DisableGadget(#Compilar,Bool(ocupado Or sesionVisor<>"" Or Not valido Or LCase(GetExtensionPart(ruta)) <> "pb"))
  DisableGadget(#Descargar,Bool(ocupado Or Not proyecto Or Not vistaConfirmada Or proyectoVista<>Trim(GetGadgetText(#Proyecto)) Or origenVista = "proyectos" Or ruta = "" Or (origenVista="resultado" And Not ResultadoConfirmado())))
  DisableGadget(#Ejecutar,Bool(ocupado Or sesionVisor<>"" Or Not valido Or LCase(GetExtensionPart(ruta))<>"pb" Or GetGadgetState(#Formato)>1))
  If origenVista="resultado" : SetGadgetText(#Descargar,"Guardar resultado…") : Else : SetGadgetText(#Descargar,"<  Descargar…") : EndIf
  If origenVista = "proyectos"
    SetGadgetText(#Vista,"PROYECTOS DEL VPS")
    If vistaConfirmada
      If CountGadgetItems(#Lista)=0
        SetGadgetText(#AyudaVista,"No hay proyectos. Usa Zona del VPS (F6) para consultar los paquetes y otros archivos.")
      Else
        SetGadgetText(#AyudaVista,"Doble clic para abrir un proyecto. Zona del VPS (F6) abre /root/Zona_De_Trabajo.")
      EndIf
    Else
      SetGadgetText(#AyudaVista,"Comprueba la conexión o pulsa Proyectos para cargar la zona de trabajo.")
    EndIf
  ElseIf origenVista = "resultado"
    SetGadgetText(#Vista,"RESULTADOS  /  " + GetGadgetText(#Proyecto))
    If LCase(GetExtensionPart(ruta))="so"
      SetGadgetText(#AyudaVista,"Biblioteca .so: descarga para usarla desde un programa; no se ejecuta directamente.")
    Else
      SetGadgetText(#AyudaVista,"Selecciona el binario y pulsa Guardar resultado; solo .elf admite prueba aislada.")
    EndIf
  Else
    If proyecto
      SetGadgetText(#Vista,"FUENTES  /  " + GetGadgetText(#Proyecto))
      If vistaConfirmada And CountGadgetItems(#Lista)=0
        SetGadgetText(#AyudaVista,"Carpeta vacía. Arrastra archivos o carpetas aqui, o crea una carpeta nueva.")
      Else
        SetGadgetText(#AyudaVista,"Arrastra archivos y carpetas. Doble clic en un texto para editar; usa Renombrar o Eliminar.")
      EndIf
    Else
      SetGadgetText(#Vista,"PROYECTOS Y FUENTES")
      SetGadgetText(#AyudaVista,"Para empezar, abre Proyectos o escribe un nombre y pulsa Crear.")
    EndIf
  EndIf
  If valido And GetGadgetState(#Formato)=1 : SetGadgetText(#AyudaVista,"Selecciona el .pb y pulsa Probar en Linux: compilacion temporal y apertura automatica del visor.") : EndIf
  SetGadgetText(#RemotoTitulo,GetGadgetText(#Vista))
  If Not vistaConfirmada And origenVista<>"proyectos" And proyecto : SetGadgetText(#AyudaVista,"Pulsa Fuentes para confirmar el destino antes de transferir.") : EndIf
EndProcedure
XIncludeFile "14_distribucion.pbi"

Define evento.i, control.i, fichero.s, seleccion.i, continuar.i = #True
If Not OpenWindow(0,0,0,1100,620,"PureBasic Remote Studio · 0.9.3 (PureBasic nativo)",#PB_Window_SystemMenu | #PB_Window_ScreenCentered | #PB_Window_SizeGadget | #PB_Window_MaximizeGadget | #PB_Window_MinimizeGadget)
  End 1
EndIf
WindowBounds(0,1020,640,#PB_Default,#PB_Default)
TextGadget(#Titulo,16,8,700,30,"PureBasic Remote Studio")
TextGadget(#Subtitulo,16,39,700,23,"Desarrollo Linux desde Windows  ·  WireGuard / SSH")
TextGadget(#EstadoConexion,750,12,284,24,"Conexión sin comprobar",#PB_Text_Right)
ButtonGadget(#Ajustes,874,37,160,29,"Configurar conexión")
ButtonGadget(#Ampliar,760,37,106,29,"Maximizar")
CompilerIf #PB_Compiler_OS = #PB_OS_Windows
  Define fuenteTitulo.i = LoadFont(#PB_Any,"Segoe UI",19,#PB_Font_Bold)
  fuentePanel=LoadFont(#PB_Any,"Segoe UI",9)
  Define fuenteSeccion.i = LoadFont(#PB_Any,"Segoe UI",10,#PB_Font_Bold)
CompilerElse
  Define fuenteTitulo.i = LoadFont(#PB_Any,"Sans",19,#PB_Font_Bold)
  fuentePanel=LoadFont(#PB_Any,"Sans",9)
  Define fuenteSeccion.i = LoadFont(#PB_Any,"Sans",10,#PB_Font_Bold)
CompilerEndIf
If fuentePanel : fuentePanel=FontID(fuentePanel) : EndIf
CanvasGadget(#PanelEstado,16,70,1048,38) : PanelEstado::Restablecer(@panel)
If fuenteTitulo : SetGadgetFont(#Titulo,FontID(fuenteTitulo)) : EndIf
SetGadgetColor(#Titulo,#PB_Gadget_FrontColor,RGB(24,62,75))
ButtonGadget(#ZonaGeneral,650,37,156,29,"Zona del VPS (F6)")
PanelGadget(#Pestanas,12,117,1076,467)
AddGadgetItem(#Pestanas,-1,"  Explorador y compilación  ")
TextGadget(#EtiquetaProyecto,12,15,62,24,"Proyecto") : StringGadget(#Proyecto,78,10,400,29,"")
ButtonGadget(#Crear,500,10,74,29,"Nuevo proyecto") : ButtonGadget(#Proyectos,580,10,101,29,"Proyectos") : ButtonGadget(#Listar,690,10,94,29,"Fuentes") : ButtonGadget(#Resultados,790,10,100,29,"Resultados")
TextGadget(#LocalTitulo,12,52,400,22,"EQUIPO LOCAL")
TextGadget(#RemotoTitulo,520,52,400,22,"VPS · ARCHIVOS REMOTOS")
StringGadget(#LocalRuta,12,77,400,29,GetHomeDirectory(),#PB_String_ReadOnly) : ButtonGadget(#LocalElegir,420,77,87,29,"Carpeta…")
ButtonGadget(#RemotoPadre,520,77,78,29,"Subir nivel") : ButtonGadget(#NuevaCarpeta,604,77,110,29,"Nueva carpeta") : StringGadget(#RemotoRuta,720,77,280,29,"/proyectos/ (sin consultar)",#PB_String_ReadOnly)
ExplorerListGadget(#LocalLista,12,114,480,180,GetHomeDirectory(),#PB_Explorer_MultiSelect)
BindGadgetEvent(#LocalLista,@ArrastreLocal(),#PB_EventType_DragStart)
CompilerIf #PB_Compiler_OS = #PB_OS_Windows
  ListIconGadget(#Lista,520,114,480,180,"Nombre",300,#PB_ListIcon_FullRowSelect | #PB_ListIcon_AlwaysShowSelection)
CompilerElse
  ListIconGadget(#Lista,520,114,480,180,"Nombre",300,#PB_ListIcon_FullRowSelect)
CompilerEndIf
AddGadgetColumn(#Lista,1,"Tipo",76) : AddGadgetColumn(#Lista,2,"Bytes",72)
EnableGadgetDrop(#Lista,#PB_Drop_Files,#PB_Drag_Copy)
PrepararIconos()
ButtonGadget(#SubirLocal,12,310,150,30,"Enviar al VPS  >") : ButtonGadget(#Subir,170,310,125,30,"Otro archivo…")
ButtonGadget(#EditarRemoto,520,345,90,28,"Editar texto")
ButtonGadget(#RenombrarRemoto,620,345,90,28,"Renombrar")
ButtonGadget(#EliminarRemoto,720,345,90,28,"Eliminar")
ButtonGadget(#VisorRemoto,820,345,170,28,"Zona de trabajo")
ButtonGadget(#Descargar,520,310,142,30,"<  Descargar…")
StringGadget(#Buscar,670,310,150,30,"Buscar ruta",#PB_String_PlaceHolder) : ButtonGadget(#BuscarSiguiente,830,310,74,30,"Buscar")
TextGadget(#AyudaVista,12,344,900,23,"")
TextGadget(#EtiquetaRuta,12,371,65,25,"Archivo") : StringGadget(#Ruta,80,367,900,28,"")
TextGadget(#EtiquetaMotor,12,405,60,24,"Backend") : ComboBoxGadget(#Motor,72,401,65,29) : AddGadgetItem(#Motor,-1,"C") : AddGadgetItem(#Motor,-1,"ASM") : SetGadgetState(#Motor,0)
TextGadget(#EtiquetaFormato,145,405,53,24,"Tipo") : ComboBoxGadget(#Formato,190,401,195,29) : AddGadgetItem(#Formato,-1,"Consola Linux") : AddGadgetItem(#Formato,-1,"Ventana grafica Linux") : SetGadgetState(#Formato,0)
CheckBoxGadget(#Hilos,393,401,85,29,"Multihilo") : CheckBoxGadget(#Optimizar,482,401,89,29,"Optimizar")
ButtonGadget(#RevisarSintaxis,670,398,132,33,"Comprobar codigo…")
ButtonGadget(#Compilar,810,398,108,33,"Crear salida…") : ButtonGadget(#Ejecutar,930,398,108,33,"Probar en Linux")
; Vista mantiene el texto de estado interno; la cabecera remota lo refleja.
TextGadget(#Vista,0,0,1,1,"") : HideGadget(#Vista,#True)
AddGadgetItem(#Pestanas,-1,"  Conexión  ")
TextGadget(#EtiquetaIp,18,24,120,23,"IP VPN del VPS") : StringGadget(#Ip,142,20,190,29,"")
TextGadget(#EtiquetaPuerto,350,24,60,23,"Puerto") : StringGadget(#Puerto,414,20,65,29,"22",#PB_String_Numeric)
ButtonGadget(#Estado,497,20,180,29,"Comprobar conexión")
TextGadget(#EtiquetaClave,18,72,120,23,"Clave SSH") : StringGadget(#Clave,142,68,700,29,"") : ButtonGadget(#ElegirClave,920,68,88,29,"Elegir…")
TextGadget(#EtiquetaHosts,18,120,120,23,"known_hosts") : StringGadget(#Hosts,142,116,700,29,"") : ButtonGadget(#ElegirHosts,920,116,88,29,"Elegir…")
ButtonGadget(#AbrirPerfil,142,165,150,32,"Abrir perfil…") : ButtonGadget(#GuardarPerfil,304,165,150,32,"Guardar perfil…")
TextGadget(#AyudaConexion,18,220,900,110,"1. Conecta WireGuard.  2. Indica la IP privada del VPS y los archivos SSH."+#LF$+"3. Comprueba la conexión. Los perfiles no contienen claves privadas ni autorizan servidores."+#LF$+"El cliente volverá al explorador al recibir una respuesta válida.")
AddGadgetItem(#Pestanas,-1,"  PureBasic / SDK  ")
TextGadget(#SDKResumen,18,23,900,30,"PureBasic en el VPS: consulta pendiente")
ButtonGadget(#SDKEstado,18,65,220,34,"Comprobar novedades") : ButtonGadget(#SDKActualizar,250,65,235,34,"Instalar / actualizar SDK…")
ButtonGadget(#SDKRevertir,18,112,220,34,"Revertir SDK…") : ButtonGadget(#SDKWeb,250,112,235,34,"Web oficial de PureBasic")
TextGadget(#AyudaSDK,18,172,900,120,"Instala un paquete oficial Linux x64. La versión activa solo cambia después de superar las pruebas."+#LF$+"La versión anterior permanece disponible para recuperar el entorno.")
AddGadgetItem(#Pestanas,-1,"  Actividad y diagnósticos  ")
TextGadget(#EtiquetaRegistro,12,16,700,26,"REGISTRO · más reciente primero")
ButtonGadget(#CopiarRegistro,790,10,120,32,"Copiar registro") : ButtonGadget(#LimpiarRegistro,918,10,122,32,"Limpiar vista")
EditorGadget(#Registro,12,50,1000,330,#PB_Editor_ReadOnly)
AddGadgetItem(#Pestanas,-1,"  Resultado de la accion  ")
TextGadget(#ConsolaResumen,12,12,1000,26,"Sin compilaciones ni pruebas en esta sesión")
TextGadget(#ConsolaDetalle,12,44,1000,46,"Selecciona un archivo .pb y pulsa Probar en Linux. Usa Zona del VPS (F6) para ver toda la carpeta de trabajo.")
EditorGadget(#ConsolaTexto,12,98,1000,250,#PB_Editor_ReadOnly | #PB_Editor_WordWrap)
CompilerIf #PB_Compiler_OS=#PB_OS_Windows
  Define fuenteConsola.i=LoadFont(#PB_Any,"Consolas",10)
CompilerElse
  Define fuenteConsola.i=LoadFont(#PB_Any,"Monospace",10)
CompilerEndIf
If fuenteConsola : SetGadgetFont(#ConsolaTexto,FontID(fuenteConsola)) : EndIf
SetGadgetColor(#ConsolaTexto,#PB_Gadget_BackColor,RGB(24,30,38))
SetGadgetColor(#ConsolaTexto,#PB_Gadget_FrontColor,RGB(222,232,240))
CheckBoxGadget(#DetallesCompilador,12,355,520,24,"Ver registro del compilador (detalles tecnicos)")
TextGadget(#ConsolaAviso,540,355,460,24,"La salida del compilador no confirma la ejecucion.")
TextGadget(#ConsolaArtefacto,12,300,1000,22,"Sin resultado seleccionado")
TextGadget(#ConsolaExportacion,12,326,1000,24,"")
ButtonGadget(#ConsolaDescargar,12,352,185,32,"Guardar ultima compilacion…")
ButtonGadget(#ConsolaPaquete,205,352,210,32,"Crear otra salida…")
ButtonGadget(#ConsolaVolver,12,385,160,32,"Volver al explorador")
ButtonGadget(#ConsolaCopiar,180,385,120,32,"Copiar salida")
ButtonGadget(#ConsolaGuardar,308,385,140,32,"Guardar salida…")
ButtonGadget(#ConsolaLanzador,456,385,185,32,"Crear .sh local…")
HideGadget(#ConsolaLanzador,1): HideGadget(#ConsolaPaquete,1)
GadgetToolTip(#ConsolaLanzador,"Genera un script local para un ejecutable .elf ya descargado. No ejecuta comandos en el VPS.")
CloseGadgetList()
TextGadget(#Actividad,16,590,810,24,"Preparado · F5 Actualizar · Ctrl+O Abrir perfil · Ctrl+S Guardar perfil")
ProgressBarGadget(#Progreso,834,591,200,18,0,100) : HideGadget(#Progreso,#True)
If fuenteSeccion
  SetGadgetFont(#LocalTitulo,FontID(fuenteSeccion)) : SetGadgetFont(#RemotoTitulo,FontID(fuenteSeccion)) : SetGadgetFont(#SDKResumen,FontID(fuenteSeccion)) : SetGadgetFont(#EtiquetaRegistro,FontID(fuenteSeccion)) : SetGadgetFont(#ConsolaResumen,FontID(fuenteSeccion))
EndIf
GadgetToolTip(#Ip,"Dirección IPv4 privada del servidor dentro de WireGuard, no la IP pública.")
GadgetToolTip(#GuardarPerfil,"Guarda un perfil JSON portable: rutas relativas si los archivos están bajo su carpeta. No copia claves privadas.")
GadgetToolTip(#Hosts,"Archivo de confianza que contiene la clave pública SSH del servidor, previamente verificada.")
GadgetToolTip(#Formato,"Consola o ventana para las pruebas. Crear salida permite elegir .sh integrado o .so. F7 revisa; F9 prueba; Ctrl+B crea salida.")
GadgetToolTip(#Compilar,"Elige archivo y carpeta de destino. Compila en el VPS y guarda directamente .elf, .elf + .sh o un .sh integrado. No ejecuta el programa.")
GadgetToolTip(#RevisarSintaxis,"Elige comprobar sintaxis (F7) o compilar y enlazar sin ejecutar (Mayus+F7).")
GadgetToolTip(#Ejecutar,"F9: compila el .pb y confirma su arranque en Linux. La salida del compilador queda separada de la ejecucion.")
GadgetToolTip(#SDKActualizar,"Instala un paquete oficial Linux x64; activa solo si supera todas las comprobaciones.")
GadgetToolTip(#SDKRevertir,"Recupera el SDK anterior sin eliminar el actual.")
GadgetToolTip(#LimpiarRegistro,"Borra únicamente el historial de esta ventana, no archivos ni registros del VPS.")
AddKeyboardShortcut(0,#PB_Shortcut_F5,1001)
AddKeyboardShortcut(0,#PB_Shortcut_Control | #PB_Shortcut_O,1002)
AddKeyboardShortcut(0,#PB_Shortcut_Control | #PB_Shortcut_S,1003)
AddKeyboardShortcut(0,#PB_Shortcut_Control | #PB_Shortcut_F,1004)
AddKeyboardShortcut(0,#PB_Shortcut_F11,1005)
AddKeyboardShortcut(0,#PB_Shortcut_F6,1006)
menuRevision=CreatePopupMenu(#PB_Any)
If menuRevision
  MenuItem(1007,"Comprobar sintaxis (F7)")
  MenuItem(1010,"Compilar y enlazar, sin ejecutar (Mayus+F7)")
EndIf
AddKeyboardShortcut(0,#PB_Shortcut_F7,1007)
AddKeyboardShortcut(0,#PB_Shortcut_Shift | #PB_Shortcut_F7,1010)
AddKeyboardShortcut(0,#PB_Shortcut_Control | #PB_Shortcut_B,1008)
AddKeyboardShortcut(0,#PB_Shortcut_F9,1009)
GadgetToolTip(#Ampliar,"Maximizar o restaurar la ventana (F11). Puedes arrastrar sus bordes.")
GadgetToolTip(#Buscar,"Busca por nombre o ruta en la carpeta remota mostrada. Ctrl+F.")
GadgetToolTip(#Lista,"Doble clic para abrir una carpeta remota. Suelta un archivo para copiarlo a la carpeta indicada arriba; no se sobrescribe.")
GadgetToolTip(#LocalLista,"Doble clic para navegar. Arrastra un archivo o pulsa Enviar al VPS.")
MostrarPestana(#TabExplorador) : ActualizarControles()
BindEvent(#PB_Event_SizeWindow,@AlRedimensionar(),0)
Anotar("Bienvenido. Conecta WireGuard, introduce los datos SSH y pulsa Comprobar conexión.")
Repeat
  evento = WaitWindowEvent(50)
  RevisarDistribucion()
  ProcesarVisor()
  If salirTrasVisor And sesionVisor="" And Not hilo: continuar=#False: EndIf
  If hilo And Not IsThread(hilo)
    WaitThread(hilo) : hilo = 0 : MostrarResultado() : HideGadget(#Progreso,#True) : ActualizarControles()
    If refresco <> ""
      Define siguiente.s = refresco : refresco = "" : Iniciar(siguiente)
    EndIf
  EndIf
  If hilo And (ElapsedMilliseconds()-inicioTrabajo)/1000 <> ultimoSegundo
    ultimoSegundo = (ElapsedMilliseconds()-inicioTrabajo)/1000
    If avanceSDK >= 0 And avanceSDK <= 100
      SetGadgetText(#Actividad,"Transferencia: " + Str(avanceSDK) + "% · " + Str(ultimoSegundo) + " s")
    Else : SetGadgetText(#Actividad,nombreTrabajo + "… · " + Str(ultimoSegundo) + " s") : EndIf
  EndIf
  Select evento
    Case #PB_Event_Menu
      If EventMenu()=1005 : AlternarMaximo() : EndIf
      If Not hilo
        Select EventMenu()
          Case 1001
            Select origenVista
              Case "proyectos" : Iniciar("proyectos")
              Case "resultado" : Iniciar("resultados")
              Default : If Trim(GetGadgetText(#Proyecto))<>"" : Iniciar("listar") : Else : Iniciar("proyectos") : EndIf
            EndSelect
          Case 1006 : AbrirZona()
          Case 1007: soloSintaxis=1: creacionPendiente=0: Iniciar("compilar")
          Case 1010: soloSintaxis=0: creacionPendiente=0: Iniciar("compilar")
          Case 1008: CrearSalida()
          Case 1009: ProbarCodigo()
          Case 1002 : GestionarPerfil(#False)
          Case 1003 : GestionarPerfil(#True)
          Case 1004 : MostrarPestana(#TabExplorador) : If CountGadgetItems(#Lista)>0 : SetActiveGadget(#Buscar) : EndIf
        EndSelect
      EndIf
    Case #EventoAvanceSDK
      If hilo And (tarea\op = "sdk_actualizar" Or tarea\op="subir_arbol" Or tarea\op="zona_descargar")
        avanceSDK = EventData()
        If EventData() = 101 : nombreTrabajo = "Validando SDK remoto" : SetGadgetState(#Progreso,#PB_ProgressBar_Unknown) : SetGadgetText(#Actividad,"Validando SDK remoto (conserva la versión anterior)…")
        Else : SetGadgetState(#Progreso,EventData()) : SetGadgetText(#Actividad,"Transferencia: " + Str(EventData()) + "%") : EndIf
      EndIf
    Case #PB_Event_SizeWindow
      If ventanaZona And EventWindow()=ventanaZona: RedimensionarZona(): EndIf
      If ventanaVistaZona And EventWindow()=ventanaVistaZona: ResizeGadget(textoVistaZona,10,10,WindowWidth(ventanaVistaZona)-20,WindowHeight(ventanaVistaZona)-20): EndIf
      If ventanaEditor And EventWindow()=ventanaEditor
        ResizeGadget(campoEditor,10,10,WindowWidth(ventanaEditor)-20,WindowHeight(ventanaEditor)-90)
        ResizeGadget(guardarEditor,10,WindowHeight(ventanaEditor)-70,160,30)
        ResizeGadget(estadoEditor,180,WindowHeight(ventanaEditor)-66,WindowWidth(ventanaEditor)-190,55)
      EndIf
    Case #PB_Event_CloseWindow
      If ventanaVistaZona And EventWindow()=ventanaVistaZona
        CloseWindow(ventanaVistaZona): ventanaVistaZona=0
      ElseIf ventanaZona And EventWindow()=ventanaZona
        If Not hilo
          If ventanaVistaZona: CloseWindow(ventanaVistaZona): ventanaVistaZona=0: EndIf
          CloseWindow(ventanaZona): ventanaZona=0: ClearList(filasZona())
        EndIf
      ElseIf ventanaEditor And EventWindow()=ventanaEditor
        If Not hilo: CerrarEditor(): EndIf
      ElseIf ventanaVisor And EventWindow()=ventanaVisor
        SolicitarCerrarVisor()
      ElseIf EventWindow()=0
        If hilo
          MessageRequester("Trabajo en curso","Espera a que termine el trabajo antes de cerrar.")
        ElseIf CerrarEditor()
          If sesionVisor<>"": salirTrasVisor=#True: SolicitarCerrarVisor(): Else: continuar=#False: EndIf
        EndIf
      EndIf
    Case #PB_Event_GadgetDrop
      If Not hilo And EventGadget()=#Lista
        If EventDropType()=#PB_Drop_Files: SoltarEnListado(EventDropFiles()): EndIf
      EndIf
    Case #PB_Event_Gadget
      control = EventGadget()
      EventosZona(control)
      If ventanaVisor
        If control=lienzoVisor: EventoLienzo(): EndIf
        If control=botonCerrarVisor: SolicitarCerrarVisor(): EndIf
        If control=botonTeclaVisor
          If modoVisor="consola": EncolarVisor("texto",0,0,GetGadgetText(comboTeclaVisor)+Chr(10)): SetGadgetText(comboTeclaVisor,"")
          Else: EncolarVisor("tecla",0,0,GetGadgetText(comboTeclaVisor))
          EndIf
        EndIf
        If control=botonInterrumpirVisor And modoVisor="consola": EncolarVisor("texto",0,0,Chr(3)): EndIf
      EndIf
      If ventanaEditor And control=guardarEditor And Not hilo: GuardarEditorRemoto(): EndIf
      If control = #Ampliar : AlternarMaximo() : EndIf
      If control = #Ajustes : MostrarPestana(#TabConexion) : EndIf
      If control = #Pestanas : ajustesAbiertos=Bool(GetGadgetState(#Pestanas)=#TabConexion) : Disponer() : EndIf
      If control = #CopiarRegistro : SetClipboardText(historial) : EndIf
      If control = #LimpiarRegistro : historial = "" : SetGadgetText(#Registro,"") : EndIf
      If control = #ConsolaVolver : MostrarPestana(#TabExplorador) : EndIf
      If control=#DetallesCompilador: MostrarFlujo(): EndIf
      If control = #ConsolaCopiar: SetClipboardText(GetGadgetText(#ConsolaTexto)): EndIf
      If control = #ConsolaGuardar And textoConsola<>"" : GuardarSalida() : EndIf
      If control = #ConsolaLanzador And Not hilo : CrearLanzador() : EndIf
      If Not hilo
        Select control
          Case #EditarRemoto: AbrirEditorRemoto()
          Case #RenombrarRemoto: PrepararGestion("renombrar")
          Case #EliminarRemoto: PrepararGestion("borrar")
          Case #VisorRemoto, #ZonaGeneral
            AbrirZona()
          Case #ConsolaDescargar : ExportarSalidaDisponible()
          Case #ConsolaPaquete : ExportarSalidaDisponible()
          Case #Ip, #Puerto, #Clave, #Hosts
            RestablecerConexion()
          Case #Proyecto
            If EventType() = #PB_EventType_Change And origenVista <> "proyectos" And GetGadgetText(#Proyecto) <> proyectoVista : RestablecerVista() : EndIf
          Case #ElegirClave
            fichero = OpenFileRequester("Clave privada SSH","","Todos|*.*",0) : If fichero <> "" : SetGadgetText(#Clave,fichero) : RestablecerConexion() : EndIf
          Case #ElegirHosts
            fichero = OpenFileRequester("Archivo known_hosts verificado","","Todos|*.*",0) : If fichero <> "" : SetGadgetText(#Hosts,fichero) : RestablecerConexion() : EndIf
          Case #AbrirPerfil : GestionarPerfil(#False)
          Case #GuardarPerfil : GestionarPerfil(#True)
          Case #SDKEstado : Iniciar("sdk_estado")
          Case #SDKActualizar
            fichero = OpenFileRequester("Paquete oficial PureBasic Linux x64","","Paquetes gzip|*.tgz;*.tar.gz",0)
            If fichero <> "" And MessageRequester("Actualización remota","¿Enviar este paquete oficial al VPS y activar solo si supera todas las pruebas? La versión anterior se conserva.",#PB_MessageRequester_YesNo) = #PB_MessageRequester_Yes
              Define permitirCorreccion.i = Bool(MessageRequester("Compatibilidad GCC","¿Autorizar la prueba del adaptador local si aparece __wrap_memcpy? No modifica GCC ni PureBasic. Si no supera todas las pruebas, no se activa.",#PB_MessageRequester_YesNo) = #PB_MessageRequester_Yes)
              Iniciar("sdk_actualizar",fichero,permitirCorreccion)
            EndIf
          Case #SDKRevertir
            If sdkActivo <> "" And sdkAnterior <> "" And MessageRequester("Revertir SDK","¿Restaurar el compilador anterior conservando el actual?",#PB_MessageRequester_YesNo) = #PB_MessageRequester_Yes
              Iniciar("sdk_revertir")
            EndIf
          Case #SDKWeb : RunProgram("https://www.purebasic.com/news.php")
          Case #Estado : Iniciar("estado")
          Case #Crear
            fichero=Trim(InputRequester("Nuevo proyecto","Nombre de la nueva carpeta de proyecto:",GetGadgetText(#Proyecto)))
            If fichero<>"" : SetGadgetText(#Proyecto,fichero) : RestablecerVista() : Iniciar("crear") : EndIf
          Case #NuevaCarpeta
            If admiteCarpetas And vistaConfirmada And origenVista="proyecto" And proyectoVista=Trim(GetGadgetText(#Proyecto))
              fichero=Trim(InputRequester("Nueva carpeta","Nombre de la carpeta (sin barras):",""))
              If fichero<>"" And Not FindString(fichero,"/") And Not FindString(fichero,Chr(92))
                If carpetaRemota<>"" : fichero=carpetaRemota+"/"+fichero : EndIf
                SetGadgetText(#Ruta,fichero) : Iniciar("mkdir")
              EndIf
            EndIf
          Case #Proyectos : Iniciar("proyectos")
          Case #Listar : Iniciar("listar")
          Case #Resultados : Iniciar("resultados")
          Case #BuscarSiguiente
            If Not BuscarFila(GetGadgetText(#Buscar)) : SetGadgetText(#Actividad,"No se encontraron coincidencias") : EndIf
          Case #LocalElegir
            fichero=PathRequester("Carpeta local",GetGadgetText(#LocalLista))
            If fichero<>""
              If Right(fichero,1)<>"/" And Right(fichero,1)<>Chr(92)
                CompilerIf #PB_Compiler_OS=#PB_OS_Windows
                  fichero+Chr(92)
                CompilerElse
                  fichero+"/"
                CompilerEndIf
              EndIf
              SetGadgetText(#LocalLista,fichero) : SetGadgetText(#LocalRuta,GetGadgetText(#LocalLista)) : EndIf
          Case #LocalLista
            SetGadgetText(#LocalRuta,GetGadgetText(#LocalLista))
          Case #SubirLocal
            SubirDesdeExplorador(RutaLocal(GetGadgetState(#LocalLista)))
          Case #RemotoPadre : NavegarPadre()
          Case #Lista
            seleccion = GetGadgetState(#Lista)
            SeleccionarFila(seleccion)
            If seleccion>=0 And EventType()=#PB_EventType_LeftDoubleClick
              If origenVista="proyectos" : Iniciar("listar")
              ElseIf origenVista="proyecto" And GetGadgetItemText(#Lista,seleccion,1)="carpeta"
                carpetaRemota=RutaFila(seleccion) : DibujarListado()
              ElseIf origenVista="proyecto"
                AbrirEditorRemoto()
              EndIf
            EndIf
          Case #Subir
            fichero = OpenFileRequester("Subir archivo","","Todos|*.*",0)
            If fichero <> ""
              Define destinoSubida.s=GetFilePart(fichero)
              If carpetaRemota<>"" : destinoSubida=carpetaRemota+"/"+destinoSubida : EndIf
              destinoSubida=InputRequester("Ruta remota", "Ruta dentro del proyecto (archivo nuevo):", destinoSubida)
              If destinoSubida <> "" : SetGadgetText(#Ruta,destinoSubida) : Iniciar("subir",fichero) : EndIf
            EndIf
          Case #Descargar : DescargarSeleccion(#False,#False)
          Case #RevisarSintaxis
            If menuRevision: DisplayPopupMenu(menuRevision,WindowID(0)): EndIf
          Case #Compilar
            CrearSalida()
          Case #Ejecutar
            ProbarCodigo()
        EndSelect
        ActualizarControles()
      EndIf
  EndSelect
Until Not continuar

; IDE Options = PureBasic 6.41 (Windows - x64)
; EnableThread
; EnableXP
; DPIAware
