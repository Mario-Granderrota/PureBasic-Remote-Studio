EnableExplicit
UseSHA2Fingerprint()
XIncludeFile "00_posix.pbi"
XIncludeFile "01_protocolo.pbi"
XIncludeFile "02_archivos.pbi"
XIncludeFile "03_operaciones.pbi"
Procedure LimpiarTrabajosFinalizados()
  Protected d.i=ExamineDirectory(#PB_Any,"/var/cache/pbremote/trabajos","trabajo-*"),n.s,r.s
  If Not d: ProcedureReturn: EndIf
  While NextDirectoryEntry(d)
    n=DirectoryEntryName(d): r="/var/cache/pbremote/trabajos/"+n
    If Left(n,8)="trabajo-" And tipo(r)=-1: borrar(r): EndIf
  Wend
  FinishDirectory(d)
EndProcedure
If ProgramParameter(0)="--revision": OpenConsole(): PrintN(#RevisionServidor): End: EndIf
; Contrato N03: un proceso por peticion, un bloqueo y una sola respuesta.
Define *buf=AllocateMemory(#MaxMensaje+1),n.i,texto.s,*codificado,ok.i,m.i,jDiagnostico.i,rDiagnostico.i,kDiagnostico.s
If Not *buf: End 1: EndIf
n=leer_trama(*buf,#MaxMensaje)
If n>=0
  texto=PeekS(*buf,-1,#PB_UTF8)
  *codificado=UTF8(texto)
  If *codificado And StringByteLength(texto,#PB_UTF8)=n And CompareMemory(*buf,*codificado,n): peticion=Analizar(texto): EndIf
  If *codificado: FreeMemory(*codificado): EndIf
EndIf
FreeMemory(*buf)
respuesta=CreateJSON(#PB_Any): salida=SetJSONObject(JSONValue(respuesta))
If peticion
  entrada=JSONValue(peticion)
  If JSONType(entrada)=#PB_JSON_Object
    m=GetJSONMember(entrada,"v")
    If m And JSONType(m)=#PB_JSON_Number And GetJSONDouble(m)=0 And EsCadena("op")
      If bloquear()
        If limpiar_temporales(): ok=Operar(): Else: errorTexto="Temporal inseguro": EndIf
        LimpiarTrabajosFinalizados()
      Else: errorTexto="Servidor ocupado": EndIf
    Else: errorTexto="Protocolo incompatible"
    EndIf
  EndIf
  FreeJSON(peticion)
EndIf
If Not ok
  ; Conservar solo diagnosticos tipados, nunca listados o datos parciales.
  jDiagnostico=CreateJSON(#PB_Any): rDiagnostico=SetJSONObject(JSONValue(jDiagnostico))
  For n=1 To 4
    kDiagnostico=StringField("codigo|registro|fase|error_posix",n,"|"): m=GetJSONMember(salida,kDiagnostico)
    If m
      Select JSONType(m)
        Case #PB_JSON_String: SetJSONString(AddJSONMember(rDiagnostico,kDiagnostico),GetJSONString(m))
        Case #PB_JSON_Number: SetJSONInteger(AddJSONMember(rDiagnostico,kDiagnostico),GetJSONInteger(m))
      EndSelect
    EndIf
  Next
  FreeJSON(respuesta): respuesta=jDiagnostico: salida=rDiagnostico
  If errorTexto="": errorTexto="Peticion no valida": EndIf
  Texto("mensaje",errorTexto)
EndIf
Numero("v",0): Logico("ok",ok)
texto=ComposeJSON(respuesta): FreeJSON(respuesta)
If StringByteLength(texto,#PB_UTF8)>=#MaxMensaje: texto=~"{\"v\":0,\"ok\":false,\"mensaje\":\"Respuesta demasiado grande\"}": EndIf
*buf=UTF8(texto): If Not *buf: End 1: EndIf
ok=enviar_trama(*buf,StringByteLength(texto,#PB_UTF8)): FreeMemory(*buf)
End Bool(Not ok)
