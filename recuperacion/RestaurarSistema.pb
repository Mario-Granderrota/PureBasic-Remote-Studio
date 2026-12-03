XIncludeFile "ComunRecuperacion.pbi"
Procedure.i FijarClaveRecuperacion(nombre.s,clave.s)
  ; El estado de la clave viaja por stdin, nunca en argumentos visibles de proceso.
  Protected p.i=RunProgram("/usr/sbin/chpasswd","--encrypted","",#PB_Program_Open|#PB_Program_Write|#PB_Program_Error),linea.s=nombre+":"+clave+Chr(10),*datos=UTF8(linea),n.i,ok.i
  If Not p Or Not *datos
    If p: KillProgram(p): CloseProgram(p): EndIf
    If *datos: FreeMemory(*datos): EndIf
    ProcedureReturn #False
  EndIf
  n=WriteProgramData(p,*datos,StringByteLength(linea,#PB_UTF8)): FreeMemory(*datos)
  WriteProgramData(p,#PB_Program_Eof,0): WaitProgram(p): ok=Bool(n=StringByteLength(linea,#PB_UTF8) And ProgramExitCode(p)=0): CloseProgram(p)
  ProcedureReturn ok
EndProcedure
Procedure.i RestaurarSistema(archivo.s,base.s,conRed.i)
  Protected j.i=LoadJSON(#PB_Any,base+"/perfil.json"),r.i,a.i,e.i,i.i,nombre.s,grupo.s,linea.s,actual.s,uid.i,gid.i,home.s,shell.s,clave.s,parametros.s,ruta.s,lista.s,simulacion.s,os.s,obligatorias.i,nombres.s,identidades.s,grupos.s,gids.s
  Protected NewMap rutasVistas.i()
  If Not j: PrintN("Perfil de recuperacion no valido."): ProcedureReturn 0: EndIf
  r=JSONValue(j)
  If JSONType(r)<>#PB_JSON_Object: FreeJSON(j): ProcedureReturn 0: EndIf
  os=LeerRecuperacion("/etc/os-release")
  If Not FindString(Chr(10)+os+Chr(10),Chr(10)+"ID=debian"+Chr(10)) Or Not FindString(os,~"VERSION_ID=\"12\"") Or EjecutarRecuperacion("/usr/bin/dpkg","--print-architecture")<>"amd64": PrintN("Se requiere Debian 12 amd64."): FreeJSON(j): ProcedureReturn 0: EndIf
  For i=1 To 4
    ruta=StringField("/opt/pbremote|/opt/purebasic|/etc/pbremote|/srv/pbremote",i,"|")
    If Not DestinoLibreRecuperacion(ruta): PrintN("El destino ya contiene "+ruta+". No se sobrescribe una instalacion."): FreeJSON(j): ProcedureReturn 0: EndIf
  Next
  a=GetJSONMember(r,"cuentas")
  If Not a Or JSONType(a)<>#PB_JSON_Array Or JSONArraySize(a)<>2: FreeJSON(j): ProcedureReturn 0: EndIf
  ; Validar nombres e identidades antes de instalar paquetes o escribir datos.
  For i=0 To 1
    e=GetJSONElement(a,i): nombre=CadenaRecuperacion(e,"nombre"): grupo=CadenaRecuperacion(e,"grupo")
    uid=IdentidadPerfilRecuperacion(e,"uid"): gid=IdentidadPerfilRecuperacion(e,"gid")
    If (nombre<>"pbremote" And nombre<>"pbbuild") Or Not NombreCuentaRecuperacion(grupo) Or uid<1 Or gid<1: FreeJSON(j): ProcedureReturn 0: EndIf
    If FindString(nombres,"|"+nombre+"|") Or FindString(identidades,"|"+Str(uid)+"|") Or FindString(grupos,"|"+grupo+"|") Or FindString(gids,"|"+Str(gid)+"|"): PrintN("Identidades duplicadas en el perfil."): FreeJSON(j): ProcedureReturn 0: EndIf
    nombres+"|"+nombre+"|": identidades+"|"+Str(uid)+"|": grupos+"|"+grupo+"|": gids+"|"+Str(gid)+"|"
    If Not IdentidadLibreRecuperacion("passwd",nombre) Or Not IdentidadLibreRecuperacion("passwd",Str(uid)): PrintN("Nombre o UID ya ocupado: "+nombre+". Se conserva el sistema de destino."): FreeJSON(j): ProcedureReturn 0: EndIf
    If Not IdentidadLibreRecuperacion("group",grupo) Or Not IdentidadLibreRecuperacion("group",Str(gid)): PrintN("Grupo o GID ya ocupado: "+grupo): FreeJSON(j): ProcedureReturn 0: EndIf
  Next
  a=GetJSONMember(r,"rutas"): If Not a Or JSONType(a)<>#PB_JSON_Array Or JSONArraySize(a)<4 Or JSONArraySize(a)>20: FreeJSON(j): ProcedureReturn 0: EndIf
  For i=0 To JSONArraySize(a)-1
    ruta=GetJSONString(GetJSONElement(a,i))
    If Not RutaNucleoRecuperacion(ruta): PrintN("Ruta de restauracion no admitida."): FreeJSON(j): ProcedureReturn 0: EndIf
    If ruta="opt/pbremote" Or ruta="opt/purebasic" Or ruta="etc/pbremote" Or ruta="srv/pbremote": obligatorias+1: EndIf
    If FindMapElement(rutasVistas(),ruta) Or Not DestinoLibreRecuperacion("/"+ruta): PrintN("Ruta repetida u ocupada: "+ruta): FreeJSON(j): ProcedureReturn 0: EndIf
    AddMapElement(rutasVistas(),ruta): rutasVistas()=1
    lista+" "+CitaRecuperacion(ruta)
  Next
  If obligatorias<>4: PrintN("Faltan rutas esenciales del perfil."): FreeJSON(j): ProcedureReturn 0: EndIf
  If Not DestinoLibreRecuperacion("/var/cache/pbremote"): PrintN("Cache existente; se conserva."): FreeJSON(j): ProcedureReturn 0: EndIf
  a=GetJSONMember(r,"cuentas")
  For i=0 To 1
    e=GetJSONElement(a,i): nombre=CadenaRecuperacion(e,"nombre"): home=CadenaRecuperacion(e,"home"): shell=CadenaRecuperacion(e,"shell")
    If nombre="pbremote"
      If (home<>"/var/lib/pbremote-ssh" And home<>"/home/pbremote") Or (shell<>"/bin/sh" And shell<>"/bin/bash"): PrintN("Cuenta SSH incompatible."): FreeJSON(j): ProcedureReturn 0: EndIf
      If Not FindMapElement(rutasVistas(),Mid(home,2)): PrintN("Falta el hogar SSH en el perfil."): FreeJSON(j): ProcedureReturn 0: EndIf
    Else
      If home<>"/nonexistent" Or (shell<>"/usr/sbin/nologin" And shell<>"/bin/false"): PrintN("Cuenta de aislamiento incompatible."): FreeJSON(j): ProcedureReturn 0: EndIf
    EndIf
  Next
  PrintN("Instalando dependencias Debian. Puede tardar varios minutos...")
  EjecutarRecuperacion("/usr/bin/apt-get","update")
  If retornoRecuperacion<>0: PrintN("No se pudo actualizar el indice apt."): FreeJSON(j): ProcedureReturn 0: EndIf
  parametros="install -y --no-install-recommends bubblewrap gcc binutils libc6-dev pkg-config libx11-dev libgtk-3-0 xvfb libxtst6 libcurl4 zlib1g libgl1 openssh-server sudo util-linux wireguard-tools iproute2"
  simulacion=EjecutarRecuperacion("/usr/bin/apt-get","-s "+parametros)
  If retornoRecuperacion<>0 Or FindString(simulacion,"Inst python") Or FindString(simulacion,"Inst libpython") Or FindString(simulacion,"Inst pypy")
    PrintN("La simulacion apt ha fallado o requiere Python; no se instalan dependencias."): FreeJSON(j): ProcedureReturn 0
  EndIf
  SetEnvironmentVariable("DEBIAN_FRONTEND","noninteractive")
  EjecutarRecuperacion("/usr/bin/apt-get",parametros)
  If retornoRecuperacion<>0: PrintN("No se pudieron instalar las dependencias."): FreeJSON(j): ProcedureReturn 0: EndIf
  a=GetJSONMember(r,"cuentas")
  For i=0 To 1
    e=GetJSONElement(a,i): nombre=CadenaRecuperacion(e,"nombre"): grupo=CadenaRecuperacion(e,"grupo")
    uid=IdentidadPerfilRecuperacion(e,"uid"): gid=IdentidadPerfilRecuperacion(e,"gid")
    home=CadenaRecuperacion(e,"home"): shell=CadenaRecuperacion(e,"shell"): clave=CadenaRecuperacion(e,"clave")
    If CitaRecuperacion(home)="" Or CitaRecuperacion(shell)="" Or CitaRecuperacion(clave)="": FreeJSON(j): ProcedureReturn 0: EndIf
    If Not IdentidadLibreRecuperacion("passwd",nombre) Or Not IdentidadLibreRecuperacion("passwd",Str(uid)) Or Not IdentidadLibreRecuperacion("group",grupo) Or Not IdentidadLibreRecuperacion("group",Str(gid)): PrintN("Identidad ocupada despues de instalar dependencias; no se continua."): FreeJSON(j): ProcedureReturn 0: EndIf
    EjecutarRecuperacion("/usr/sbin/groupadd","--gid "+Str(gid)+" "+grupo)
    If retornoRecuperacion<>0: PrintN("No se pudo crear el grupo "+grupo): FreeJSON(j): ProcedureReturn 0: EndIf
    parametros="--system --no-create-home --uid "+Str(uid)+" --gid "+Str(gid)+" --home-dir "+CitaRecuperacion(home)+" --shell "+CitaRecuperacion(shell)+" "+nombre
    EjecutarRecuperacion("/usr/sbin/useradd",parametros)
    If retornoRecuperacion<>0 Or Not FijarClaveRecuperacion(nombre,clave): PrintN("No se pudo crear o configurar la cuenta "+nombre): FreeJSON(j): ProcedureReturn 0: EndIf
  Next
  PrintN("Restaurando SDK, proyectos, configuracion y unidades...")
  EjecutarRecuperacion("/usr/bin/tar","--extract --gzip --preserve-permissions --numeric-owner --keep-old-files --file "+CitaRecuperacion(archivo)+" --directory / --"+lista)
  If retornoRecuperacion<>0: PrintN("Extraccion incompleta. No se activan los servicios. "+errorRecuperacion): FreeJSON(j): ProcedureReturn 0: EndIf
  For i=0 To 3
    ruta=StringField("/var/cache/pbremote|/var/cache/pbremote/trabajos|/var/cache/pbremote/pruebas|/srv/pbremote/temporales",i+1,"|")
    EjecutarRecuperacion("/usr/bin/install","-d -o pbbuild -g pbbuild -m 0700 "+ruta)
    If retornoRecuperacion<>0: PrintN("No se pudo preparar la cache."): FreeJSON(j): ProcedureReturn 0: EndIf
  Next
  EjecutarRecuperacion("/usr/bin/install","-o pbbuild -g pbbuild -m 0600 /dev/null /var/cache/pbremote/operaciones.lock")
  If retornoRecuperacion<>0: PrintN("No se pudo preparar el bloqueo de operaciones."): FreeJSON(j): ProcedureReturn 0: EndIf
  If conRed
    ; Conservar la configuracion SSH y WireGuard nueva antes de sustituirla.
    ruta=EjecutarRecuperacion("/usr/bin/mktemp","-d /root/red-anterior-pbremote.XXXXXXXX")
    If ruta="": FreeJSON(j): ProcedureReturn 0: EndIf
    EjecutarRecuperacion("/usr/bin/cp","-a /etc/ssh "+CitaRecuperacion(ruta+"/ssh"))
    If retornoRecuperacion<>0: FreeJSON(j): ProcedureReturn 0: EndIf
    If FileSize("/etc/wireguard")=-2: EjecutarRecuperacion("/usr/bin/cp","-a /etc/wireguard "+CitaRecuperacion(ruta+"/wireguard")): EndIf
    a=GetJSONMember(r,"red")
    If a And JSONType(a)=#PB_JSON_Array
      lista=""
      For i=0 To JSONArraySize(a)-1
        actual=GetJSONString(GetJSONElement(a,i))
        If actual<>"etc/ssh" And actual<>"etc/wireguard": FreeJSON(j): ProcedureReturn 0: EndIf
        lista+" "+CitaRecuperacion(actual)
      Next
      If lista<>""
        EjecutarRecuperacion("/usr/bin/tar","-xzpf "+CitaRecuperacion(archivo)+" -C / --numeric-owner --"+lista)
        If retornoRecuperacion<>0: PrintN("No se pudo recuperar la red. Copia anterior: "+ruta): FreeJSON(j): ProcedureReturn 0: EndIf
      EndIf
    EndIf
    EjecutarRecuperacion("/usr/sbin/sshd","-t")
    If retornoRecuperacion<>0
      EjecutarRecuperacion("/usr/bin/cp","-a "+CitaRecuperacion(ruta+"/ssh/.")+" /etc/ssh/")
      PrintN("La configuracion SSH no es valida; se conserva el servicio en ejecucion. Copia: "+ruta): FreeJSON(j): ProcedureReturn 0
    EndIf
    EjecutarRecuperacion("/usr/bin/systemctl","reload ssh.service")
    PrintN("SSH recuperado. Configuracion anterior: "+ruta)
    PrintN("WireGuard se ha copiado, pero NO se inicia automaticamente: comprueba interfaz, firewall y Endpoint antes de activarlo.")
  EndIf
  EjecutarRecuperacion("/usr/bin/systemctl","daemon-reload")
  If retornoRecuperacion<>0: PrintN("No se pudo recargar systemd."): FreeJSON(j): ProcedureReturn 0: EndIf
  a=GetJSONMember(r,"servicios")
  If a And JSONType(a)=#PB_JSON_Array
    For i=0 To JSONArraySize(a)-1
      e=GetJSONElement(a,i): nombre=CadenaRecuperacion(e,"nombre")
      If nombre<>"pbremote.socket" And nombre<>"pbremote-zona.socket" And nombre<>"pbremote-gui.service": FreeJSON(j): ProcedureReturn 0: EndIf
      If GetJSONBoolean(GetJSONMember(e,"habilitado"))
        EjecutarRecuperacion("/usr/bin/systemctl","enable "+nombre)
        If retornoRecuperacion<>0: PrintN("No se pudo habilitar "+nombre): FreeJSON(j): ProcedureReturn 0: EndIf
      EndIf
      If GetJSONBoolean(GetJSONMember(e,"activo"))
        EjecutarRecuperacion("/usr/bin/systemctl","start "+nombre)
        If retornoRecuperacion<>0: PrintN("No se pudo iniciar "+nombre): FreeJSON(j): ProcedureReturn 0: EndIf
      EndIf
    Next
  EndIf
  FreeJSON(j)
  PrintN("Restauracion de archivos y servicios terminada. Verifica conexion, aislamiento y una prueba real antes de darla por operativa.")
  ProcedureReturn 1
EndProcedure
CompilerIf Not Defined(SondaRestauracionSistema,#PB_Constant)
OpenConsole(): MascaraRecuperacion(63): SenalRecuperacion(13,1)
If IdentidadEfectiva()<>0: PrintN("Ejecuta como root."): End 1: EndIf
If CountProgramParameters()<2 Or CountProgramParameters()>3: PrintN("Herramienta interna del .sh de recuperacion."): End 1: EndIf
Define correcto.i=RestaurarSistema(ProgramParameter(0),ProgramParameter(1),Bool(ProgramParameter(2)="--con-red-y-ssh"))
End Bool(Not correcto)
CompilerEndIf
