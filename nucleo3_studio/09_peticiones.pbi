DeclareModule Peticiones
  UseModule Modelo
  Declare.i Preparar(*s.Solicitud)
EndDeclareModule
Module Peticiones
  UseModule Modelo
Procedure.i Preparar(*s.Solicitud)
  ; CONTRATO C80: construir únicamente solicitudes tipadas y conocidas; la extensión del protocolo exige revisar el esquema del servidor, no introducir comandos libres.
  Protected j.i,obj.i,miembro.i
  Select *s\op
    Case "estado", "proyectos", "crear", "mkdir", "listar", "huellas", "resultados", "subir", "descargar", "compilar", "compilar_verificado", "ejecutar", "sdk_estado", "sdk_revertir", "leer_texto", "guardar_texto", "revision", "borrar", "renombrar", "gui_iniciar", "gui_ver", "gui_evento", "gui_cerrar", "probar", "prueba_iniciar", "zona_listar", "zona_leer", "descargar_salida"
    Default
      *s\errorTransporte="Operación no admitida por el cliente" : ProcedureReturn 0
  EndSelect
  j = CreateJSON(#PB_Any)
  If Not j : *s\errorTransporte = "No se pudo crear JSON" : ProcedureReturn 0 : EndIf
  obj = SetJSONObject(JSONValue(j))
  SetJSONInteger(AddJSONMember(obj,"v"),0)
  Protected operacion.s=*s\op
  If operacion="descargar_salida": operacion="descargar": EndIf
  If operacion="leer_texto": operacion="descargar": EndIf
  If operacion="guardar_texto": operacion="subir": EndIf
  Protocolo::Agregar(obj,"op",operacion)
  If *s\op <> "estado" And *s\op <> "proyectos" And Left(*s\op,4) <> "sdk_" And Left(*s\op,5)<>"zona_" : Protocolo::Agregar(obj,"proyecto",*s\proyecto) : EndIf
  Select *s\op
    Case "mkdir", "subir", "descargar", "compilar", "compilar_verificado", "ejecutar", "leer_texto", "guardar_texto", "revision", "borrar", "renombrar", "gui_iniciar", "probar", "prueba_iniciar", "zona_listar", "zona_leer", "descargar_salida"
      Protocolo::Agregar(obj,"ruta",*s\ruta)
  EndSelect
  Select *s\op
    Case "zona_listar", "zona_leer"
      SetJSONInteger(AddJSONMember(obj,"desde"),*s\desplazamiento): Protocolo::Agregar(obj,"version",*s\version)
      If *s\op="zona_leer": SetJSONInteger(AddJSONMember(obj,"cantidad"),*s\cantidad): EndIf
    Case "prueba_iniciar"
      Protocolo::Agregar(obj,"prueba",*s\prueba): Protocolo::Agregar(obj,"formato",*s\formato)
    Case "revision", "borrar", "renombrar"
      Protocolo::Agregar(obj,"ambito",*s\ambito)
      If *s\op<>"revision": Protocolo::Agregar(obj,"revision",*s\revision): EndIf
      If *s\op="renombrar": Protocolo::Agregar(obj,"nuevo",*s\nuevo): EndIf
    Case "gui_ver", "gui_cerrar", "gui_evento"
      Protocolo::Agregar(obj,"sesion",*s\sesion)
      If *s\op="gui_evento"
        Protocolo::Agregar(obj,"tipo",*s\tipo): Protocolo::Agregar(obj,"tecla",*s\tecla)
        SetJSONInteger(AddJSONMember(obj,"x"),*s\x): SetJSONInteger(AddJSONMember(obj,"y"),*s\y)
      EndIf
    Case "leer_texto"
      Protocolo::Agregar(obj,"origen","proyecto")
    Case "guardar_texto"
      Protected *datos=UTF8(*s\contenido),tam.i=StringByteLength(*s\contenido,#PB_UTF8)
      If Not *datos Or tam>#MaxArchivo
        If *datos: FreeMemory(*datos): EndIf
        FreeJSON(j): *s\errorTransporte="Texto demasiado grande o sin memoria": ProcedureReturn 0
      EndIf
      Protocolo::Agregar(obj,"datos",Base64Encoder(*datos,tam))
      Protocolo::Agregar(obj,"sha256",LCase(Fingerprint(*datos,tam,#PB_Cipher_SHA2,256)))
      Protocolo::Agregar(obj,"anterior",*s\anterior): FreeMemory(*datos)
    Case "sdk_revertir"
      Protocolo::Agregar(obj,"activo",*s\activo)
    Case "subir"
      If Not Transferencias::PrepararSubida(*s,obj) : FreeJSON(j) : ProcedureReturn 0 : EndIf
    Case "descargar", "descargar_salida"
      Protocolo::Agregar(obj,"origen",*s\origen)
    Case "compilar", "compilar_verificado", "probar"
      Protocolo::Agregar(obj,"motor",*s\motor) : Protocolo::Agregar(obj,"formato",*s\formato)
      SetJSONBoolean(AddJSONMember(obj,"hilos"),*s\hilos)
      SetJSONBoolean(AddJSONMember(obj,"optimizar"),*s\optimizar)
      If *s\op="compilar_verificado"
        miembro=SetJSONObject(AddJSONMember(obj,"manifiesto"))
        ForEach *s\manifiesto()
          Protocolo::Agregar(miembro,MapKey(*s\manifiesto()),*s\manifiesto())
        Next
      EndIf
  EndSelect
  ProcedureReturn j
EndProcedure
EndModule
