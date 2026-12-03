EnableExplicit
XIncludeFile "../../comun/linux/Manifiesto.pbi"
ImportC ""
  PropietarioBase.l(ruta.p-utf8,usuario.l,grupo.l) As "chown"
EndImport
Global raizPaquete.s,errorBase.s,usuarioRemotoCreado.i,usuarioCompiladorCreado.i,datosBaseCreados.i,socketsBaseIntentados.i
Global NewList rutasCreadas.s()
Procedure.i OrdenBase(archivo.s,parametros.s,plazo.i=35000)
  Protected registroOrden.s=Ejecutar(archivo,parametros,plazo)
  If codigoComando: errorBase=archivo+": "+LimpiarSalida(diagnostico+Chr(10)+registroOrden): ProcedureReturn 0: EndIf
  ProcedureReturn 1
EndProcedure
Procedure.i CrearBase(ruta.s,modo.i,compilador.i=0)
  If tipo(ruta)<>-2 Or Not CreateDirectory(ruta): errorBase="No se pudo crear "+ruta: ProcedureReturn 0: EndIf
  AddElement(rutasCreadas()): rutasCreadas()=ruta
  If PosPermisos(ruta,modo): ProcedureReturn 0: EndIf
  If compilador: ProcedureReturn OrdenBase("/usr/bin/chown","pbbuild:pbbuild "+Comillas(ruta)): EndIf
  ProcedureReturn 1
EndProcedure
Procedure.i ArchivoBase(ruta.s,texto.s,modo.i)
  If tipo(ruta)<>-2: errorBase="Destino ocupado: "+ruta: ProcedureReturn 0: EndIf
  AddElement(rutasCreadas()): rutasCreadas()=ruta
  If Not PublicarInstalacion(ruta,texto,modo): errorBase="No se pudo publicar "+ruta: ProcedureReturn 0: EndIf
  ProcedureReturn 1
EndProcedure
Procedure.i RevertirBase()
  Protected ok.i=1
  If socketsBaseIntentados
    Ejecutar("/usr/bin/systemctl","stop pbremote.socket pbremote-zona.socket")
    If codigoComando: ok=0: EndIf
    Ejecutar("/usr/bin/systemctl",~"stop \"pbremote@*.service\" \"pbremote-zona@*.service\"")
    If codigoComando: ok=0: EndIf
    Ejecutar("/usr/bin/systemctl","disable pbremote.socket pbremote-zona.socket")
    If codigoComando: ok=0: EndIf
  EndIf
  If Not RetirarCreacionAdmin("/opt/pbremote/datos",datosBaseCreados,1): ok=0: EndIf
  If LastElement(rutasCreadas())
    Repeat
      If tipo(rutasCreadas())=-1
        ; Conservar archivos que hayan aparecido despues de crear el directorio.
        If Not DeleteDirectory(rutasCreadas(),"",0): ok=0: EndIf
      ElseIf tipo(rutasCreadas())<>-2
        If PosQuitar(rutasCreadas()): ok=0: EndIf
      EndIf
    Until Not PreviousElement(rutasCreadas())
  EndIf
  If usuarioRemotoCreado
    Ejecutar("/usr/sbin/userdel","pbremote"): If codigoComando: ok=0: EndIf
  EndIf
  If usuarioCompiladorCreado
    Ejecutar("/usr/sbin/userdel","pbbuild"): If codigoComando: ok=0: EndIf
  EndIf
  Ejecutar("/usr/bin/systemctl","daemon-reload"): If codigoComando: ok=0: EndIf
  ProcedureReturn ok
EndProcedure
Procedure.i IPv4Base(texto.s)
  Protected i.i,k.i,parte.s
  If CountString(texto,".")<>3: ProcedureReturn 0: EndIf
  For i=1 To 4
    parte=StringField(texto,i,".")
    If parte="" Or Len(parte)>3: ProcedureReturn 0: EndIf
    For k=1 To Len(parte): If Mid(parte,k,1)<"0" Or Mid(parte,k,1)>"9": ProcedureReturn 0: EndIf: Next
    If Val(parte)>255 Or Str(Val(parte))<>parte: ProcedureReturn 0: EndIf
  Next
  ProcedureReturn Bool(texto<>"0.0.0.0" And texto<>"255.255.255.255")
