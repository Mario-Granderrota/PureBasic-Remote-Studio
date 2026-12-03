XIncludeFile "Version.pbi"
#MaxArchivo=8*1024*1024
#MaxMensaje=12*1024*1024
#Raiz="/srv/pbremote/"
#Cache="/var/cache/pbremote/trabajos/"
#Reserva=512*1024*1024
Global peticion.i, respuesta.i, entrada.i, salida.i
Global errorTexto.s
Procedure.i Fallo(texto.s)
  errorTexto=texto
  ProcedureReturn #False
EndProcedure
Procedure.i ContarMiembros(obj.i)
  Protected total.i,i.i
  Select JSONType(obj)
    Case #PB_JSON_Object
      If ExamineJSONMembers(obj)
        While NextJSONMember(obj)
          total+1+ContarMiembros(JSONMemberValue(obj))
        Wend
      EndIf
    Case #PB_JSON_Array
      For i=0 To JSONArraySize(obj)-1
        total+ContarMiembros(GetJSONElement(obj,i))
      Next
  EndSelect
  ProcedureReturn total
EndProcedure
; Contrato N01: acotar profundidad y rechazar claves duplicadas y NUL antes de operar.
Procedure.i Analizar(texto.s)
  Protected *p=@texto,c.i,cadena.i,escape.i,prof.i,miembros.i,j.i,separadores.i,*fin=@texto+Len(texto)*2
  While PeekU(*p)
    c=PeekU(*p): *p+2
    If cadena
      If escape
        If c=117 And *p+8<=*fin And PeekS(*p,4,#PB_Unicode)="0000": ProcedureReturn 0: EndIf
        escape=0
      ElseIf c=92: escape=1
      ElseIf c=34: cadena=0
      EndIf
    Else
      Select c
        Case 34: cadena=1
        Case 123,91: prof+1: If prof>16: ProcedureReturn 0: EndIf
        Case 125,93: prof-1: If prof<0: ProcedureReturn 0: EndIf
        Case 45,48 To 57
          ; El protocolo usa enteros; rechazar decimales, exponentes y ceros iniciales.
          If c=45: c=PeekU(*p): *p+2: EndIf
          If c<48 Or c>57: ProcedureReturn 0: EndIf
          If c<>48
            Protected digitos.i=1
            While PeekU(*p)>=48 And PeekU(*p)<=57
              *p+2: digitos+1: If digitos>20: ProcedureReturn 0: EndIf
            Wend
          EndIf
          Select PeekU(*p)
            Case 9,10,13,32,44,125,93
            Default: ProcedureReturn 0
          EndSelect
        Case 58: miembros+1: If miembros>2048: ProcedureReturn 0: EndIf
        Case 44: separadores+1: If separadores>4096: ProcedureReturn 0: EndIf
      EndSelect
    EndIf
  Wend
  If cadena Or prof<>0: ProcedureReturn 0: EndIf
  j=ParseJSON(#PB_Any,texto)
  If j And ContarMiembros(JSONValue(j))<>miembros: FreeJSON(j): j=0: EndIf
  ProcedureReturn j
EndProcedure
Procedure.s Cadena(clave.s)
  Protected m=GetJSONMember(entrada,clave)
  If m And JSONType(m)=#PB_JSON_String: ProcedureReturn GetJSONString(m): EndIf
  ProcedureReturn ""
EndProcedure
Procedure.i EsCadena(clave.s)
  Protected m=GetJSONMember(entrada,clave)
  ProcedureReturn Bool(m And JSONType(m)=#PB_JSON_String)
EndProcedure
Procedure.i EsBooleano(clave.s)
  Protected m=GetJSONMember(entrada,clave)
  ProcedureReturn Bool(m And JSONType(m)=#PB_JSON_Boolean)
EndProcedure
Procedure.s Booleano(clave.s)
  ProcedureReturn Str(Bool(GetJSONBoolean(GetJSONMember(entrada,clave))))
EndProcedure
Procedure Texto(clave.s,valor.s)
  SetJSONString(AddJSONMember(salida,clave),valor)
EndProcedure
Procedure Numero(clave.s,valor.q)
  SetJSONInteger(AddJSONMember(salida,clave),valor)
EndProcedure
Procedure Logico(clave.s,valor.i)
  SetJSONBoolean(AddJSONMember(salida,clave),valor)
EndProcedure
Procedure.i Esquema(campos.s)
  Protected i.i,k.s
  If JSONObjectSize(entrada)<>2+CountString(campos," ")+Bool(campos<>""): ProcedureReturn #False: EndIf
  If campos<>""
    For i=1 To CountString(campos," ")+1
      k=StringField(campos,i," ")
      If Not GetJSONMember(entrada,k): ProcedureReturn #False: EndIf
    Next
  EndIf
  ProcedureReturn #True
EndProcedure
