DeclareModule Protocolo
  UseModule Modelo
  Declare.i Analizar(texto.s)
  Declare.i ListadoValido(arr.i, op.s)
  Declare.i Validar(*s.Solicitud)
  Declare.s Cadena(obj.i, clave.s)
  Declare Agregar(obj.i, clave.s, valor.s)
  Declare.i Solicitar(*s.Solicitud, j.i, enviar.PuertoEnvio)
EndDeclareModule
Module Protocolo
  UseModule Modelo
  Declare.i Validar(*s.Solicitud)
Procedure.i ContarMiembros(obj.i)
  Protected total.i,i.i
  Select JSONType(obj)
    Case #PB_JSON_Object
      total=JSONObjectSize(obj) : If ExamineJSONMembers(obj) : While NextJSONMember(obj) : total+ContarMiembros(JSONMemberValue(obj)) : Wend : EndIf
    Case #PB_JSON_Array
      For i=0 To JSONArraySize(obj)-1 : total+ContarMiembros(GetJSONElement(obj,i)) : Next
  EndSelect
  ProcedureReturn total
EndProcedure
Procedure.i Analizar(texto.s)
  ; CONTRATO C90: acotar profundidad antes del parser y rechazar claves duplicadas, incluso si ParseJSON las fusiona.
  Protected *p= @texto,*fin=@texto+Len(texto)*2,c.i,cadena.i,escape.i,prof.i,miembros.i,j.i
  While PeekU(*p)
    c=PeekU(*p) : *p+2
    If cadena
      If escape
        ; CONTRATO C91: un NUL escapado tambien se rechaza; PureBasic trunca cadenas que contienen este caracter.
        If c=117 And *p+8<=*fin : If PeekS(*p,4,#PB_Unicode)="0000" : ProcedureReturn 0 : EndIf : EndIf
        escape=0
      ElseIf c=92 : escape=1 : ElseIf c=34 : cadena=0 : EndIf
    Else
      Select c
        Case 34 : cadena=1
        Case 123,91 : prof+1 : If prof>64 : ProcedureReturn 0 : EndIf
        Case 125,93 : prof-1 : If prof<0 : ProcedureReturn 0 : EndIf
        Case 58 : miembros+1
      EndSelect
    EndIf
  Wend
  If cadena Or prof<>0 : ProcedureReturn 0 : EndIf
  j=ParseJSON(#PB_Any,texto)
  If j And ContarMiembros(JSONValue(j))<>miembros : FreeJSON(j) : j=0 : EndIf
  ProcedureReturn j
EndProcedure
Procedure.s Cadena(obj.i, clave.s)
  Protected miembro.i = GetJSONMember(obj, clave)
  If miembro And JSONType(miembro) = #PB_JSON_String
    ProcedureReturn GetJSONString(miembro)
  EndIf
  ProcedureReturn ""
EndProcedure
Procedure.i ListadoValido(arr.i, op.s)
  ; CONTRATO C103: validar todo el listado antes de publicarlo en GUI o CLI; no aceptar filas incompletas ni ambiguas.
  Protected i.i,e.i,m.i,ruta.s,tipo.s,tam.q
  NewMap vistos.i()
  If Not arr Or JSONType(arr)<>#PB_JSON_Array : ProcedureReturn #False : EndIf
  If JSONArraySize(arr)>1024 : ProcedureReturn #False : EndIf
  For i=0 To JSONArraySize(arr)-1
    e=GetJSONElement(arr,i)
    If JSONType(e)<>#PB_JSON_Object : ProcedureReturn #False : EndIf
    ruta=Cadena(e,"ruta") : tipo=Cadena(e,"tipo")
    If ruta="" Or Len(ruta)>512 Or FindString(ruta,Chr(10)) Or FindString(ruta,Chr(13)) : ProcedureReturn #False : EndIf
    If FindMapElement(vistos(),LCase(ruta)) : ProcedureReturn #False : EndIf
    vistos(LCase(ruta))=1
    If tipo<>"archivo" And tipo<>"carpeta" : ProcedureReturn #False : EndIf
    If op="proyectos" And tipo<>"carpeta" : ProcedureReturn #False : EndIf
    m=GetJSONMember(e,"tam")
    If Not m Or JSONType(m)<>#PB_JSON_Number : ProcedureReturn #False : EndIf
    tam=GetJSONInteger(m)
    If tam<0 Or tam>#MaxArchivo Or GetJSONDouble(m)<>tam Or (tipo="carpeta" And tam<>0) : ProcedureReturn #False : EndIf
  Next
  ProcedureReturn #True
EndProcedure
Procedure Agregar(obj.i, clave.s, valor.s)
  SetJSONString(AddJSONMember(obj, clave), valor)
EndProcedure
Procedure.i Solicitar(*s.Solicitud, j.i, enviar.PuertoEnvio)
  ; CONTRATO C79: el adaptador recibe configuración de conexión, diagnóstico y mensaje serializado; no recibe el contexto de dominio.
  Protected canal.Canal, texto.s
  canal\ip=*s\ip : canal\puerto=*s\puerto : canal\clave=*s\clave : canal\hosts=*s\hosts
  *s\respuesta="" : *s\errorTransporte=""
  If Not enviar
    FreeJSON(j) : *s\errorTransporte="Puerto de envío no configurado" : ProcedureReturn 0
  EndIf
  texto=ComposeJSON(j)
  If StringByteLength(texto,#PB_UTF8) >= #MaxMensaje
    FreeJSON(j) : *s\errorTransporte="Petición demasiado grande" : ProcedureReturn 0
  EndIf
  *s\respuesta=enviar(texto,@canal)
  *s\errorTransporte=canal\errorTransporte
  FreeJSON(j)
  ProcedureReturn Validar(*s)
EndProcedure
Procedure.i Validar(*s.Solicitud)
  ; CONTRATO C75: la envoltura de respuesta tiene un único validador de versión y tipo; el llamador libera el JSON devuelto.
  Protected j.i, r.i, miembro.i
  If *s\respuesta = "" Or *s\errorTransporte <> "" : *s\respuesta = "" : ProcedureReturn 0 : EndIf
  If StringByteLength(*s\respuesta,#PB_UTF8) >= #MaxMensaje
    *s\respuesta="" : *s\errorTransporte="Respuesta demasiado grande" : ProcedureReturn 0
  EndIf
  j = Analizar(*s\respuesta)
  If Not j : *s\errorTransporte = "Respuesta JSON no válida" : *s\respuesta = "" : ProcedureReturn 0 : EndIf
  r = JSONValue(j)
  If JSONType(r) <> #PB_JSON_Object : FreeJSON(j) : *s\respuesta = "" : *s\errorTransporte = "Respuesta no válida" : ProcedureReturn 0 : EndIf
  miembro = GetJSONMember(r,"v")
  If Not miembro Or JSONType(miembro) <> #PB_JSON_Number Or GetJSONDouble(miembro) <> 0 : FreeJSON(j) : *s\respuesta = "" : *s\errorTransporte = "Protocolo incompatible" : ProcedureReturn 0 : EndIf
  miembro = GetJSONMember(r,"ok")
  If Not miembro Or JSONType(miembro) <> #PB_JSON_Boolean : FreeJSON(j) : *s\respuesta = "" : *s\errorTransporte = "Respuesta sin estado válido" : ProcedureReturn 0 : EndIf
  ProcedureReturn j
EndProcedure
EndModule
