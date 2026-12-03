DeclareModule SDK
  UseModule Modelo
  Declare.i NumeroVersion(valor.s)
  Declare ActualizarSDK(*s.Solicitud, enviar.PuertoEnvio)
EndDeclareModule
Module SDK
  UseModule Modelo
Procedure.i PeticionSDK(*s.Solicitud, j.i, enviar.PuertoEnvio)
  Protected r.i, miembro.i, json.i
  *s\errorTransporte = ""
  json = Protocolo::Solicitar(*s,j,enviar)
  If Not json : ProcedureReturn 0 : EndIf
  r = JSONValue(json)
  If GetJSONBoolean(GetJSONMember(r,"ok")) : ProcedureReturn json : EndIf
  *s\errorTransporte = Protocolo::Cadena(r,"mensaje")
  FreeJSON(json)
  If *s\errorTransporte = "" : *s\errorTransporte = "Respuesta SDK no autorizada o inválida" : EndIf
  *s\respuesta = ""
  ProcedureReturn 0
EndProcedure
Procedure.i NuevoSDK(op.s, huella.s = "")
  Protected j.i = CreateJSON(#PB_Any), r.i
  If Not j : ProcedureReturn 0 : EndIf
  r = SetJSONObject(JSONValue(j))
  SetJSONInteger(AddJSONMember(r,"v"),0) : Protocolo::Agregar(r,"op",op)
  If huella <> "" : Protocolo::Agregar(r,"sha256",huella) : EndIf
  ProcedureReturn j
EndProcedure
Procedure.q OffsetSDK(j.i)
  Protected m.i = GetJSONMember(JSONValue(j),"offset")
  If m And JSONType(m) = #PB_JSON_Number
    If GetJSONDouble(m) = GetJSONInteger(m) : ProcedureReturn GetJSONInteger(m) : EndIf
  EndIf
  ProcedureReturn -1
EndProcedure
Procedure.i NumeroVersion(valor.s)
  Protected i.i, mayor.s, menor.s, letra.i
  If CountString(valor,".") <> 1 : ProcedureReturn -1 : EndIf
  mayor=StringField(valor,1,".") : menor=StringField(valor,2,".")
  If Len(mayor)<1 Or Len(mayor)>4 Or Len(menor)<1 Or Len(menor)>4 : ProcedureReturn -1 : EndIf
  For i=1 To Len(valor)
    letra=Asc(Mid(valor,i,1))
    If letra<>46 And (letra<48 Or letra>57) : ProcedureReturn -1 : EndIf
  Next
  ProcedureReturn Val(mayor)*10000 + Val(menor)
EndProcedure
Procedure ActualizarSDK(*s.Solicitud, enviar.PuertoEnvio)
  ; CONTRATO C33: paquete oficial local, consentimiento explícito, transferencia reanudable con huella global; jamás enviar credenciales comerciales.
  Protected f.i, tam.q, offset.q, nuevo.q, n.i, j.i, r.i, retorno.i, *datos, huella.s
  f = ReadFile(#PB_Any,*s\local)
  If Not f : *s\errorTransporte = "No se pudo abrir el paquete" : ProcedureReturn : EndIf
  tam = Lof(f)
  If tam <= 0 Or tam > 128*1024*1024 : CloseFile(f) : *s\errorTransporte = "Máximo 128 MiB por paquete" : ProcedureReturn : EndIf
  huella = LCase(FileFingerprint(*s\local,#PB_Cipher_SHA2,256))
  If Len(huella) <> 64 : CloseFile(f) : *s\errorTransporte = "No se pudo calcular SHA-256" : ProcedureReturn : EndIf
  j = NuevoSDK("sdk_iniciar",huella)
  If Not j : CloseFile(f) : *s\errorTransporte = "Sin memoria" : ProcedureReturn : EndIf
  SetJSONInteger(AddJSONMember(JSONValue(j),"tam"),tam)
  retorno = PeticionSDK(*s,j,enviar)
  If Not retorno : CloseFile(f) : ProcedureReturn : EndIf
  offset = OffsetSDK(retorno) : FreeJSON(retorno)
  If offset < 0 Or offset > tam : CloseFile(f) : *s\respuesta = "" : *s\errorTransporte = "Offset remoto inválido" : ProcedureReturn : EndIf
  *datos = AllocateMemory(2*1024*1024)
  If Not *datos : CloseFile(f) : *s\respuesta = "" : *s\errorTransporte = "Sin memoria" : ProcedureReturn : EndIf
  FileSeek(f,offset)
  While offset < tam
    n = tam-offset : If n > 2*1024*1024 : n = 2*1024*1024 : EndIf
    If ReadData(f,*datos,n) <> n : *s\errorTransporte = "Lectura de paquete incompleta" : Break : EndIf
    j = NuevoSDK("sdk_fragmento",huella)
    If Not j : *s\errorTransporte = "Sin memoria" : Break : EndIf
    r = JSONValue(j)
    SetJSONInteger(AddJSONMember(r,"offset"),offset)
    Protocolo::Agregar(r,"datos",Base64Encoder(*datos,n))
    Protocolo::Agregar(r,"huella",Fingerprint(*datos,n,#PB_Cipher_SHA2,256))
    retorno = PeticionSDK(*s,j,enviar)
    If Not retorno : Break : EndIf
    nuevo = OffsetSDK(retorno) : FreeJSON(retorno)
    If nuevo <> offset+n : *s\errorTransporte = "Confirmación de fragmento incorrecta" : Break : EndIf
    offset = nuevo
    ; CONTRATO C68: el SDK comunica progreso confirmado mediante callback opcional; nunca toca gadgets ni eventos de interfaz.
    If *s\avance : *s\avance(offset*100/tam) : EndIf
  Wend
  CloseFile(f) : FreeMemory(*datos)
  If *s\errorTransporte <> "" Or offset <> tam : *s\respuesta = "" : ProcedureReturn : EndIf
  If *s\avance : *s\avance(101) : EndIf
  j = NuevoSDK("sdk_instalar",huella)
  If Not j : *s\respuesta = "" : *s\errorTransporte = "Sin memoria" : ProcedureReturn : EndIf
  SetJSONBoolean(AddJSONMember(JSONValue(j),"corregir"),*s\corregir)
  retorno = PeticionSDK(*s,j,enviar)
  If retorno
    ; CONTRATO C111: no presentar una actualizacion como correcta si el servidor no confirma la identidad exacta y version del SDK activo.
    r=JSONValue(retorno)
    j=GetJSONMember(r,"correccion")
    If Protocolo::Cadena(r,"activo")<>huella Or NumeroVersion(Protocolo::Cadena(r,"version"))<0 Or Not j Or JSONType(j)<>#PB_JSON_Boolean
      *s\respuesta="" : *s\errorTransporte="Confirmación SDK incoherente; consulta el estado antes de reintentar"
    EndIf
    FreeJSON(retorno)
  EndIf
EndProcedure
EndModule
