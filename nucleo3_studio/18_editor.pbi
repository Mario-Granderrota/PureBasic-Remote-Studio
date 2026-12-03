; Edicion ligera UTF-8. La huella original impide perder cambios ajenos.
Global ventanaEditor.i, campoEditor.i, guardarEditor.i, estadoEditor.i
Global editorProyecto.s,editorRuta.s,editorHuella.s,editorOriginal.s,editorConexion.s,editorSalto.s,editorBOM.i
Procedure.s IdentidadConexion()
  ProcedureReturn Trim(GetGadgetText(#Ip))+Chr(10)+GetGadgetText(#Puerto)+Chr(10)+GetGadgetText(#Clave)+Chr(10)+GetGadgetText(#Hosts)
EndProcedure
Procedure.s NormalizarTexto(texto.s)
  ProcedureReturn ReplaceString(ReplaceString(texto,#CRLF$,#LF$),#CR$,#LF$)
EndProcedure
Procedure.i EditorModificado()
  If ventanaEditor And IsWindow(ventanaEditor)
    ProcedureReturn Bool(NormalizarTexto(GetGadgetText(campoEditor))<>editorOriginal)
  EndIf
  ProcedureReturn #False
EndProcedure
Procedure.i CerrarEditor()
  If EditorModificado()
    If MessageRequester("Cambios pendientes","Hay cambios sin guardar en "+editorRuta+". ¿Descartarlos?",#PB_MessageRequester_YesNo)<>#PB_MessageRequester_Yes: ProcedureReturn #False: EndIf
  EndIf
  If ventanaEditor And IsWindow(ventanaEditor): CloseWindow(ventanaEditor): EndIf
  ventanaEditor=0: editorHuella="": ProcedureReturn #True
EndProcedure
Procedure AbrirEditorRemoto()
  Protected fila.i=GetGadgetState(#Lista)
  If hilo Or Not vistaConfirmada Or origenVista<>"proyecto" Or fila<0: ProcedureReturn: EndIf
  If GetGadgetItemText(#Lista,fila,1)<>"archivo": ProcedureReturn: EndIf
  If Not CerrarEditor(): ProcedureReturn: EndIf
  SetGadgetText(#Ruta,RutaFila(fila)): Iniciar("leer_texto")
EndProcedure
Procedure MostrarEditor(r.i)
  Protected tam.i,datos.s=Protocolo::Cadena(r,"datos"),*buf,texto.s,huella.s=Protocolo::Cadena(r,"sha256"),m.i,n.i,resto.s
  m=GetJSONMember(r,"tam")
  If Not m Or JSONType(m)<>#PB_JSON_Number: ProcedureReturn: EndIf
  tam=GetJSONInteger(m)
  If tam<0 Or tam>1024*1024 Or GetJSONDouble(m)<>tam: MessageRequester("Editor","El editor ligero admite archivos UTF-8 de hasta 1 MiB."): ProcedureReturn: EndIf
  *buf=AllocateMemory(tam+4): If Not *buf: ProcedureReturn: EndIf
  n=Base64Decoder(datos,*buf,tam+1)
  If datos="": n=0: EndIf
  If n<>tam Or Base64Encoder(*buf,tam)<>datos Or LCase(Fingerprint(*buf,tam,#PB_Cipher_SHA2,256))<>huella
    FreeMemory(*buf): MessageRequester("Editor","La descarga no supera la verificacion de integridad."): ProcedureReturn
  EndIf
  texto=Archivos::TextoUTF8(*buf,tam): FreeMemory(*buf)
  If tam>0 And texto="": MessageRequester("Editor","No es texto UTF-8 valido o contiene NUL. No se convierte ni modifica."): ProcedureReturn: EndIf
  editorBOM=Bool(Left(texto,1)=Chr($FEFF)): If editorBOM: texto=Mid(texto,2): EndIf
  editorSalto=#LF$
  resto=ReplaceString(texto,#CRLF$,"")
  If FindString(texto,#CRLF$)
    If FindString(resto,#CR$) Or FindString(resto,#LF$): MessageRequester("Editor","El archivo mezcla finales de linea. Usa el IDE para normalizarlo antes de editar aqui."): ProcedureReturn: EndIf
    editorSalto=#CRLF$
  ElseIf FindString(texto,#CR$)
    MessageRequester("Editor","Finales CR antiguos no admitidos en el editor ligero."): ProcedureReturn
  EndIf
  editorOriginal=NormalizarTexto(texto): editorProyecto=tarea\proyecto: editorRuta=tarea\ruta: editorHuella=huella: editorConexion=IdentidadConexion()
  ventanaEditor=OpenWindow(#PB_Any,0,0,850,590,"Editar VPS: "+editorProyecto+" / "+editorRuta,#PB_Window_SystemMenu|#PB_Window_ScreenCentered|#PB_Window_SizeGadget,WindowID(0))
  If Not ventanaEditor: ProcedureReturn: EndIf
  campoEditor=EditorGadget(#PB_Any,10,10,830,500)
  SetGadgetText(campoEditor,editorOriginal)
  guardarEditor=ButtonGadget(#PB_Any,10,520,160,30,"Guardar en el VPS")
  estadoEditor=TextGadget(#PB_Any,180,524,650,55,"UTF-8 · se conservan BOM y finales de linea · SHA-256 verificado")
  WindowBounds(ventanaEditor,500,350,#PB_Ignore,#PB_Ignore)
EndProcedure
Procedure GuardarEditorRemoto()
  If hilo Or Not ventanaEditor: ProcedureReturn: EndIf
  If IdentidadConexion()<>editorConexion: MessageRequester("Editor","La conexion ha cambiado. Recupera el perfil original antes de guardar."): ProcedureReturn: EndIf
  If Not EditorModificado(): SetGadgetText(estadoEditor,"Sin cambios pendientes"): ProcedureReturn: EndIf
  Iniciar("guardar_texto")
EndProcedure
Procedure EditorGuardado(r.i)
  editorHuella=Protocolo::Cadena(r,"sha256")
  editorOriginal=NormalizarTexto(GetGadgetText(campoEditor))
  SetGadgetText(estadoEditor,"Guardado y confirmado por el VPS. SHA-256: "+editorHuella)
EndProcedure
