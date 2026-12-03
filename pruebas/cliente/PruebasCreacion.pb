EnableExplicit
UseSHA2Fingerprint()
XIncludeFile "../../nucleo3_studio/12_nucleo.pbi"
UseModule Modelo
Global archivoServidor.s,solicitudesPrueba.i
Procedure.s ServidorCreacion(texto.s,*canal.Canal)
  Protected j.i=ParseJSON(#PB_Any,texto),r.i,f.i,tam.i,*buf,huella.s,resultado.s
  If Not j: ProcedureReturn "": EndIf
  r=JSONValue(j)
  If Protocolo::Cadena(r,"op")<>"descargar" Or Protocolo::Cadena(r,"origen")<>"resultado": FreeJSON(j): ProcedureReturn "": EndIf
  FreeJSON(j): solicitudesPrueba+1
  tam=FileSize(archivoServidor): *buf=AllocateMemory(tam+1): f=ReadFile(#PB_Any,archivoServidor)
  If Not f Or Not *buf: ProcedureReturn "": EndIf
  ReadData(f,*buf,tam): CloseFile(f): huella=LCase(Fingerprint(*buf,tam,#PB_Cipher_SHA2,256))
  j=CreateJSON(#PB_Any): r=SetJSONObject(JSONValue(j)): SetJSONInteger(AddJSONMember(r,"v"),0): SetJSONBoolean(AddJSONMember(r,"ok"),#True)
  SetJSONInteger(AddJSONMember(r,"tam"),tam): Protocolo::Agregar(r,"datos",Base64Encoder(*buf,tam)): Protocolo::Agregar(r,"sha256",huella)
  resultado=ComposeJSON(j): FreeJSON(j): FreeMemory(*buf): ProcedureReturn resultado
EndProcedure
OpenConsole()
Define s.Solicitud,j.i,r.i,base.s=ProgramParameter(0),huella.s,biblioteca.i
archivoServidor=ProgramParameter(1)
If base="" Or FileSize(base)<>-2 Or FileSize(archivoServidor)<1: End 1: EndIf
s\op="compilar": s\proyecto="P": s\ruta="biblioteca.pb": s\motor="c": s\formato="so"
j=Peticiones::Preparar(@s): If Not j: End 2: EndIf
r=JSONValue(j)
If Protocolo::Cadena(r,"formato")<>"so" Or Protocolo::Cadena(r,"op")<>"compilar": End 3: EndIf
FreeJSON(j): huella=LCase(FileFingerprint(archivoServidor,#PB_Cipher_SHA2,256))
s\op="descargar_salida": s\ruta=huella+".so": s\origen="resultado": s\local=RTrim(base,"/"+Chr(92))+"/biblioteca_guardada.so"
Trabajo::Trabajar(@s,@ServidorCreacion(),0)
If s\errorTransporte<>"" Or solicitudesPrueba<>1 Or LCase(FileFingerprint(s\local,#PB_Cipher_SHA2,256))<>huella: PrintN(s\errorTransporte): End 4: EndIf
biblioteca=OpenLibrary(#PB_Any,s\local)
If Not biblioteca: PrintN("No se pudo cargar la biblioteca descargada"): End 5: EndIf
If Not GetFunction(biblioteca,"Sumar"): End 6: EndIf
If CallCFunction(biblioteca,"Sumar",17,25)<>42: End 7: EndIf
CloseLibrary(biblioteca)
DeleteFile(s\local)
PrintN("CORRECTO: solicitud de biblioteca .so y descarga directa verificada y funcion Sumar ejecutada con resultado 42.")
