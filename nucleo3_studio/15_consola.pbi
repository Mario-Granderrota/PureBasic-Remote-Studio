; Presentacion de una accion completa: revision, prueba o exportacion.
Procedure.i EsTrabajoConsola(op.s)
  ProcedureReturn Bool(op="compilar" Or op="probar" Or op="ejecutar" Or op="prueba_iniciar" Or op="descargar_salida")
EndProcedure
Procedure MostrarFlujo()
  textoConsola=Flujo::Texto(@flujoActual,GetGadgetState(#DetallesCompilador))
  SetGadgetText(#ConsolaResumen,flujoActual\resumen)
  SetGadgetText(#ConsolaDetalle,flujoActual\proyecto+" / "+flujoActual\fuente)
  SetGadgetText(#ConsolaTexto,textoConsola)
  Select flujoActual\estado
    Case Flujo::#Error: SetGadgetColor(#ConsolaResumen,#PB_Gadget_FrontColor,RGB(171,43,43))
    Case Flujo::#Guardado,Flujo::#Finalizado
      If flujoActual\tieneCodigoPrograma And flujoActual\codigoPrograma<>0: SetGadgetColor(#ConsolaResumen,#PB_Gadget_FrontColor,RGB(171,43,43))
      Else: SetGadgetColor(#ConsolaResumen,#PB_Gadget_FrontColor,RGB(18,107,64))
      EndIf
    Default: SetGadgetColor(#ConsolaResumen,#PB_Gadget_FrontColor,RGB(32,87,135))
  EndSelect
EndProcedure
Procedure ConsolaInicio()
  MostrarFlujo()
EndProcedure
Procedure ConsolaError(error.s)
  If error="": error="No se recibio una respuesta verificable; el resultado remoto es desconocido.": EndIf
  Flujo::Fallar(@flujoActual,error): MostrarFlujo()
EndProcedure
Procedure ConsolaResultado(r.i,aceptado.i)
  If tarea\op="compilar" Or tarea\op="probar": Flujo::Compilado(@flujoActual,r,aceptado): EndIf
  MostrarFlujo()
EndProcedure
; CONTRATO C118: los archivos locales de salida y lanzadores se publican sin reemplazar
; destinos existentes; los scripts se generan como UTF-8 sin BOM, con finales LF.
Procedure.i EscribirTextoNuevo(ruta.s,texto.s)
  Protected temporal.s,f.i,correcto.i
  If ruta="" Or FileSize(ruta)<>-1 : ProcedureReturn #False : EndIf
  temporal=ruta+".pbremote-"+Str(Random(2147483647))+".tmp"
  If FileSize(temporal)<>-1 : ProcedureReturn #False : EndIf
  f=CreateFile(#PB_Any,temporal)
  If Not f : ProcedureReturn #False : EndIf
  correcto=WriteString(f,texto,#PB_UTF8)
  CloseFile(f)
  If correcto And FileSize(temporal)=StringByteLength(texto,#PB_UTF8) And Archivos::PublicarDescarga(temporal,ruta)
    ProcedureReturn #True
  EndIf
  DeleteFile(temporal)
  ProcedureReturn #False
EndProcedure
Procedure GuardarSalida()
  Protected ruta.s=SaveFileRequester("Guardar salida capturada",GetHomeDirectory()+"salida_remota.txt","Texto|*.txt",0)
  If ruta="" : ProcedureReturn : EndIf
  If Not EscribirTextoNuevo(ruta,GetGadgetText(#ConsolaTexto)) : MessageRequester("Guardar salida","No se pudo guardar. Selecciona un archivo nuevo.") : Else : SetGadgetText(#Actividad,"Salida guardada: "+ruta) : EndIf
EndProcedure
; Solo se ofrece para archivos .elf seleccionados localmente. Esta sonda comprueba la
; cabecera, no certifica el comportamiento del ejecutable; no abre ni ejecuta su codigo.
Procedure.i CabeceraELF(ruta.s)
  Protected f.i,*p,correcto.i
  If LCase(GetExtensionPart(ruta))<>"elf" Or FileSize(ruta)<64 : ProcedureReturn #False : EndIf
  f=ReadFile(#PB_Any,ruta) : If Not f : ProcedureReturn #False : EndIf
  *p=AllocateMemory(64)
  If *p
    If ReadData(f,*p,64)=64
      correcto=Bool(PeekL(*p)=$464c457f And PeekA(*p+4)=2 And PeekA(*p+5)=1 And PeekU(*p+18)=62 And (PeekU(*p+16)=2 Or PeekU(*p+16)=3))
    EndIf
    FreeMemory(*p)
  EndIf
  CloseFile(f)
  ProcedureReturn correcto
EndProcedure
Procedure.s TextoLanzador(nombre.s)
  Protected q.s=Chr(34),a.s=Chr(39)
  If nombre="" Or nombre="." Or nombre=".." Or FindString(nombre,"/") Or FindString(nombre,Chr(92)) Or FindString(nombre,#LF$) Or FindString(nombre,#CR$) : ProcedureReturn "" : EndIf
  ; Comillas POSIX: el nombre no puede introducir comandos ni expansiones.
  nombre=ReplaceString(nombre,a,a+q+a+q+a)
  ProcedureReturn "#!/bin/sh"+#LF$+"set -eu"+#LF$+"cd -- "+q+"$(dirname -- "+q+"$0"+q+")"+q+#LF$+"exec "+a+"./"+nombre+a+" "+q+"$@"+q+#LF$
EndProcedure
Procedure CrearLanzador()
  Protected ruta.s=OpenFileRequester("Selecciona el ejecutable Linux descargado",GetGadgetText(#LocalLista),"Ejecutable Linux|*.elf",0), destino.s, texto.s
  If ruta="" : ProcedureReturn : EndIf
  If Not CabeceraELF(ruta) : MessageRequester("Lanzador .sh","Selecciona un archivo .elf Linux x64 descargado, no una biblioteca .so.") : ProcedureReturn : EndIf
  destino=GetPathPart(ruta)+GetFilePart(ruta,#PB_FileSystem_NoExtension)+".sh"
  texto=TextoLanzador(GetFilePart(ruta))
  If texto="" Or Not EscribirTextoNuevo(destino,texto) : MessageRequester("Lanzador .sh","No se pudo crear el archivo. Comprueba que no existe otro .sh con ese nombre.") : ProcedureReturn : EndIf
  MessageRequester("Lanzador creado",destino+#LF$+#LF$+"Conserva el .sh junto al .elf. En Debian, da permiso de ejecución al .elf (chmod u+x) y ejecuta el lanzador con sh. No se ha ejecutado ni subido ningún archivo.")
EndProcedure
