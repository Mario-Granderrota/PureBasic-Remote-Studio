DeclareModule ZonaVista
  Structure Entrada
    nombre.s: tipo.s: tam.q: modificado.q: creado.q
    hayModificado.i: hayCreado.i
  EndStructure
  Declare.i LeerListado(objeto.i,List filas.Entrada())
  Declare Ordenar(List filas.Entrada(),criterio.i,descendente.i)
  Declare.s Fecha(valor.q,disponible.i,local.i)
  Declare.s Tamano(valor.q,tipo.s)
  Declare.s NombreVisible(valor.s)
EndDeclareModule
Module ZonaVista
  Procedure.i LeerEntero(objeto.i,clave.s,*valor.Quad)
    Protected miembro.i=GetJSONMember(objeto,clave)
    If Not miembro Or JSONType(miembro)<>#PB_JSON_Number: ProcedureReturn 0: EndIf
    *valor\q=GetJSONInteger(miembro)
    ProcedureReturn Bool(GetJSONDouble(miembro)=*valor\q)
  EndProcedure
  Procedure.i LeerListado(objeto.i,List filas.Entrada())
    Protected arr.i=GetJSONMember(objeto,"entradas"),i.i,e.i,m.i,nombre.s,tipo.s,tam.q,fecha.q
    Protected NewList nuevas.Entrada(): Protected NewMap nombres.i()
    ClearList(filas())
    If Not arr Or JSONType(arr)<>#PB_JSON_Array Or JSONArraySize(arr)>256: ProcedureReturn 0: EndIf
    For i=0 To JSONArraySize(arr)-1
      e=GetJSONElement(arr,i)
      If JSONType(e)<>#PB_JSON_Object: ProcedureReturn 0: EndIf
      m=GetJSONMember(e,"ruta"): If Not m Or JSONType(m)<>#PB_JSON_String: ProcedureReturn 0: EndIf
      nombre=GetJSONString(m)
      If nombre="" Or nombre="." Or nombre=".." Or FindString(nombre,"/") Or FindMapElement(nombres(),nombre): ProcedureReturn 0: EndIf
      AddMapElement(nombres(),nombre)
      m=GetJSONMember(e,"tipo"): If Not m Or JSONType(m)<>#PB_JSON_String: ProcedureReturn 0: EndIf
      tipo=GetJSONString(m)
      If tipo<>"carpeta" And tipo<>"archivo" And tipo<>"enlace" And tipo<>"especial": ProcedureReturn 0: EndIf
      If Not LeerEntero(e,"tam",@tam) Or tam<0: ProcedureReturn 0: EndIf
      AddElement(nuevas()): nuevas()\nombre=nombre: nuevas()\tipo=tipo: nuevas()\tam=tam
      If LeerEntero(e,"modificado",@fecha): nuevas()\modificado=fecha: nuevas()\hayModificado=1: EndIf
      If LeerEntero(e,"creado",@fecha): nuevas()\creado=fecha: nuevas()\hayCreado=1: EndIf
    Next
    ForEach nuevas(): AddElement(filas()): CopyStructure(@nuevas(),@filas(),Entrada): Next
    ProcedureReturn 1
  EndProcedure
  Procedure.i Comparar(*a.Entrada,*b.Entrada,criterio.i,descendente.i)
    Protected orden.i,uno.q,dos.q,hayUno.i=1,hayDos.i=1,ta.s,tb.s
    If Bool(*a\tipo="carpeta")<>Bool(*b\tipo="carpeta")
      If *a\tipo="carpeta": ProcedureReturn -1: Else: ProcedureReturn 1: EndIf
    EndIf
    Select criterio
      Case 1: uno=*a\modificado: dos=*b\modificado: hayUno=*a\hayModificado: hayDos=*b\hayModificado
      Case 2: uno=*a\creado: dos=*b\creado: hayUno=*a\hayCreado: hayDos=*b\hayCreado
      Case 3: uno=*a\tam: dos=*b\tam
      Case 4: ta=*a\tipo: tb=*b\tipo
      Default: ta=LCase(*a\nombre): tb=LCase(*b\nombre)
    EndSelect
    If hayUno<>hayDos
      If hayUno: ProcedureReturn -1: Else: ProcedureReturn 1: EndIf
    EndIf
    If criterio>=1 And criterio<=3
      If uno<dos: orden=-1: ElseIf uno>dos: orden=1: EndIf
    Else
      If ta<tb: orden=-1: ElseIf ta>tb: orden=1: EndIf
    EndIf
    If orden And descendente: orden=-orden: EndIf
    If orden=0
      ta=LCase(*a\nombre): tb=LCase(*b\nombre)
      If ta<tb: orden=-1: ElseIf ta>tb: orden=1
      ElseIf *a\nombre<*b\nombre: orden=-1: ElseIf *a\nombre>*b\nombre: orden=1: EndIf
    EndIf
    ProcedureReturn orden
  EndProcedure
  Procedure Ordenar(List filas.Entrada(),criterio.i,descendente.i)
    Protected total.i=ListSize(filas()),i.i,k.i,*actual.Entrada,Dim punteros.i(255),NewList ordenadas.Entrada()
    If total<2 Or total>256: ProcedureReturn: EndIf
    ForEach filas(): punteros(i)=@filas(): i+1: Next
    For i=1 To total-1
      *actual=punteros(i): k=i-1
      While k>=0
        If Comparar(punteros(k),*actual,criterio,descendente)<=0: Break: EndIf
        punteros(k+1)=punteros(k): k-1
      Wend
      punteros(k+1)=*actual
    Next
    For i=0 To total-1
      AddElement(ordenadas()): CopyStructure(punteros(i),@ordenadas(),Entrada)
    Next
    ClearList(filas())
    ForEach ordenadas(): AddElement(filas()): CopyStructure(@ordenadas(),@filas(),Entrada): Next
  EndProcedure
  Procedure.s Fecha(valor.q,disponible.i,local.i)
    Protected convertido.q=valor,texto.s
    If Not disponible: ProcedureReturn "No disponible": EndIf
    If local
      convertido=ConvertDate(valor,#PB_Date_LocalTime)
      If convertido=-1: ProcedureReturn "No disponible": EndIf
    EndIf
    texto=FormatDate("%dd/%mm/%yyyy %hh:%ii:%ss",convertido)
    If texto="": texto="No disponible": EndIf
    ProcedureReturn texto
  EndProcedure
  Procedure.s Tamano(valor.q,tipo.s)
    If tipo="carpeta": ProcedureReturn "—": EndIf
    If valor<1024: ProcedureReturn Str(valor)+" B": EndIf
    If valor<1048576: ProcedureReturn StrD(valor/1024.0,1)+" KiB": EndIf
    If valor<1073741824: ProcedureReturn StrD(valor/1048576.0,1)+" MiB": EndIf
    ProcedureReturn StrD(valor/1073741824.0,2)+" GiB"
  EndProcedure
  Procedure.s NombreVisible(valor.s)
    ProcedureReturn ReplaceString(ReplaceString(ReplaceString(valor,Chr(10)," [LF] "),Chr(13)," [CR] "),Chr(9)," [TAB] ")
  EndProcedure
EndModule
