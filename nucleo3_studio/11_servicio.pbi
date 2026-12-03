DeclareModule Servicio
  UseModule Modelo
  Declare Trabajar(*s.Solicitud)
EndDeclareModule
Module Servicio
  UseModule Modelo
  ; CONTRATO C78: únicamente la raíz de composición conecta los puertos de trabajo con OpenSSH y HTTPS oficiales; no hay selección de adaptadores desde el perfil.
  Procedure Trabajar(*s.Solicitud)
    Trabajo::Trabajar(*s,Infra::@Enviar(),Versiones::@VersionPublica())
  EndProcedure
EndModule
