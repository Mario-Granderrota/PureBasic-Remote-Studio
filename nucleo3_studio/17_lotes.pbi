DeclareModule Lotes
  UseModule Modelo
  Declare.i NombreValido(nombre.s)
  Declare Subir(*s.Solicitud,enviar.PuertoEnvio)
EndDeclareModule
Module Lotes
  UseModule Modelo
  Structure Elemento
    local.s
    ruta.s
    carpeta.i
    tam.q
    huella.s
  EndStructure
  Procedure.i NombreValido(nombre.s)
    Protected i.i,c.i,base.s
    If Len(nombre)<1 Or Len(nombre)>80 Or Left(nombre,1)=" " Or nombre="." Or nombre=".." Or Right(nombre,1)="." Or Right(nombre,1)=" ": ProcedureReturn #False: EndIf
    For i=1 To Len(nombre)
      c=Asc(Mid(nombre,i,1))
      If c<32 Or c=127 Or FindString(Chr(34)+"<>|:*?/"+Chr(92),Chr(c)): ProcedureReturn #False: EndIf
    Next
    base=UCase(RTrim(StringField(nombre,1,".")," "))
    ProcedureReturn Bool(Not FindString("|CON|PRN|AUX|NUL|COM1|COM2|COM3|COM4|COM5|COM6|COM7|COM8|COM9|LPT1|LPT2|LPT3|LPT4|LPT5|LPT6|LPT7|LPT8|LPT9|","|"+base+"|"))
  EndProcedure
  Procedure.i Recoger(local.s,ruta.s,List elementos.Elemento(),Map vistos.i(),*total.Quad,prof.i)
    Protected d.i,nombre.s,tam.q=FileSize(local)
    CompilerIf #PB_Compiler_OS=#PB_OS_Windows
      If GetFileAttributes_(local) & $400: ProcedureReturn #False: EndIf
    CompilerElse
      If GetFileAttributes(local) & #PB_FileSystem_Link: ProcedureReturn #False: EndIf
    CompilerEndIf
    If prof>12 Or Len(ruta)>512 Or CountString(ruta,"/")>=12 Or Not NombreValido(GetFilePart(ruta)) Or tam=-1 Or tam>#MaxArchivo Or FindMapElement(vistos(),LCase(ruta)): ProcedureReturn #False: EndIf
    vistos(LCase(ruta))=1
    AddElement(elementos()): elementos()\local=local: elementos()\ruta=ruta: elementos()\carpeta=Bool(tam=-2): elementos()\tam=tam
    If tam>=0
      *total\q+tam: elementos()\huella=LCase(FileFingerprint(local,#PB_Cipher_SHA2,256))
      If Len(elementos()\huella)<>64: ProcedureReturn #False: EndIf
    EndIf
    If ListSize(elementos())>1024 Or *total\q>32*1024*1024: ProcedureReturn #False: EndIf
    If tam=-2
      d=ExamineDirectory(#PB_Any,local,"*"): If Not d: ProcedureReturn #False: EndIf
      While NextDirectoryEntry(d)
        nombre=DirectoryEntryName(d)
        If nombre="." Or nombre="..": Continue: EndIf
        If Not Recoger(local+"/"+nombre,ruta+"/"+nombre,elementos(),vistos(),*total,prof+1): FinishDirectory(d): ProcedureReturn #False: EndIf
      Wend
      FinishDirectory(d)
    EndIf
    ProcedureReturn #True
  EndProcedure
  Procedure.i Pedir(*paso.Solicitud,enviar.PuertoEnvio)
    Protected j.i=Peticiones::Preparar(*paso)
    If Not j: ProcedureReturn 0: EndIf
    ProcedureReturn Protocolo::Solicitar(*paso,j,enviar)
  EndProcedure
  Procedure Subir(*s.Solicitud,enviar.PuertoEnvio)
    Protected paso.Solicitud,total.q,i.i,local.s,nombre.s,ruta.s,j.i,arr.i,e.i,hechos.i,existentes.q,omitidos.i
    NewList elementos.Elemento(): NewMap vistos.i(): NewMap remotos.s()
    CopyStructure(*s,@paso,Solicitud)
    For i=1 To CountString(*s\local,Chr(10))+1
      local=RTrim(StringField(*s\local,i,Chr(10)),Chr(13))
      While Right(local,1)="/" Or Right(local,1)=Chr(92): local=Left(local,Len(local)-1): Wend
      nombre=GetFilePart(local): ruta=nombre
      If *s\ruta<>"": ruta=*s\ruta+"/"+nombre: EndIf
      If Not Recoger(local,ruta,elementos(),vistos(),@total,0)
        *s\errorTransporte="Lote rechazado antes de subir: nombre no portable, enlace, colision, archivo >8 MiB, total >32 MiB o mas de 1024 entradas. Elemento: "+local: ProcedureReturn
      EndIf
    Next
    If ListSize(elementos())=0: *s\errorTransporte="No hay elementos para subir": ProcedureReturn: EndIf
    paso\op="listar": j=Pedir(@paso,enviar)
    If Not j: *s\errorTransporte=paso\errorTransporte: ProcedureReturn: EndIf
    If Not GetJSONBoolean(GetJSONMember(JSONValue(j),"ok")): *s\respuesta=paso\respuesta: FreeJSON(j): ProcedureReturn: EndIf
    arr=GetJSONMember(JSONValue(j),"entradas")
    If Not Protocolo::ListadoValido(arr,"listar"): FreeJSON(j): *s\errorTransporte="Listado remoto invalido": ProcedureReturn: EndIf
    For i=0 To JSONArraySize(arr)-1
      e=GetJSONElement(arr,i): ruta=Protocolo::Cadena(e,"ruta")
      remotos(LCase(ruta))=Protocolo::Cadena(e,"tipo")+":"+ruta
      existentes+GetJSONInteger(GetJSONMember(e,"tam"))
    Next
    FreeJSON(j)
    ForEach elementos()
      If FindMapElement(remotos(),LCase(elementos()\ruta))
        If elementos()\carpeta And remotos()="carpeta:"+elementos()\ruta: omitidos+1: Continue: EndIf
        *s\errorTransporte="No se ha subido nada: el destino ya existe o colisiona: "+elementos()\ruta: ProcedureReturn
      EndIf
    Next
    If existentes+total>32*1024*1024 Or MapSize(remotos())+ListSize(elementos())-omitidos>1024
      *s\errorTransporte="No se ha subido nada: cuota de proyecto excedida": ProcedureReturn
    EndIf
    ForEach elementos()
      paso\ruta=elementos()\ruta: paso\local=elementos()\local: paso\anterior="": paso\huellaLocal=elementos()\huella
      If elementos()\carpeta
        If FindMapElement(remotos(),LCase(paso\ruta)): Continue: EndIf
        paso\op="mkdir"
      Else
        If LCase(FileFingerprint(paso\local,#PB_Cipher_SHA2,256))<>elementos()\huella
          *s\errorTransporte="El archivo local cambio durante el lote: "+paso\local: Break
        EndIf
        paso\op="subir"
      EndIf
      j=Pedir(@paso,enviar)
      If Not j: *s\errorTransporte=paso\errorTransporte: Break: EndIf
      If Not GetJSONBoolean(GetJSONMember(JSONValue(j),"ok"))
        *s\respuesta=paso\respuesta: FreeJSON(j): Break
      EndIf
      FreeJSON(j): hechos+1
      If *s\avance: *s\avance(hechos*100/(ListSize(elementos())-omitidos)): EndIf
    Next
    If hechos=ListSize(elementos())-omitidos
      j=CreateJSON(#PB_Any): e=SetJSONObject(JSONValue(j))
      SetJSONInteger(AddJSONMember(e,"v"),0): SetJSONBoolean(AddJSONMember(e,"ok"),#True)
      Protocolo::Agregar(e,"mensaje","Lote completado: "+Str(hechos)+" elementos publicados; "+Str(omitidos)+" carpetas existentes conservadas.")
      *s\respuesta=ComposeJSON(j): FreeJSON(j)
    Else
      *s\errorTransporte="Lote interrumpido: "+Str(hechos)+" elementos confirmados. Actualiza Fuentes antes de reintentar. "+*s\errorTransporte+" "+*s\respuesta
      *s\respuesta=""
    EndIf
  EndProcedure
EndModule
