; Cliente de consola: comparte exactamente el transporte y las operaciones del cliente gráfico.
EnableExplicit
UseSHA2Fingerprint()
XIncludeFile "12_nucleo.pbi"
UseModule Modelo
Define tarea.Solicitud

; CONTRATO C84: el limite de la CLI admite los manifiestos maximos del protocolo; el perfil conserva un limite separado y pequeno.
#MaxPeticionCLI = 1024 * 1024
#MaxPerfilCLI = Perfil::#MaxPerfil

Procedure EmitirCLI(codigo.i, fase.s, mensaje.s, detalle.i = 0)
  Protected j.i, r.i, miembro.i, texto.s, *datos, total.i, pos.i, n.i
  j = CreateJSON(#PB_Any)
  If Not j : End 70 : EndIf
  r = SetJSONObject(JSONValue(j))
  SetJSONInteger(AddJSONMember(r,"api"),1)
  SetJSONInteger(AddJSONMember(r,"codigo_salida"),codigo)
  SetJSONBoolean(AddJSONMember(r,"ok"),Bool(codigo=0))
  Protocolo::Agregar(r,"fase",fase) : Protocolo::Agregar(r,"mensaje",mensaje)
  texto = ComposeJSON(j)
  If detalle
    ; Ambos objetos han sido serializados por la biblioteca JSON, sin insertar texto de diagnóstico sin escapar.
    texto = Left(texto,Len(texto)-1) + ~",\"resultado\":" + ComposeJSON(detalle) + "}"
  EndIf
  texto + Chr(10)
  ; CONTRATO C54: stdout contiene una sola respuesta JSON UTF-8, sin mensajes de interfaz ni datos binarios incrustados.
  *datos = UTF8(texto) : total = StringByteLength(texto,#PB_UTF8)
  If Not *datos : End 70 : EndIf
  While pos < total
    n = WriteConsoleData(*datos+pos,total-pos)
    If n <= 0 : FreeMemory(*datos) : End 70 : EndIf
    pos + n
  Wend
  FreeMemory(*datos) : FreeJSON(j)
  End codigo
EndProcedure

Procedure.i LeerCLI(ruta.s, limite.i = #MaxPeticionCLI)
  Protected j.i,f.i,tam.q,*datos,n.i,offset.i,texto.s
  f=ReadFile(#PB_Any,ruta) : If Not f : EmitirCLI(2,"entrada","Archivo JSON inexistente") : EndIf
  tam=Lof(f) : If tam<=0 Or tam>limite : CloseFile(f) : EmitirCLI(2,"entrada","Archivo JSON vacío o demasiado grande") : EndIf
  *datos=AllocateMemory(tam+1) : If Not *datos : CloseFile(f) : EmitirCLI(70,"interno","Sin memoria") : EndIf
  n=ReadData(f,*datos,tam+1) : CloseFile(f)
  If n=tam
    If tam>=3 And PeekA(*datos)=$EF And PeekA(*datos+1)=$BB And PeekA(*datos+2)=$BF : offset=3 : EndIf
    texto=Archivos::TextoUTF8(*datos+offset,tam-offset)
  EndIf
  FreeMemory(*datos) : j=Protocolo::Analizar(texto)
  If Not j : EmitirCLI(2,"entrada","JSON no válido") : EndIf
  If JSONType(JSONValue(j)) <> #PB_JSON_Object : EmitirCLI(2,"entrada","Se esperaba un objeto JSON") : EndIf
  ProcedureReturn j
EndProcedure
Procedure.i PermitidoCLI(valor.s, campos.s)
  Protected i.i
  For i=1 To CountString(campos,"|")+1
    If valor=StringField(campos,i,"|") : ProcedureReturn #True : EndIf
  Next
  ProcedureReturn #False
EndProcedure
Procedure CamposCLI(obj.i, campos.s)
  If ExamineJSONMembers(obj)
    While NextJSONMember(obj)
      If Not PermitidoCLI(JSONMemberKey(obj),campos)
        EmitirCLI(2,"entrada","Campo no autorizado: "+JSONMemberKey(obj))
      EndIf
    Wend
  EndIf
EndProcedure
Procedure.i CampoCLI(obj.i, clave.s, tipo.i)
  Protected m.i=GetJSONMember(obj,clave)
  If Not m : EmitirCLI(2,"entrada","Falta el campo "+clave) : EndIf
  If JSONType(m)<>tipo : EmitirCLI(2,"entrada","Tipo incorrecto: "+clave) : EndIf
  ProcedureReturn m
EndProcedure
Procedure.s TextoCLI(obj.i, clave.s)
  Protected valor.s=GetJSONString(CampoCLI(obj,clave,#PB_JSON_String))
  If valor="" : EmitirCLI(2,"entrada","Campo vacío: "+clave) : EndIf
  ProcedureReturn valor
EndProcedure
Procedure.i EnteroCLI(obj.i, clave.s)
  Protected m.i=CampoCLI(obj,clave,#PB_JSON_Number), valor.q=GetJSONInteger(m)
  If GetJSONDouble(m)<>valor Or valor<0 Or valor>65535 : EmitirCLI(2,"entrada","Entero fuera de rango: "+clave) : EndIf
  ProcedureReturn valor
EndProcedure
Procedure SolicitudCLI(obj.i, *s.Solicitud)
  Protected campos.s="api|op", op.s, m.i, h.i, clave.s, valor.s, regexSha.i
  If EnteroCLI(obj,"api")<>1 : EmitirCLI(2,"entrada","API incompatible") : EndIf
  op=TextoCLI(obj,"op") : *s\op=op
  ; CONTRATO C55: la automatización admite solo operaciones enumeradas; no instala SDK, no concede privilegios ni ejecuta comandos arbitrarios.
  Select op
    Case "estado", "proyectos", "sdk_estado"
    Case "crear", "listar", "resultados", "huellas"
      campos+"|proyecto"
    Case "subir"
      campos+"|proyecto|ruta|local|anterior"
    Case "descargar"
      campos+"|proyecto|ruta|local|origen"
    Case "compilar", "compilar_verificado"
      campos+"|proyecto|ruta|motor|formato|hilos|optimizar"
      If op="compilar_verificado" : campos+"|manifiesto" : EndIf
    Case "ejecutar"
      campos+"|proyecto|ruta|autorizar"
    Default : EmitirCLI(2,"entrada","Operación no autorizada")
  EndSelect
  CamposCLI(obj,campos)
  If FindString(campos,"|proyecto") : *s\proyecto=TextoCLI(obj,"proyecto") : EndIf
  If FindString(campos,"|ruta") : *s\ruta=TextoCLI(obj,"ruta") : EndIf
  If FindString(campos,"|local") : *s\local=TextoCLI(obj,"local") : EndIf
  regexSha=CreateRegularExpression(#PB_Any,"^[0-9a-f]{64}$")
  If Not regexSha : EmitirCLI(70,"interno","No se pudo preparar la validación") : EndIf
  If op="subir"
    m=GetJSONMember(obj,"anterior")
    If m
      *s\anterior=GetJSONString(CampoCLI(obj,"anterior",#PB_JSON_String))
      If *s\anterior<>"" And Not MatchRegularExpression(regexSha,*s\anterior) : EmitirCLI(2,"entrada","Huella anterior inválida") : EndIf
    EndIf
  ElseIf op="descargar"
    *s\origen=TextoCLI(obj,"origen")
    If *s\origen<>"proyecto" And *s\origen<>"resultado" : EmitirCLI(2,"entrada","Origen no válido") : EndIf
  ElseIf op="compilar" Or op="compilar_verificado"
    *s\motor=TextoCLI(obj,"motor") : *s\formato=TextoCLI(obj,"formato")
    If *s\motor<>"c" And *s\motor<>"asm" : EmitirCLI(2,"entrada","Backend no válido") : EndIf
    If Not PermitidoCLI(*s\formato,"consola|gui|so|check") : EmitirCLI(2,"entrada","Formato no válido") : EndIf
    *s\hilos=GetJSONBoolean(CampoCLI(obj,"hilos",#PB_JSON_Boolean))
    *s\optimizar=GetJSONBoolean(CampoCLI(obj,"optimizar",#PB_JSON_Boolean))
    If op="compilar_verificado"
      m=CampoCLI(obj,"manifiesto",#PB_JSON_Object)
      If Not ExamineJSONMembers(m) : EmitirCLI(2,"entrada","Manifiesto vacío") : EndIf
      While NextJSONMember(m)
        clave=JSONMemberKey(m) : valor=TextoCLI(m,clave)
        If Not MatchRegularExpression(regexSha,valor) : EmitirCLI(2,"entrada","Huella inválida en manifiesto") : EndIf
        *s\manifiesto(clave)=valor
        If MapSize(*s\manifiesto())>1024 : EmitirCLI(2,"entrada","Manifiesto demasiado grande") : EndIf
      Wend
      If MapSize(*s\manifiesto())=0 : EmitirCLI(2,"entrada","Manifiesto vacío") : EndIf
    EndIf
  ElseIf op="ejecutar"
    ; CONTRATO C56: una prueba de ejecución requiere consentimiento explícito en la solicitud y conserva el aislamiento remoto.
    If Not GetJSONBoolean(CampoCLI(obj,"autorizar",#PB_JSON_Boolean)) : EmitirCLI(2,"entrada","Ejecución no autorizada") : EndIf
  EndIf
  FreeRegularExpression(regexSha)
EndProcedure

If Not OpenConsole() : End 70 : EndIf
If CountProgramParameters()=1 And ProgramParameter(0)="--capacidades"
  Define capacidades.i=ParseJSON(#PB_Any,~"{\"version\":\"0.5.5\",\"protocolo_remoto\":0,\"operaciones\":[\"estado\",\"proyectos\",\"crear\",\"listar\",\"huellas\",\"subir\",\"descargar\",\"compilar\",\"compilar_verificado\",\"resultados\",\"ejecutar\",\"sdk_estado\"]}")
  EmitirCLI(0,"capacidades","API local 1",capacidades)
EndIf
If CountProgramParameters()<>2 : EmitirCLI(2,"entrada","Uso: pbremote-cli conexion.json solicitud.json | --capacidades") : EndIf
Define errorPerfil.s=Perfil::Leer(ProgramParameter(0),@tarea)
If errorPerfil<>"" : EmitirCLI(2,"entrada",errorPerfil) : EndIf
Define js.i=LeerCLI(ProgramParameter(1)), m.i, jResultado.i, rResultado.i
SolicitudCLI(JSONValue(js),@tarea) : FreeJSON(js)
Servicio::Trabajar(@tarea)
If tarea\respuesta="" Or tarea\errorTransporte<>"" : EmitirCLI(3,"transporte",tarea\errorTransporte) : EndIf
jResultado=ParseJSON(#PB_Any,tarea\respuesta)
If Not jResultado : EmitirCLI(3,"transporte","respuesta inválida") : EndIf
rResultado=JSONValue(jResultado)
m=GetJSONMember(rResultado,"ok")
If Not m : EmitirCLI(3,"transporte","respuesta sin estado") : EndIf
If Not GetJSONBoolean(m) : EmitirCLI(4,"rechazo",Protocolo::Cadena(rResultado,"mensaje"),jResultado) : EndIf
; CONTRATO C57: un retorno de compilación o ejecución distinto de cero nunca se comunica como éxito al orquestador.
If tarea\op="compilar" Or tarea\op="compilar_verificado" Or tarea\op="ejecutar"
  m=GetJSONMember(rResultado,"codigo")
  If Not m Or JSONType(m)<>#PB_JSON_Number : EmitirCLI(3,"transporte","Falta retorno remoto",jResultado) : EndIf
  If GetJSONDouble(m)<>GetJSONInteger(m) : EmitirCLI(3,"transporte","Retorno remoto no entero",jResultado) : EndIf
  If GetJSONInteger(m)<>0 : EmitirCLI(5,tarea\op,Protocolo::Cadena(rResultado,"mensaje"),jResultado) : EndIf
EndIf
EmitirCLI(0,tarea\op,Protocolo::Cadena(rResultado,"mensaje"),jResultado)