EndProcedure
Procedure.i InstalarBase(cliente.s,claveArchivo.s,aplicar.i)
  Protected sistema.s=LeerTexto("/etc/os-release"),clave.s=LimpiarSalida(LeerTexto(claveArchivo)),i.i,nombre.s,ruta.s,texto.s,simulacion.s,paquetes.s,estado.s
  If Not FindString(Chr(10)+sistema,Chr(10)+"ID=debian"+Chr(10)) Or Not FindString(sistema,~"VERSION_ID=\"12\"") Or Ejecutar("/usr/bin/dpkg","--print-architecture")<>"amd64": errorBase="Primera plataforma admitida: Debian 12 amd64": ProcedureReturn 0: EndIf
  If Not IPv4Base(cliente) Or StringField(clave,1," ")<>"ssh-ed25519" Or FindString(clave,Chr(10)) Or FindString(clave,Chr(13)): errorBase="Se requiere IPv4 del cliente y clave publica Ed25519": ProcedureReturn 0: EndIf
  If Not OrdenBase("/usr/bin/ssh-keygen","-l -f "+Comillas(claveArchivo)): ProcedureReturn 0: EndIf
  For i=1 To 4
    ruta=StringField("/opt/pbremote|/etc/pbremote|/srv/pbremote|/var/lib/pbremote-ssh",i,"|")
    If tipo(ruta)<>-2: errorBase="Instalacion existente; se conserva "+ruta: ProcedureReturn 0: EndIf
  Next
  For i=1 To 5
    nombre=StringField("pbremote.socket|pbremote@.service|pbremote-zona.socket|pbremote-zona@.service|pbremote-gui.service",i,"|")
    If tipo("/etc/systemd/system/"+nombre)<>-2: errorBase="Unidad existente: "+nombre: ProcedureReturn 0: EndIf
  Next
  If tipo("/var/cache/pbremote")<>-2: errorBase="Cache existente; no se sustituye": ProcedureReturn 0: EndIf
  For i=1 To 2
    nombre=StringField("pbremote|pbbuild",i,"|")
    texto=Ejecutar("/usr/bin/getent","passwd "+nombre): If codigoComando<>2: errorBase="Cuenta existente o consulta fallida: "+nombre: ProcedureReturn 0: EndIf
    texto=Ejecutar("/usr/bin/getent","group "+nombre): If codigoComando<>2: errorBase="Grupo existente o consulta fallida: "+nombre: ProcedureReturn 0: EndIf
  Next
  For i=1 To 12
    nombre=StringField("gestor_remoto|puente_ssh|aislar_trabajo|gcc|zona_remota|grafico_servicio|grafico_agente|consola_agente|gestionar_sdk|diagnostico|crear_recuperacion|restaurar_sistema",i,"|")
    If tipo(raizPaquete+"/bin/"+nombre)<1: errorBase="Falta binario de distribucion: "+nombre: ProcedureReturn 0: EndIf
  Next
  PrintN("Plan: cuentas pbremote y pbbuild; SSH restringido a "+cliente+"; proyectos y zona de trabajo; aislamiento nativo.")
  PrintN("La red, WireGuard y la configuracion general de SSH se conservan. No se instala el SDK en esta fase.")
  If Not aplicar: PrintN("Plan revisado. Anade --aplicar para instalar."): ProcedureReturn 1: EndIf
  If Not ValidarManifiestoAdmin(raizPaquete): errorBase=diagnostico: ProcedureReturn 0: EndIf
  paquetes="install -y --no-install-recommends openssh-server bubblewrap util-linux"
  If Not OrdenBase("/usr/bin/apt-get","update",1800000): ProcedureReturn 0: EndIf
  If Not SimularDependenciasAdmin(paquetes): errorBase=diagnostico: ProcedureReturn 0: EndIf
  SetEnvironmentVariable("DEBIAN_FRONTEND","noninteractive")
  If Not OrdenBase("/usr/bin/apt-get",paquetes,1800000): ProcedureReturn 0: EndIf
  If Not OrdenBase("/usr/sbin/useradd","--system --user-group --no-create-home --home-dir /nonexistent --shell /usr/sbin/nologin pbbuild"): ProcedureReturn 0: EndIf
  usuarioCompiladorCreado=1
  If Not OrdenBase("/usr/sbin/useradd","--system --user-group --no-create-home --home-dir /var/lib/pbremote-ssh --shell /bin/sh pbremote"): ProcedureReturn 0: EndIf
  usuarioRemotoCreado=1
  If Not CrearBase("/opt/pbremote",493) Or Not CrearBase("/opt/pbremote/bin",493) Or Not CrearBase("/etc/pbremote",493): ProcedureReturn 0: EndIf
  If Not CrearBase("/var/lib/pbremote-ssh",493) Or Not CrearBase("/var/lib/pbremote-ssh/.ssh",493): ProcedureReturn 0: EndIf
  If Not CrearBase("/srv/pbremote",448,1) Or Not CrearBase("/srv/pbremote/proyectos",448,1) Or Not CrearBase("/srv/pbremote/resultados",448,1) Or Not CrearBase("/srv/pbremote/temporales",448,1): ProcedureReturn 0: EndIf
  If Not CrearBase("/var/cache/pbremote",448,1) Or Not CrearBase("/var/cache/pbremote/trabajos",448,1) Or Not CrearBase("/var/cache/pbremote/pruebas",448,1): ProcedureReturn 0: EndIf
  If Not ArchivoBase("/var/cache/pbremote/operaciones.lock","",384) Or Not OrdenBase("/usr/bin/chown","pbbuild:pbbuild /var/cache/pbremote/operaciones.lock"): ProcedureReturn 0: EndIf
  If tipo("/root/Zona_De_Trabajo")=-2
    If Not CrearBase("/root/Zona_De_Trabajo",448): ProcedureReturn 0: EndIf
  ElseIf tipo("/root/Zona_De_Trabajo")<>-1: errorBase="Zona de trabajo insegura": ProcedureReturn 0
  EndIf
  For i=1 To 12
    nombre=StringField("gestor_remoto|puente_ssh|aislar_trabajo|gcc|zona_remota|grafico_servicio|grafico_agente|consola_agente|gestionar_sdk|diagnostico|crear_recuperacion|restaurar_sistema",i,"|")
    ruta="/opt/pbremote/bin/"+nombre
    AddElement(rutasCreadas()): rutasCreadas()=ruta
    If Not PublicarBinario(raizPaquete+"/bin/"+nombre,ruta,493): errorBase="Error publicando "+nombre: ProcedureReturn 0: EndIf
    If PropietarioBase(ruta,0,0): errorBase="Error de propietario: "+nombre: ProcedureReturn 0: EndIf
  Next
  If tipo("/opt/pbremote/datos")<>-2 Or Not CreateDirectory("/opt/pbremote/datos"): errorBase="Destino de datos ocupado": ProcedureReturn 0: EndIf
  datosBaseCreados=1
  If Not CopyDirectory(raizPaquete+"/datos","/opt/pbremote/datos","",#PB_FileSystem_Recursive)
    errorBase="No se pudieron copiar los datos auxiliares": ProcedureReturn 0
  EndIf
  If Not OrdenBase("/usr/bin/chown","-R --no-dereference root:root /opt/pbremote/datos"): ProcedureReturn 0: EndIf
  If Not ArchivoBase("/opt/pbremote/plantilla_recuperacion.txt",LeerTexto(raizPaquete+"/plantilla_recuperacion.txt"),420): ProcedureReturn 0: EndIf
  clave="from="+Chr(34)+cliente+Chr(34)+",restrict,command="+Chr(34)+"/opt/pbremote/bin/puente_ssh"+Chr(34)+" "+StringField(clave,1," ")+" "+StringField(clave,2," ")+" pbremote"+Chr(10)
  If Not ArchivoBase("/var/lib/pbremote-ssh/.ssh/authorized_keys",clave,420) Or Not ArchivoBase("/etc/pbremote/revision",#RevisionServidor+Chr(10),420): ProcedureReturn 0: EndIf
  For i=1 To 5
    nombre=StringField("pbremote.socket|pbremote@.service|pbremote-zona.socket|pbremote-zona@.service|pbremote-gui.service",i,"|")
    texto=LeerTexto(raizPaquete+"/unidades/"+nombre)
    If texto="" Or Not ArchivoBase("/etc/systemd/system/"+nombre,texto,420): ProcedureReturn 0: EndIf
  Next
  If Not OrdenBase("/usr/bin/systemctl","daemon-reload"): ProcedureReturn 0: EndIf
  socketsBaseIntentados=1
  If Not OrdenBase("/usr/bin/systemctl","enable --now pbremote.socket pbremote-zona.socket"): ProcedureReturn 0: EndIf
  If Not OrdenBase("/usr/sbin/sshd","-t"): ProcedureReturn 0: EndIf
  estado=SolicitarVPS(~"{\"v\":0,\"op\":\"zona_listar\",\"ruta\":\"\",\"desde\":0,\"version\":\"\"}")
  If estado="": errorBase="No se confirma el lector de zona: "+diagnostico: ProcedureReturn 0: EndIf
  If Not OrdenBase("/opt/pbremote/bin/diagnostico","",180000): errorBase="No se confirma el aislamiento nativo: "+errorBase: ProcedureReturn 0: EndIf
  ProcedureReturn 1
EndProcedure
CompilerIf Not Defined(SondaBase,#PB_Constant)
OpenConsole(): PosUmask(63): PosSenal(13,1)
Define cliente.s,clave.s,aplicar.i,i.i,ok.i
If PosUsuario()<>0: PrintN("Ejecuta como root en el VPS de destino."): End 1: EndIf
raizPaquete=RTrim(GetPathPart(ProgramFilename()),"/")+"/.."
For i=0 To CountProgramParameters()-1
  Select ProgramParameter(i)
    Case "--cliente": i+1: cliente=ProgramParameter(i)
    Case "--clave-publica": i+1: clave=ProgramParameter(i)
    Case "--aplicar": aplicar=1
    Default: PrintN("Uso: instalar_base --cliente IPv4 --clave-publica /ruta/clave.pub [--aplicar]"): End 1
  EndSelect
Next
If aplicar
  bloqueoInstalacion=PosAbrir("/run/pbremote-instalar.lock",$A0042,384)
  If bloqueoInstalacion<0 Or PosBloquear(bloqueoInstalacion,6): PrintN("Otra instalacion base esta en curso"): End 1: EndIf
EndIf
If Left(clave,1)<>"/": clave=GetCurrentDirectory()+clave: EndIf
SetCurrentDirectory(raizPaquete)
ok=InstalarBase(cliente,clave,aplicar)
If Not ok
  PrintN("INSTALACION NO CONFIRMADA: "+errorBase)
  If usuarioCompiladorCreado Or usuarioRemotoCreado
    If Not RevertirBase(): PrintN("REVERSION INCOMPLETA: revisa cuentas, unidades y rutas pbremote; se conservan los directorios que no esten vacios."): EndIf
  EndIf
ElseIf aplicar: PrintN("BASE INSTALADA. Configura el cliente con tu IP del VPS, puerto SSH, clave privada y known_hosts verificado.")
EndIf
If bloqueoInstalacion>=0: PosCerrar(bloqueoInstalacion): EndIf
End Bool(Not ok)

CompilerEndIf
