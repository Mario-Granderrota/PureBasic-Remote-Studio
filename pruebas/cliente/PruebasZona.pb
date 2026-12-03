EnableExplicit
XIncludeFile "../../nucleo3_studio/25_zona_modelo.pbi"
OpenConsole()
Global comprobaciones.i
Procedure Exigir(condicion.i,mensaje.s)
  If Not condicion: PrintN("FALLO: "+mensaje): End 1: EndIf
  comprobaciones+1
EndProcedure
Macro Comprobar(condicion,mensaje)
  Exigir(Bool(condicion),mensaje)
EndMacro
Define j.i,r.i,a.i,e.i,i.i
Define NewList filas.ZonaVista::Entrada()
Comprobar(ZonaVista::Fecha(1704067200,1,0)="01/01/2024 00:00:00","UTC exacto")
Comprobar(ZonaVista::Fecha(0,1,0)="01/01/1970 00:00:00","Epoch cero es fecha valida")
Comprobar(ZonaVista::Fecha(0,0,1)="No disponible","Fecha ausente no inventada")
Comprobar(ZonaVista::Fecha(2208988800,1,0)="01/01/2040 00:00:00","Fecha posterior a 2038")
If ProgramParameter(0)="madrid"
  Comprobar(ZonaVista::Fecha(1704067200,1,1)="01/01/2024 01:00:00","Hora local invierno Madrid")
  Comprobar(ZonaVista::Fecha(1719792000,1,1)="01/07/2024 02:00:00","Hora local verano Madrid")
EndIf
Comprobar(ZonaVista::Tamano(4096,"carpeta")=Chr(8212),"Unicode en texto compilado")
Comprobar(Asc(Mid("Tamaño",5,1))=241 And Asc("…")=8230,"Fuentes UTF8 con BOM")
Comprobar(ZonaVista::Tamano(1024,"archivo")="1.0 KiB","Tamano legible")
Comprobar(ZonaVista::NombreVisible("a"+Chr(10)+"b")="a [LF] b","Nombre de control solo escapado en presentacion")
j=CreateJSON(#PB_Any):r=SetJSONObject(JSONValue(j)):a=SetJSONArray(AddJSONMember(r,"entradas"))
For i=0 To 4
  e=SetJSONObject(AddJSONElement(a)):SetJSONString(AddJSONMember(e,"ruta"),StringField("viejo.pb|reciente.pb|carpeta|sin_fecha|Árbol.pb",i+1,"|"))
  If i=2:SetJSONString(AddJSONMember(e,"tipo"),"carpeta"):Else:SetJSONString(AddJSONMember(e,"tipo"),"archivo"):EndIf
  SetJSONInteger(AddJSONMember(e,"tam"),i+1024)
  If i<>3:SetJSONInteger(AddJSONMember(e,"modificado"),100+i):EndIf
  If i=0:SetJSONInteger(AddJSONMember(e,"creado"),300):EndIf
Next
Comprobar(ZonaVista::LeerListado(r,filas()),"Listado nuevo y antiguo compatibles")
ZonaVista::Ordenar(filas(),1,1):FirstElement(filas()):Comprobar(filas()\nombre="carpeta","Carpetas primero aun en orden descendente")
NextElement(filas()):Comprobar(filas()\nombre="Árbol.pb","Orden numerico por modificacion")
LastElement(filas()):Comprobar(filas()\nombre="sin_fecha","Fecha desconocida al final")
ZonaVista::Ordenar(filas(),2,1):FirstElement(filas()):NextElement(filas()):Comprobar(filas()\nombre="viejo.pb","Orden por creacion disponible")
ZonaVista::Ordenar(filas(),3,0):FirstElement(filas()):NextElement(filas()):Comprobar(filas()\tam=1024,"Orden numerico de tamanos")
ForEach filas()
  If filas()\nombre="viejo.pb":Comprobar(filas()\creado=300 And filas()\modificado=100,"Metadatos no se pierden al ordenar"):EndIf
Next
e=GetJSONElement(a,0):SetJSONString(GetJSONMember(e,"tipo"),"arbitrario")
Comprobar(Not ZonaVista::LeerListado(r,filas()) And ListSize(filas())=0,"Tipo invalido rechazado sin resultados parciales")
FreeJSON(j)
PrintN("CORRECTO: "+Str(comprobaciones)+" comprobaciones de fechas, UTF8, listado y ordenacion.")
