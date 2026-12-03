DeclareModule Flujo
  Enumeration
    #Revision=1: #Prueba: #Exportacion: #Compilacion
  EndEnumeration
  Enumeration
    #Preparando=1: #Abriendo: #EnEjecucion: #Finalizado: #Error: #Detenido: #Descargando: #Guardado
  EndEnumeration
  Structure Contexto
    accion.i: estado.i: proyecto.s: fuente.s: formato.s
    resumen.s: detalle.s: compilador.s: programa.s: salida.s
    codigoCompilador.i: codigoPrograma.i: tieneCodigoCompilador.i: tieneCodigoPrograma.i
  EndStructure
  Declare Iniciar(*c.Contexto,accion.i,proyecto.s,fuente.s,formato.s)
  Declare Compilado(*c.Contexto,r.i,aceptado.i)
  Declare.i Ejecucion(*c.Contexto,r.i,programa.s="")
  Declare Fallar(*c.Contexto,detalle.s)
  Declare Detener(*c.Contexto)
  Declare Guardado(*c.Contexto,ruta.s)
  Declare.s Texto(*c.Contexto,detalles.i)
EndDeclareModule
Module Flujo
Procedure.s Cadena(r.i,clave.s)
  Protected m.i=GetJSONMember(r,clave)
  If m And JSONType(m)=#PB_JSON_String: ProcedureReturn GetJSONString(m): EndIf
  ProcedureReturn ""
EndProcedure
Procedure Iniciar(*c.Contexto,accion.i,proyecto.s,fuente.s,formato.s)
  ClearStructure(*c,Contexto): *c\accion=accion: *c\estado=#Preparando
  *c\proyecto=proyecto: *c\fuente=fuente: *c\formato=formato
  If accion=#Revision: *c\resumen="COMPROBANDO SINTAXIS"
  Else: *c\resumen="COMPILANDO EN LINUX"
  EndIf
EndProcedure
Procedure Fallar(*c.Contexto,detalle.s)
  *c\estado=#Error: *c\resumen="NO SE HA COMPLETADO LA ACCION": *c\detalle=detalle
EndProcedure
Procedure Compilado(*c.Contexto,r.i,aceptado.i)
  Protected m.i=GetJSONMember(r,"codigo")
  *c\compilador=Cadena(r,"registro")
  If m And JSONType(m)=#PB_JSON_Number And GetJSONDouble(m)=GetJSONInteger(m)
    *c\tieneCodigoCompilador=1: *c\codigoCompilador=GetJSONInteger(m)
  EndIf
  If Not aceptado: Fallar(*c,Cadena(r,"mensaje")): ProcedureReturn: EndIf
  If Not *c\tieneCodigoCompilador: Fallar(*c,"El VPS no ha confirmado el codigo del compilador."): ProcedureReturn: EndIf
  If *c\codigoCompilador<>0: Fallar(*c,"La compilacion ha fallado. Activa Ver registro del compilador para consultar el error."): ProcedureReturn: EndIf
  Select *c\accion
    Case #Revision
      *c\estado=#Finalizado: *c\resumen="SINTAXIS CORRECTA"
      *c\detalle="La revision ha terminado. No se ha creado ni ejecutado un programa."
    Case #Prueba
      *c\estado=#Abriendo: *c\resumen="ABRIENDO LA PRUEBA EN LINUX"
      *c\detalle="La compilacion ha terminado. Todavia falta confirmar el arranque de la aplicacion."
    Case #Exportacion
      *c\estado=#Descargando: *c\resumen="CREANDO LA SALIDA SOLICITADA"
      *c\detalle="La compilacion ha terminado. Descargando el binario verificado."
    Default
      *c\estado=#Finalizado: *c\resumen="PROGRAMA COMPILADO"
      *c\detalle="El programa esta compilado y pendiente de guardar. No se ha ejecutado."
  EndSelect
EndProcedure
Procedure.i Ejecucion(*c.Contexto,r.i,programa.s="")
  Protected activo.i=GetJSONMember(r,"activo"),codigo.i=GetJSONMember(r,"codigo")
  If Not activo Or JSONType(activo)<>#PB_JSON_Boolean Or Not codigo Or JSONType(codigo)<>#PB_JSON_Number Or GetJSONDouble(codigo)<>GetJSONInteger(codigo)
    Fallar(*c,"La respuesta no permite confirmar el estado del programa."): ProcedureReturn #False
  EndIf
  If programa<>"": *c\programa=programa: EndIf
  If GetJSONBoolean(activo)
    *c\estado=#EnEjecucion: *c\resumen="PROGRAMA EN EJECUCION EN LINUX"
    *c\detalle="La aplicacion esta iniciada. Puedes interactuar en su consola o visor."
  Else
    *c\estado=#Finalizado: *c\tieneCodigoPrograma=1: *c\codigoPrograma=GetJSONInteger(codigo)
    *c\resumen="PRUEBA FINALIZADA · retorno "+Str(*c\codigoPrograma)
    *c\detalle="El proceso ha terminado. Su comportamiento funcional debe comprobarse durante la prueba."
  EndIf
  ProcedureReturn #True
EndProcedure
Procedure Detener(*c.Contexto)
  *c\estado=#Detenido: *c\resumen="PRUEBA DETENIDA POR EL USUARIO"
  *c\detalle="Se ha solicitado y confirmado el cierre de la sesion de prueba."
EndProcedure
Procedure Guardado(*c.Contexto,ruta.s)
  *c\estado=#Guardado: *c\resumen="SALIDA CREADA Y GUARDADA": *c\salida=ruta
  *c\detalle="El archivo esta guardado en la ruta indicada. No se ha ejecutado."
EndProcedure
Procedure.s Texto(*c.Contexto,detalles.i)
  Protected texto.s=*c\resumen+Chr(10)+*c\proyecto+" / "+*c\fuente+Chr(10)+Chr(10)+*c\detalle+Chr(10)
  If *c\salida<>"": texto+Chr(10)+"Archivos: "+*c\salida+Chr(10): EndIf
  If *c\tieneCodigoPrograma: texto+Chr(10)+"Codigo del programa: "+Str(*c\codigoPrograma)+Chr(10): EndIf
  If *c\programa<>"": texto+Chr(10)+"--- Salida del programa ---"+Chr(10)+*c\programa: EndIf
  If detalles
    texto+Chr(10)+Chr(10)+"--- Registro del compilador (no es la salida del programa) ---"+Chr(10)
    If *c\tieneCodigoCompilador: texto+"Codigo del compilador: "+Str(*c\codigoCompilador)+Chr(10): EndIf
    texto+*c\compilador
  EndIf
  ProcedureReturn texto
EndProcedure
EndModule
