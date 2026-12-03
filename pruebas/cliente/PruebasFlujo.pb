EnableExplicit
UseSHA2Fingerprint()
XIncludeFile "../../nucleo3_studio/00_modelo.pbi"
XIncludeFile "../../nucleo3_studio/02_archivos.pbi"
XIncludeFile "../../nucleo3_studio/23_salidas_linux.pbi"
XIncludeFile "../../nucleo3_studio/22_flujo.pbi"
Global comprobaciones.i
Procedure Exigir(condicion.i,mensaje.s)
  If Not condicion: PrintN("FALLO: "+mensaje): End 1: EndIf
  comprobaciones+1
EndProcedure
Macro Comprobar(condicion,mensaje)
  Exigir(Bool(condicion),mensaje)
EndMacro
OpenConsole()
Define c.Flujo::Contexto,j.i,r.i,texto.s,base.s=ProgramParameter(0),binario.s=ProgramParameter(1)
j=ParseJSON(#PB_Any,~"{\"codigo\":0,\"registro\":\"registro compilador\",\"mensaje\":\"compilado\"}"): r=JSONValue(j)
Flujo::Iniciar(@c,Flujo::#Revision,"P","a.pb","check"): Flujo::Compilado(@c,r,1)
Comprobar(c\estado=Flujo::#Finalizado And c\resumen="SINTAXIS CORRECTA","Revision separada")
Comprobar(c\salida="" And c\tieneCodigoPrograma=0,"Revision sin archivo ni codigo de ejecucion")
Flujo::Iniciar(@c,Flujo::#Compilacion,"P","a.pb","gui"): Flujo::Compilado(@c,r,1)
Comprobar(c\estado=Flujo::#Finalizado And c\resumen="PROGRAMA COMPILADO" And Not c\tieneCodigoPrograma,"Compilacion y enlace sin ejecutar")
Flujo::Iniciar(@c,Flujo::#Prueba,"P","a.pb","gui"): Flujo::Compilado(@c,r,1)
Comprobar(c\estado=Flujo::#Abriendo And c\tieneCodigoPrograma=0,"Compilar no implica iniciar")
Flujo::Fallar(@c,"X11 no disponible")
texto=Flujo::Texto(@c,0)
Comprobar(FindString(texto,"X11 no disponible") And Not FindString(texto,"registro compilador"),"Error de arranque visible sin confundir registros")
Comprobar(FindString(Flujo::Texto(@c,1),"registro compilador"),"Registro compilador opcional")
Flujo::Iniciar(@c,Flujo::#Exportacion,"P","a.pb","gui"): Flujo::Compilado(@c,r,1)
Comprobar(c\estado=Flujo::#Descargando,"Exportacion pendiente de guardar")
Flujo::Guardado(@c,"a.sh"): Comprobar(c\estado=Flujo::#Guardado And c\tieneCodigoPrograma=0,"Guardar no acredita ejecucion")
FreeJSON(j)
j=ParseJSON(#PB_Any,~"{\"activo\":true,\"codigo\":0}")
Flujo::Iniciar(@c,Flujo::#Prueba,"P","a.pb","consola")
Comprobar(Flujo::Ejecucion(@c,JSONValue(j),"salida real") And c\estado=Flujo::#EnEjecucion,"Ejecucion confirmada")
FreeJSON(j): j=ParseJSON(#PB_Any,~"{\"activo\":false,\"codigo\":7}")
Comprobar(Flujo::Ejecucion(@c,JSONValue(j)) And c\codigoPrograma=7 And c\tieneCodigoPrograma,"Retorno real no cero")
FreeJSON(j): j=ParseJSON(#PB_Any,~"{\"activo\":\"si\",\"codigo\":0}")
Comprobar(Not Flujo::Ejecucion(@c,JSONValue(j)) And c\estado=Flujo::#Error,"Estado remoto no valido rechazado")
FreeJSON(j)
If base="" Or binario="" Or FileSize(base)<>-2: PrintN("Uso: pruebas_flujo carpeta_temporal ejecutable_linux"): End 1: EndIf
Comprobar(SalidasLinux::ELF(binario),"Entrada ELF valida")
Comprobar(CopyFile(binario,base+"/pareja.elf"),"Preparar pareja")
Comprobar(SalidasLinux::CrearLanzador(base+"/pareja.elf",base+"/pareja.sh"),"Crear lanzador")
Comprobar(SalidasLinux::CrearIntegrado(binario,base+"/integrado.sh"),"Crear unico sh integrado")
Comprobar(Not SalidasLinux::CrearIntegrado(binario,base+"/integrado.sh"),"Rechazar sustitucion de salida existente")
PrintN("CORRECTO: "+Str(comprobaciones)+" comprobaciones de flujo y generacion.")
