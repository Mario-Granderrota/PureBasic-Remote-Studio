DeclareModule DescargaZona
  UseModule Modelo
  Declare Trabajar(*s.Solicitud,enviar.PuertoEnvio)
EndDeclareModule
Module DescargaZona
UseModule Modelo
Procedure Trabajar(*s.Solicitud,enviar.PuertoEnvio)
  Protected pet.Solicitud,j.i,r.i,m.i,f.i,tam.i,n.i,total.q=-1,posicion.q,version.s,datos.s,temporal.s,*buf=AllocateMemory(262145),ok.i,causa.s,huella.s
  If Not *buf: *s\errorTransporte="Sin memoria": ProcedureReturn: EndIf
  temporal=*s\local+".pbremote-"+Str(Random(2147483647))+".tmp"
  If FileSize(*s\local)<>-1 Or FileSize(temporal)<>-1: FreeMemory(*buf): *s\errorTransporte="El destino ya existe": ProcedureReturn: EndIf
  f=CreateFile(#PB_Any,temporal)
  If Not f: FreeMemory(*buf): *s\errorTransporte="No se pudo crear el archivo local": ProcedureReturn: EndIf
  pet\ip=*s\ip: pet\puerto=*s\puerto: pet\clave=*s\clave: pet\hosts=*s\hosts: pet\op="zona_leer": pet\ruta=*s\ruta: pet\cantidad=262144
  Repeat
    pet\desplazamiento=posicion: pet\version=version: j=Peticiones::Preparar(@pet)
    If Not j: causa=pet\errorTransporte: Break: EndIf
    j=Protocolo::Solicitar(@pet,j,enviar)
    If Not j: causa=pet\errorTransporte: Break: EndIf
    r=JSONValue(j)
    If Not GetJSONBoolean(GetJSONMember(r,"ok")): causa=Protocolo::Cadena(r,"mensaje"): FreeJSON(j): Break: EndIf
    m=GetJSONMember(r,"total")
    If Not m Or JSONType(m)<>#PB_JSON_Number Or GetJSONDouble(m)<>GetJSONInteger(m) Or GetJSONInteger(m)<0: causa="Tamano total no valido": FreeJSON(j): Break: EndIf
    If total=-1: total=GetJSONInteger(m): version=Protocolo::Cadena(r,"version"): EndIf
    If total<>GetJSONInteger(m) Or Len(version)<>64 Or version<>Protocolo::Cadena(r,"version"): causa="El archivo ha cambiado": FreeJSON(j): Break: EndIf
    m=GetJSONMember(r,"desde")
    If Not m Or JSONType(m)<>#PB_JSON_Number Or GetJSONDouble(m)<>posicion: causa="Posicion incoherente": FreeJSON(j): Break: EndIf
    m=GetJSONMember(r,"tam")
    If Not m Or JSONType(m)<>#PB_JSON_Number Or GetJSONDouble(m)<>GetJSONInteger(m): causa="Bloque no valido": FreeJSON(j): Break: EndIf
    tam=GetJSONInteger(m): datos=Protocolo::Cadena(r,"datos")
    If tam<0 Or tam>262144 Or posicion+tam>total Or (tam=0 And posicion<>total): causa="Longitud no valida": FreeJSON(j): Break: EndIf
    n=Base64Decoder(datos,*buf,262145): If datos="": n=0: EndIf
    If n<>tam Or Base64Encoder(*buf,tam)<>datos Or LCase(Fingerprint(*buf,tam,#PB_Cipher_SHA2,256))<>Protocolo::Cadena(r,"sha256")
      causa="El bloque no supera la verificacion SHA-256": FreeJSON(j): Break
    EndIf
    FreeJSON(j)
    If WriteData(f,*buf,tam)<>tam: causa="Escritura local incompleta": Break: EndIf
    posicion+tam
    If *s\avance And total>0: *s\avance(Int(posicion*100.0/total)): EndIf
    If posicion=total: ok=1: Break: EndIf
  ForEver
  CloseFile(f): FreeMemory(*buf)
  If ok And FileSize(temporal)=total
    huella=LCase(FileFingerprint(temporal,#PB_Cipher_SHA2,256))
    ok=Archivos::PublicarDescarga(temporal,*s\local)
    If Not ok: causa="El destino existe o no se pudo publicar": EndIf
  Else: ok=0
  EndIf
  *s\respuesta="": *s\errorTransporte=""
  If ok
    j=CreateJSON(#PB_Any): r=SetJSONObject(JSONValue(j)): SetJSONInteger(AddJSONMember(r,"v"),0): SetJSONBoolean(AddJSONMember(r,"ok"),#True)
    Protocolo::Agregar(r,"mensaje","Descarga completa y bloques verificados. SHA-256 local: "+huella): *s\respuesta=ComposeJSON(j): FreeJSON(j)
  Else
    DeleteFile(temporal): If causa="": causa="Descarga no completada": EndIf
    *s\errorTransporte=causa
  EndIf
EndProcedure
EndModule
