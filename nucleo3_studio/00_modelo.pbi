DeclareModule Modelo
; CONTRATO C64: el modelo común no depende de la GUI, CLI ni del transporte; el propietario controla el ciclo de vida.
#MaxArchivo = 8 * 1024 * 1024
#MaxMensaje = 12 * 1024 * 1024
Prototype AvanceTrabajo(valor.i)
Structure Solicitud
  ip.s
  puerto.i
  clave.s
  hosts.s
  op.s
  proyecto.s
  ruta.s
  local.s
  origen.s
  motor.s
  formato.s
  hilos.i
  optimizar.i
  activo.s
  corregir.i
  huellaLocal.s
  contenido.s
  nuevo.s
  ambito.s
  revision.s
  sesion.s
  tipo.s
  x.i
  y.i
  tecla.s
  prueba.s
  version.s
  desplazamiento.q
  cantidad.i
  anterior.s
  Map manifiesto.s()
  ; CONTRATO C66: cada trabajo posee su respuesta y diagnóstico, sin estados globales compartidos.
  respuesta.s
  errorTransporte.s
  avance.AvanceTrabajo
EndStructure
; CONTRATO C74: los puertos de transporte y consulta de versiones son contratos tipados; no contienen dependencias concretas ni estado global.
Structure Canal
  ip.s
  puerto.i
  clave.s
  hosts.s
  errorTransporte.s
EndStructure
Prototype.s PuertoEnvio(texto.s, *s.Canal)
Prototype.s PuertoVersion()
EndDeclareModule
Module Modelo
EndModule
