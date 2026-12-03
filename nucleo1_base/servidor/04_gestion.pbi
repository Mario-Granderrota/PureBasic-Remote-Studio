; Revisiones incluyen nombres, directorios vacios, contenidos y resultados del proyecto.
Procedure.s RevisionArbol(ruta.s)
  Protected texto.s,h.s,*p
  If tipo(ruta)=-2: ProcedureReturn "ausente": EndIf
  If tipo(ruta)>=0: ProcedureReturn Hash(ruta): EndIf
  If Not Inventariar(ruta+"/"): ProcedureReturn "": EndIf
  texto="directorio"+Chr(10)
  ForEach inventario()
    h="carpeta"
    If inventario()\tam>=0
      h=Hash(ruta+"/"+inventario()\ruta)
      If Not HuellaValida(h): ProcedureReturn "": EndIf
    EndIf
    texto+inventario()\ruta+Chr(9)+h+Chr(10)
  Next
  *p=UTF8(texto): If Not *p: ProcedureReturn "": EndIf
  h=LCase(Fingerprint(*p,StringByteLength(texto,#PB_UTF8),#PB_Cipher_SHA2,256)): FreeMemory(*p)
  ProcedureReturn h
EndProcedure
Procedure.i Gestionar(base.s,resultados.s,op.s)
  Protected ambito.s=Cadena("ambito"),ruta.s=Cadena("ruta"),origen.s,segundo.s,nuevo.s,destino.s,dos.s,revision.s,h.s,*p
  If Not EsCadena("ambito") Or Not EsCadena("ruta"): ProcedureReturn Fallo("Gestion invalida"): EndIf
  Select ambito
    Case "proyecto"
      If ruta<>"": ProcedureReturn Fallo("Ruta de proyecto no vacia"): EndIf
      origen=base: segundo=resultados
    Case "fuente","resultado"
      origen=base: If ambito="resultado": origen=resultados: EndIf
      If Not Segura(origen,ruta): ProcedureReturn 0: EndIf
      origen+"/"+ruta
    Default: ProcedureReturn Fallo("Ambito invalido")
  EndSelect
  If tipo(origen)<-1: ProcedureReturn Fallo("Elemento inexistente o inseguro"): EndIf
  revision=RevisionArbol(origen): If revision="": ProcedureReturn Fallo("No se pudo revisar el elemento"): EndIf
  If segundo<>""
    h=RevisionArbol(segundo): If h="": ProcedureReturn Fallo("Resultados inseguros"): EndIf
    revision+":"+h
  EndIf
  *p=UTF8(revision): If Not *p: ProcedureReturn Fallo("Sin memoria"): EndIf
  revision=LCase(Fingerprint(*p,StringByteLength(revision,#PB_UTF8),#PB_Cipher_SHA2,256)): FreeMemory(*p)
  If op="revision": Texto("revision",revision): ProcedureReturn 1: EndIf
  If Not EsCadena("revision") Or Cadena("revision")<>revision: ProcedureReturn Fallo("El elemento ha cambiado; vuelve a revisarlo"): EndIf
  If op="borrar"
    If Not borrar(origen): ProcedureReturn Fallo("Borrado incompleto; actualiza el listado"): EndIf
    If segundo<>"" And tipo(segundo)<>-2
      If Not borrar(segundo): ProcedureReturn Fallo("Fuentes borradas; no se pudieron borrar todos los resultados"): EndIf
    EndIf
    Texto("mensaje","Elemento eliminado definitivamente"): ProcedureReturn 1
  EndIf
  nuevo=Cadena("nuevo")
  If Not EsCadena("nuevo") Or Not Nombre(nuevo): ProcedureReturn Fallo("Nombre nuevo invalido"): EndIf
  destino=GetPathPart(origen)+nuevo
  ; Validar colisiones sin distinguir mayusculas; cambio solo de caja requiere nombre intermedio.
  If Not Segura(RTrim(GetPathPart(origen),"/"),nuevo) Or tipo(destino)<>-2: ProcedureReturn Fallo("Nombre de destino existente o ambiguo"): EndIf
  If segundo<>""
    dos=GetPathPart(segundo)+nuevo
    If Not Segura(RTrim(GetPathPart(segundo),"/"),nuevo) Or tipo(dos)<>-2: ProcedureReturn Fallo("Resultados de destino existentes"): EndIf
  EndIf
  If Not mover(origen,destino): ProcedureReturn Fallo("No se pudo renombrar"): EndIf
  If segundo<>"" And tipo(segundo)<>-2 And Not mover(segundo,dos)
    If Not mover(destino,origen): ProcedureReturn Fallo("Renombrado parcial; revisa ambos nombres"): EndIf
    ProcedureReturn Fallo("No se pudieron renombrar los resultados; fuentes restauradas")
  EndIf
  Texto("mensaje","Nombre cambiado"): ProcedureReturn 1
EndProcedure
Procedure.i OperarGrafico()
  Protected texto.s=ComposeJSON(peticion),*envio=UTF8(texto),*buf,n.i,j.i,r.i,m.i,k.s
  If StringByteLength(texto,#PB_UTF8)>4095
    If *envio: FreeMemory(*envio): EndIf
    ProcedureReturn Fallo("Peticion del visor excesiva")
  EndIf
  If Not *envio: ProcedureReturn Fallo("Sin memoria"): EndIf
  *buf=AllocateMemory(#MaxMensaje+1)
  If Not *buf: FreeMemory(*envio): ProcedureReturn Fallo("Sin memoria"): EndIf
  n=grafico(*envio,StringByteLength(texto,#PB_UTF8),*buf,#MaxMensaje): FreeMemory(*envio)
  If n>=0: j=Analizar(PeekS(*buf,-1,#PB_UTF8)): EndIf
  FreeMemory(*buf)
  If Not j: ProcedureReturn Fallo("Visor no disponible; instala e inicia pbremote-gui.service en Debian"): EndIf
  r=JSONValue(j): m=GetJSONMember(r,"ok")
  If Not m Or JSONType(m)<>#PB_JSON_Boolean Or Not GetJSONBoolean(m)
    m=GetJSONMember(r,"mensaje"): If m And JSONType(m)=#PB_JSON_String: errorTexto=GetJSONString(m): Else: errorTexto="Respuesta del visor invalida": EndIf
    FreeJSON(j): ProcedureReturn 0
  EndIf
  If ExamineJSONMembers(r)
    While NextJSONMember(r)
      k=JSONMemberKey(r): m=JSONMemberValue(r)
      If k="ok" Or k="v": Continue: EndIf
      Select JSONType(m)
        Case #PB_JSON_String: Texto(k,GetJSONString(m))
        Case #PB_JSON_Number: Numero(k,GetJSONInteger(m))
        Case #PB_JSON_Boolean: Logico(k,GetJSONBoolean(m))
      EndSelect
    Wend
  EndIf
  FreeJSON(j): ProcedureReturn 1
EndProcedure
