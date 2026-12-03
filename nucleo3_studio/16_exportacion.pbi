Declare.i SalidaDisponible()
Global salidaProyecto.s,salidaRuta.s,salidaNombre.s,salidaFormato.s,salidaConexion.s
; GUI: exportacion de archivos confirmados. No ejecuta comandos en el servidor.
Procedure.i RutaArtefactoValida(ruta.s)
  Protected hash.s=GetFilePart(ruta,#PB_FileSystem_NoExtension), i.i, c.i
  If GetExtensionPart(ruta)<>"elf" And GetExtensionPart(ruta)<>"so" : ProcedureReturn #False : EndIf
  If Len(hash)<>64 Or ruta<>hash+"."+GetExtensionPart(ruta) : ProcedureReturn #False : EndIf
  For i=1 To 64
    c=Asc(Mid(hash,i,1))
    If Not ((c>=48 And c<=57) Or (c>=97 And c<=102)) : ProcedureReturn #False : EndIf
  Next
  ProcedureReturn #True
EndProcedure
Procedure.i ResultadoConfirmado()
  Protected fila.i=GetGadgetState(#Lista), ruta.s=GetGadgetText(#Ruta)
  If Not vistaConfirmada Or origenVista<>"resultado" Or proyectoVista<>Trim(GetGadgetText(#Proyecto)) Or proyectoVista="" : ProcedureReturn #False : EndIf
  If fila<0 Or fila>=CountGadgetItems(#Lista) Or GetGadgetItemText(#Lista,fila,1)<>"archivo" Or RutaFila(fila)<>ruta : ProcedureReturn #False : EndIf
  ProcedureReturn RutaArtefactoValida(ruta)
EndProcedure
Procedure.i CompilacionPublicada(r.i,formato.s)
  Protected ruta.s=Protocolo::Cadena(r,"ruta"), hash.s=Protocolo::Cadena(r,"sha256"), extension.s="elf"
  If formato="check" : ProcedureReturn Bool(ruta="" And hash="") : EndIf
  If formato="so" : extension="so" : EndIf
  ProcedureReturn Bool(RutaArtefactoValida(ruta) And ruta=hash+"."+extension)
EndProcedure
Procedure.s NombreExportacion()
  Protected ruta.s=GetGadgetText(#Ruta)
  If ResultadoConfirmado() And proyectoVista=ultimoProyectoResultado And ruta=ultimaRutaResultado And ultimoNombreResultado<>""
    ProcedureReturn ultimoNombreResultado
  EndIf
  ProcedureReturn GetFilePart(ruta)
EndProcedure
Procedure.s DestinoBinario(ruta.s,extension.s)
  ; El formato se decide al compilar: no se transforma el binario al guardarlo.
  If ruta="" Or (extension<>"so" And extension<>"elf") : ProcedureReturn "" : EndIf
  If GetExtensionPart(ruta)="" : ruta+"."+extension : EndIf
  If LCase(GetExtensionPart(ruta))<>extension : ProcedureReturn "" : EndIf
  ProcedureReturn ruta
EndProcedure
Procedure.s RutaLanzador(ruta.s)
  ProcedureReturn GetPathPart(ruta)+GetFilePart(ruta,#PB_FileSystem_NoExtension)+".sh"
EndProcedure
Procedure ActualizarExportacion()
  Protected confirmado.i=ResultadoConfirmado(), disponible.i, extension.s
  ; CONTRATO C120: no ofrecer descargas de resultados hasta que el listado confirme la seleccion; nunca reutilizar otro proyecto.
  disponible=Bool(SalidaDisponible() And Not hilo And refresco="")
  If confirmado
    extension=GetExtensionPart(GetGadgetText(#Ruta))
    SetGadgetText(#ConsolaArtefacto,"Resultado seleccionado: "+NombreExportacion()+" · "+GetGadgetItemText(#Lista,GetGadgetState(#Lista),2)+" bytes")
  Else
    If SalidaDisponible(): SetGadgetText(#ConsolaArtefacto,"Ultima compilacion: "+salidaNombre)
    Else: SetGadgetText(#ConsolaArtefacto,"Para obtener archivos, selecciona el .pb y pulsa Crear salida en el explorador.")
    EndIf
  EndIf
  DisableGadget(#ConsolaDescargar,Bool(Not disponible))
  DisableGadget(#ConsolaPaquete,Bool(Not disponible))
  SetGadgetText(#ConsolaExportacion,estadoExportacion)
EndProcedure
Procedure DescargarSeleccion(conLanzador.i,soloResultado.i)
  Protected ruta.s=GetGadgetText(#Ruta), destino.s, sugerencia.s, extension.s, filtro.s="Todos|*.*", lanzador.s, directorio.s
  If hilo Or Not vistaConfirmada Or proyectoVista<>Trim(GetGadgetText(#Proyecto)) Or origenVista="proyectos" Or ruta="" : ProcedureReturn : EndIf
  If soloResultado Or origenVista="resultado" Or conLanzador
    If Not ResultadoConfirmado() : ProcedureReturn : EndIf
    extension=GetExtensionPart(ruta)
    If conLanzador And extension<>"elf" : ProcedureReturn : EndIf
    filtro="Binario Linux ."+extension+"|*."+extension
  EndIf
  sugerencia=NombreExportacion()
  directorio=GetGadgetText(#LocalLista)
  If directorio="" : directorio=GetHomeDirectory() : EndIf
  If Right(directorio,1)<>"/" And Right(directorio,1)<>Chr(92)
    CompilerIf #PB_Compiler_OS=#PB_OS_Windows
      directorio+Chr(92)
    CompilerElse
      directorio+"/"
    CompilerEndIf
  EndIf
  destino=SaveFileRequester("Guardar archivo nuevo en Windows",directorio+sugerencia,filtro,0)
  If destino="" : ProcedureReturn : EndIf
  If extension<>""
    destino=DestinoBinario(destino,extension)
    If destino="" : MessageRequester("Formato de salida","El archivo generado es ."+extension+". Elige ese formato o vuelve a compilar con otro.") : ProcedureReturn : EndIf
  EndIf
  If FileSize(destino)<>-1 : MessageRequester("Descarga","Elige un archivo nuevo. No se sobrescriben archivos.") : ProcedureReturn : EndIf
  If conLanzador
    lanzador=RutaLanzador(destino)
    If TextoLanzador(GetFilePart(destino))="" Or FileSize(lanzador)<>-1 : MessageRequester("Lanzador","El nombre no es válido o ya existe el archivo .sh.") : ProcedureReturn : EndIf
  EndIf
  lanzadorPendiente="" : estadoExportacion="Descargando: "+destino
  Iniciar("descargar",destino)
  If hilo : lanzadorPendiente=lanzador : Else : estadoExportacion="Descarga no iniciada" : EndIf
  ActualizarExportacion()
EndProcedure
Procedure FinalizarExportacion(correcto.i)
  Protected lanzador.s=lanzadorPendiente, texto.s
  lanzadorPendiente=""
  ; CONTRATO C121: el lanzador solo se publica despues de la descarga verificada; si falla, conservar el binario y comunicar resultado parcial.
  If Not correcto Or FileSize(tarea\local)<0
    estadoExportacion="Descarga no confirmada. Consulta Actividad y diagnósticos."
  Else
    estadoExportacion="Guardado: "+tarea\local
    If lanzador<>""
      texto=TextoLanzador(GetFilePart(tarea\local))
      If CabeceraELF(tarea\local) And texto<>"" And EscribirTextoNuevo(lanzador,texto)
        estadoExportacion+" + "+GetFilePart(lanzador)
      Else
        estadoExportacion="Binario guardado; no se pudo crear el .sh. Usa Crear .sh local."
      EndIf
    EndIf
  EndIf
  Anotar(estadoExportacion)
EndProcedure
