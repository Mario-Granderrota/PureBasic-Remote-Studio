
; CONTRATO C69: la biblioteca de trabajo no incluye aplicaciones; sus métodos internos no son parte de la API de presentación.
DeclareModule Trabajo
  UseModule Modelo
  Declare Trabajar(*s.Solicitud, enviar.PuertoEnvio, consultar.PuertoVersion)
EndDeclareModule
Module Trabajo
  UseModule Modelo
Procedure Trabajar(*s.Solicitud, enviar.PuertoEnvio, consultar.PuertoVersion)
  Protected j.i, jRespuesta.i, r.i, miembro.i
  *s\errorTransporte = "" : *s\respuesta = ""
  ; CONTRATO C76: los casos de uso reciben sus adaptadores de la raíz de composición; ninguna operación selecciona SSH ni HTTPS.
  If Not enviar Or (*s\op = "sdk_estado" And Not consultar) : *s\errorTransporte = "Puertos no configurados" : ProcedureReturn : EndIf
  If *s\op="zona_descargar": DescargaZona::Trabajar(*s,enviar): ProcedureReturn: EndIf
  If *s\op = "sdk_actualizar" : SDK::ActualizarSDK(*s,enviar) : ProcedureReturn : EndIf
  If *s\op="subir_arbol": Lotes::Subir(*s,enviar): ProcedureReturn: EndIf
  j = Peticiones::Preparar(*s)
  If Not j : ProcedureReturn : EndIf
  jRespuesta = Protocolo::Solicitar(*s,j,enviar)
  If Not jRespuesta : ProcedureReturn : EndIf
  r = JSONValue(jRespuesta)
  miembro = GetJSONMember(r,"ok")
  If GetJSONBoolean(miembro) And (*s\op="listar" Or *s\op="proyectos" Or *s\op="resultados")
    If Not Protocolo::ListadoValido(GetJSONMember(r,"entradas"),*s\op)
      FreeJSON(jRespuesta) : *s\respuesta="" : *s\errorTransporte="Listado remoto no válido" : ProcedureReturn
    EndIf
  EndIf
  If GetJSONBoolean(miembro) And (*s\op = "descargar" Or *s\op="descargar_salida")
    Transferencias::GuardarDescarga(*s,jRespuesta)
  EndIf
  If *s\op = "sdk_estado" And GetJSONBoolean(miembro)
    ; La consulta HTTPS solo tiene lugar desde el equipo cliente, nunca desde el VPS.
    Protocolo::Agregar(r,"publicada",consultar())
    *s\respuesta = ComposeJSON(jRespuesta)
  EndIf
  FreeJSON(jRespuesta)
EndProcedure
EndModule
