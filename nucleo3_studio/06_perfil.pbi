DeclareModule Perfil
  UseModule Modelo
  #MaxPerfil = 65536
  Declare.s Leer(ruta.s,*s.Solicitud)
  Declare.s RutaAbsoluta(ruta.s)
EndDeclareModule
Module Perfil
  UseModule Modelo
Procedure.s RutaAbsoluta(ruta.s)
  Protected base.s=GetCurrentDirectory()
  CompilerIf #PB_Compiler_OS = #PB_OS_Windows
    base=ReplaceString(base,"\","/")
  CompilerEndIf
  If Right(base,1)<>"/" : base+"/" : EndIf
  ProcedureReturn Conexion::Resolver(base,ruta)
EndProcedure
Procedure.s Leer(ruta.s,*s.Solicitud)
  Protected f.i,tam.q,*datos,n.i,offset.i,texto.s,j.i,obj.i,m.i,ip.s,clave.s,hosts.s,puerto.i,base.s,error.s
  ruta=RutaAbsoluta(ruta)
  If ruta="" : ProcedureReturn "Ruta de perfil no válida" : EndIf
  f=ReadFile(#PB_Any,ruta)
  If Not f : ProcedureReturn "No se pudo abrir el perfil" : EndIf
  tam=Lof(f)
  If tam<=0 Or tam>#MaxPerfil : CloseFile(f) : ProcedureReturn "Tamaño de perfil incorrecto" : EndIf
  *datos=AllocateMemory(tam+1)
  If Not *datos : CloseFile(f) : ProcedureReturn "Memoria insuficiente" : EndIf
  n=ReadData(f,*datos,tam+1) : CloseFile(f)
  If n=tam
    If tam>=3 And PeekA(*datos)=$EF And PeekA(*datos+1)=$BB And PeekA(*datos+2)=$BF : offset=3 : EndIf
    texto=Archivos::TextoUTF8(*datos+offset,tam-offset)
  EndIf
  FreeMemory(*datos)
  ; CONTRATO C94: GUI y CLI interpretan perfiles con el mismo parser estricto y no cambian la conexion hasta validar todos los campos.
  j=Protocolo::Analizar(texto)
  If Not j : ProcedureReturn "JSON de perfil no válido" : EndIf
  obj=JSONValue(j) : error="Campos de perfil incorrectos"
  If JSONType(obj)=#PB_JSON_Object And JSONObjectSize(obj)=4
    ip=Protocolo::Cadena(obj,"ip") : clave=Protocolo::Cadena(obj,"clave") : hosts=Protocolo::Cadena(obj,"hosts")
    m=GetJSONMember(obj,"puerto")
    If m And JSONType(m)=#PB_JSON_Number
      If GetJSONDouble(m)>=1 And GetJSONDouble(m)<=65535
        puerto=GetJSONInteger(m)
        If GetJSONDouble(m)<>puerto : puerto=0 : EndIf
      EndIf
    EndIf
    base=Conexion::Directorio(ruta)
    clave=Conexion::Resolver(base,clave) : hosts=Conexion::Resolver(base,hosts)
    If Conexion::IPValida(ip) And puerto>=1 And Conexion::RutasSSHValidas(clave,hosts)
      *s\ip=ip : *s\puerto=puerto : *s\clave=clave : *s\hosts=hosts : error=""
    EndIf
  EndIf
  FreeJSON(j)
  ProcedureReturn error
EndProcedure
EndModule
