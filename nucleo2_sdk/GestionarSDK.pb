EnableExplicit
XIncludeFile "../comun/linux/Administracion.pbi"
ImportC ""
  PropietarioSDK.l(ruta.p-utf8,usuario.l,grupo.l) As "chown"
  EnlaceSDK.l(destino.p-utf8,ruta.p-utf8) As "symlink"
EndImport
Global errorSDK.s,baseSDK.s
Procedure.i VersionSDK(valor.s)
  Protected i.i,c.s
  If valor="" Or valor="." Or valor=".." Or Len(valor)>40: ProcedureReturn 0: EndIf
  For i=1 To Len(valor)
    c=Mid(valor,i,1)
    If Not FindString("0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ.-",c): ProcedureReturn 0: EndIf
  Next
  ProcedureReturn 1
EndProcedure
Procedure.i CopiarSDK(origen.s,destino.s)
  Protected d.i,n.s,s.EstadoPosix,ok.i=1,modo.i
  If tipo(origen)<>-1 Or Not CreateDirectory(destino): ProcedureReturn 0: EndIf
  If PropietarioSDK(destino,PosUsuario(),PosGrupo()) Or PosPermisos(destino,493): ProcedureReturn 0: EndIf
  d=ExamineDirectory(#PB_Any,origen,"*"): If Not d: ProcedureReturn 0: EndIf
  While NextDirectoryEntry(d)
    n=DirectoryEntryName(d): If n="." Or n="..": Continue: EndIf
    If PosEstado(origen+"/"+n,@s): ok=0: Break: EndIf
    If TipoEstado(@s)=-1
      ok=CopiarSDK(origen+"/"+n,destino+"/"+n)
    ElseIf TipoEstado(@s)>=0
      ok=CopyFile(origen+"/"+n,destino+"/"+n)
      If ok: ok=Bool(Len(FileFingerprint(origen+"/"+n,#PB_Cipher_SHA2,256))=64 And FileFingerprint(origen+"/"+n,#PB_Cipher_SHA2,256)=FileFingerprint(destino+"/"+n,#PB_Cipher_SHA2,256)): EndIf
      modo=420: If s\modo & 73: modo=493: EndIf
      If ok: ok=Bool(PropietarioSDK(destino+"/"+n,PosUsuario(),PosGrupo())=0 And PosPermisos(destino+"/"+n,modo)=0): EndIf
    Else: ok=0
    EndIf
    If Not ok: Break: EndIf
  Wend
  FinishDirectory(d): ProcedureReturn ok
EndProcedure
Procedure.i PrepararEnlaceSDK(destino.s)
  Protected f.i,linea.s,nombre.s,objetivo.s,i.i,c.s
  f=ReadFile(#PB_Any,destino+"/enlaces.tsv"): If Not f: ProcedureReturn 0: EndIf
  If Not CreateDirectory(destino+"/lib") Or PosPermisos(destino+"/lib",493): CloseFile(f): ProcedureReturn 0: EndIf
  While Not Eof(f)
    linea=ReadString(f,#PB_UTF8): If linea="": Continue: EndIf
    nombre=StringField(linea,1,Chr(9)): objetivo=StringField(linea,2,Chr(9))
    If CountString(linea,Chr(9))<>1 Or Left(nombre,3)<>"lib" Or Left(objetivo,3)<>"lib": CloseFile(f): ProcedureReturn 0: EndIf
    For i=1 To Len(nombre+objetivo)
      c=Mid(nombre+objetivo,i,1)
      If Not FindString("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789._+-",c): CloseFile(f): ProcedureReturn 0: EndIf
    Next
    objetivo="/usr/lib/x86_64-linux-gnu/"+objetivo
    If FileSize(objetivo)<1 Or EnlaceSDK(objetivo,destino+"/lib/"+nombre): CloseFile(f): ProcedureReturn 0: EndIf
  Wend
  CloseFile(f): ProcedureReturn 1
EndProcedure
Procedure.i InstalarSDK(origen.s,version.s,aplicar.i)
  Protected destino.s="/opt/pbremote/sdk/"+version,etapa.s,datos.s,paquetes.s,simulacion.s,texto.s,*patron,j.i,r.i,publicado.i,activado.i,enlacePublicado.i,perfilPublicado.i,servicioIntentado.i,activoAnterior.i,habilitadoAnterior.i,reversion.i=1,ok.i=0,motivo.s,habilitadoPrevio.s
  origen=Ejecutar("/usr/bin/readlink","-f "+Comillas(origen))
  If codigoComando Or origen="" Or Left("/opt/pbremote/sdk/",Len(origen)+1)=origen+"/": errorSDK="Origen de SDK no valido o contiene el destino": ProcedureReturn 0: EndIf
  If Not VersionSDK(version) Or Left(origen,1)<>"/" Or tipo(origen)<>-1 Or FileSize(origen+"/compilers/pbcompilerc")<1 Or FileSize(origen+"/compilers/pbcompiler")<1
    errorSDK="Se requiere carpeta oficial extraida, Linux x64, y version explicita": ProcedureReturn 0
  EndIf
  If LimpiarSalida(LeerTexto("/etc/pbremote/revision"))<>#RevisionServidor: errorSDK="Se requiere la instalacion base consolidada compatible": ProcedureReturn 0: EndIf
  If tipo("/opt/purebasic")<>-2: errorSDK="Existe un SDK activo; esta primera version no lo sustituye": ProcedureReturn 0: EndIf
  If tipo("/etc/pbremote/sdk.json")<>-2: errorSDK="Perfil SDK existente; se conserva": ProcedureReturn 0: EndIf
  If tipo(destino)<>-2 Or tipo("/opt/pbremote/enlace-gui")<>-2: errorSDK="Destino de SDK o enlace ocupado": ProcedureReturn 0: EndIf
  PrintN("Plan: SDK "+version+" desde "+origen+"; dependencias de compilacion y visor; enlace privado GTK sin Python.")
  If Not aplicar: PrintN("Anade --aplicar para instalar."): ProcedureReturn 1: EndIf
  paquetes="install -y --no-install-recommends gcc binutils libc6-dev pkg-config libx11-dev libgtk-3-0 xvfb libxtst6 libcurl4 zlib1g libgl1"
  Ejecutar("/usr/bin/apt-get","update",1800000): If codigoComando: errorSDK=diagnostico: ProcedureReturn 0: EndIf
  If Not SimularDependenciasAdmin(paquetes): errorSDK=diagnostico: ProcedureReturn 0: EndIf
  SetEnvironmentVariable("DEBIAN_FRONTEND","noninteractive")
  Ejecutar("/usr/bin/apt-get",paquetes,1800000): If codigoComando: errorSDK=diagnostico: ProcedureReturn 0: EndIf
  If tipo("/opt/pbremote/sdk")=-2
    If Not CreateDirectory("/opt/pbremote/sdk") Or PosPermisos("/opt/pbremote/sdk",493): errorSDK="No se pudo crear el almacen SDK": ProcedureReturn 0: EndIf
  ElseIf tipo("/opt/pbremote/sdk")<>-1: errorSDK="Almacen SDK inseguro": ProcedureReturn 0
  EndIf
  If Not BloquearOperacionesAdmin(): errorSDK=diagnostico: ProcedureReturn 0: EndIf
  *patron=UTF8("/opt/pbremote/sdk/.instalar-XXXXXX")
  If *patron
    If PosCarpetaTemporal(*patron): etapa=PeekS(*patron,-1,#PB_UTF8): EndIf
    FreeMemory(*patron)
  EndIf
  If etapa="": errorSDK="No se pudo preparar la etapa": ProcedureReturn 0: EndIf
  Repeat
    If Not CopiarSDK(origen,etapa+"/sdk"): errorSDK="Copia SDK incompleta, enlace o archivo no regular": Break: EndIf
    texto=Ejecutar(etapa+"/sdk/compilers/pbcompilerc","--version",10000)
    If codigoComando Or Not FindString(texto,"PureBasic "+version+" "): errorSDK="La version del compilador no coincide con la solicitada": Break: EndIf
    datos=baseSDK+"/datos/enlace-gui"
    If Not CopiarSDK(datos,etapa+"/enlace-gui") Or Not PrepararEnlaceSDK(etapa+"/enlace-gui"): errorSDK="No se pudo preparar el enlace GTK": Break: EndIf
    If Not mover(etapa+"/sdk",destino): errorSDK="No se pudo publicar el SDK": Break: EndIf
    publicado=1
    If Not mover(etapa+"/enlace-gui","/opt/pbremote/enlace-gui"): errorSDK="No se pudo publicar el enlace GTK": Break: EndIf
    enlacePublicado=1
    If EnlaceSDK(destino,"/opt/purebasic"): errorSDK="No se pudo activar el SDK": Break: EndIf
    activado=1
    j=CreateJSON(#PB_Any): If Not j: errorSDK="Sin memoria": Break: EndIf
    r=SetJSONObject(JSONValue(j)): SetJSONString(AddJSONMember(r,"version"),version): SetJSONString(AddJSONMember(r,"ruta"),destino)
    perfilPublicado=1 ; Destino reservado: tambien retirar si falla fsync despues del rename.
    ok=PublicarInstalacion("/etc/pbremote/sdk.json",ComposeJSON(j),420): FreeJSON(j)
    If Not ok: errorSDK="No se pudo escribir el perfil de SDK": Else: perfilPublicado=1: EndIf
  Until 1
  PosCerrar(bloqueoOperacion): bloqueoOperacion=-1
  If ok
    texto=Ejecutar("/usr/bin/systemctl","is-active pbremote-gui.service"): activoAnterior=Bool(texto="active")
    texto=Ejecutar("/usr/bin/systemctl","is-enabled pbremote-gui.service"): habilitadoPrevio=texto: habilitadoAnterior=Bool(texto="enabled" Or texto="enabled-runtime")
    servicioIntentado=1
    Ejecutar("/usr/bin/systemctl","enable --now pbremote-gui.service")
    ok=Bool(codigoComando=0): If Not ok: errorSDK="No se pudo activar el visor": EndIf
    If ok
      texto=Ejecutar("/opt/pbremote/bin/diagnostico","--completo",180000)
      PrintN(texto): ok=Bool(codigoComando=0)
      If Not ok: errorSDK="No se confirma la prueba real del sistema: "+diagnostico: EndIf
    EndIf
  EndIf
  If Not ok
    ; Revertir solo los destinos creados por esta invocacion, bajo el bloqueo.
    motivo=errorSDK
    If servicioIntentado
      If Not activoAnterior
        Ejecutar("/usr/bin/systemctl","stop pbremote-gui.service"): If codigoComando: reversion=0: EndIf
      EndIf
      If Not habilitadoAnterior Or habilitadoPrevio="enabled-runtime"
        Ejecutar("/usr/bin/systemctl","disable pbremote-gui.service"): If codigoComando: reversion=0: EndIf
        If habilitadoPrevio="enabled-runtime"
          Ejecutar("/usr/bin/systemctl","enable --runtime pbremote-gui.service"): If codigoComando: reversion=0: EndIf
        EndIf
      EndIf
    EndIf
    If BloquearOperacionesAdmin()
      If Not RetirarCreacionAdmin("/opt/purebasic",activado): reversion=0: EndIf
      If Not RetirarCreacionAdmin("/etc/pbremote/sdk.json",perfilPublicado): reversion=0: EndIf
      If Not RetirarCreacionAdmin("/opt/pbremote/enlace-gui",enlacePublicado,1): reversion=0: EndIf
      If Not RetirarCreacionAdmin(destino,publicado,1): reversion=0: EndIf
    Else: reversion=0
    EndIf
    errorSDK=motivo
    If Not reversion: errorSDK+" REVERSION INCOMPLETA; revisar /opt/purebasic, "+destino+", enlace-gui, sdk.json y el visor antes de reintentar.": EndIf
  EndIf
  If Not borrar(etapa): errorSDK+" Limpieza de etapa pendiente: "+etapa: ok=0: EndIf
  ProcedureReturn ok
EndProcedure
CompilerIf Not Defined(SondaSDK,#PB_Constant)
OpenConsole(): PosUmask(63): PosSenal(13,1)
Define origen.s,version.s,aplicar.i,i.i,ok.i
If PosUsuario()<>0: PrintN("Ejecuta como root."): End 1: EndIf
baseSDK=RTrim(GetPathPart(ProgramFilename()),"/")+"/.."
; El instalador base conserva los datos junto al programa instalado.
If tipo(baseSDK+"/datos/enlace-gui")<>-1: baseSDK=RTrim(GetPathPart(ProgramFilename()),"/")+"/../..": EndIf
For i=0 To CountProgramParameters()-1
  Select ProgramParameter(i)
    Case "--origen": i+1: origen=ProgramParameter(i)
    Case "--version": i+1: version=ProgramParameter(i)
    Case "--aplicar": aplicar=1
    Default: PrintN("Uso: gestionar_sdk --origen /carpeta/purebasic --version 6.41 [--aplicar]"): End 1
  EndSelect
Next
bloqueoInstalacion=PosAbrir("/opt/pbremote/bin",$B0000,0)
If bloqueoInstalacion<0 Or PosBloquear(bloqueoInstalacion,6): PrintN("Base ausente u otra instalacion en curso"): End 1: EndIf
ok=InstalarSDK(origen,version,aplicar)
If bloqueoOperacion>=0: PosCerrar(bloqueoOperacion): EndIf
PosCerrar(bloqueoInstalacion)
If ok And aplicar: PrintN("SDK confirmado con compilacion y captura grafica reales en el VPS."): EndIf
If Not ok: PrintN("SDK NO CONFIRMADO: "+errorSDK): EndIf
End Bool(Not ok)

CompilerEndIf
