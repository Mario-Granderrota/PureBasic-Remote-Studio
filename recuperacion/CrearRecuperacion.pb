XIncludeFile "ComunRecuperacion.pbi"
Global etapaPrivadaRecuperacion.s,temporalSalidaRecuperacion.s
Procedure.s CitaShellRecuperacion(texto.s)
  ProcedureReturn Chr(39)+ReplaceString(texto,Chr(39),Chr(39)+Chr(34)+Chr(39)+Chr(34)+Chr(39))+Chr(39)
EndProcedure
Procedure.i AgregarRutaRecuperacion(arr.i,ruta.s)
  If Not RutaNucleoRecuperacion(ruta): ProcedureReturn #False: EndIf
  If FileSize("/"+ruta)<>-1: SetJSONString(AddJSONElement(arr),ruta): EndIf
  ProcedureReturn #True
EndProcedure
Procedure.i CrearRecuperacion(destino.s,base.s,incluirZona.i)
  Protected *patron,etapa.s,meta.s,j.i,r.i,a.i,e.i,i.i,k.i,linea.s,grupo.s,datos.s,revision.s,home.s,nombre.s,unidad.s,ruta.s,lista.s,huella.s,plantilla.s,antes.s,despues.s,temporal.s,ok.i
  Protected f.i,g.i,n.i,leidos.i,*buf=AllocateMemory(786432),codificado.s,esperado.q
  If Not *buf: ProcedureReturn #False: EndIf
  If tipo(destino)<>-2 Or LCase(GetExtensionPart(destino))<>"sh": PrintN("El destino debe ser un .sh nuevo."): FreeMemory(*buf): ProcedureReturn 0: EndIf
  plantilla=LeerRecuperacion(base+"/plantilla_recuperacion.txt")
  If CountString(plantilla,"@DATOS@")<>1 Or CountString(plantilla,"@HUELLA@")<>1 Or CountString(plantilla,"@REVISION@")<>1: PrintN("Plantilla ausente o incorrecta."): FreeMemory(*buf): ProcedureReturn 0: EndIf
  If FileSize(base+"/bin/restaurar_sistema")<1 Or FileSize("/opt/pbremote/bin/gestor_remoto")<1 Or FileSize("/opt/purebasic/compilers/pbcompilerc")<1: PrintN("Falta el restaurador, el gestor o el SDK."): FreeMemory(*buf): ProcedureReturn 0: EndIf
  If FileSize("/opt/pbremote/bin/puente_ssh")<1 Or FileSize("/etc/systemd/system/pbremote.socket")<1 Or FileSize("/etc/systemd/system/pbremote@.service")<1: PrintN("Falta el puente SSH o las unidades esenciales."): FreeMemory(*buf): ProcedureReturn 0: EndIf
  If Not FindString(LeerRecuperacion("/etc/os-release"),~"VERSION_ID=\"12\"") Or EjecutarRecuperacion("/usr/bin/dpkg","--print-architecture")<>"amd64": PrintN("Generador limitado a Debian 12 amd64."): FreeMemory(*buf): ProcedureReturn 0: EndIf
  *patron=UTF8("/opt/pbremote/.recuperacion-XXXXXX")
  If *patron
    If TemporalRecuperacion(*patron): etapa=PeekS(*patron,-1,#PB_UTF8): EndIf
    FreeMemory(*patron)
  EndIf
  If etapa="": FreeMemory(*buf): ProcedureReturn 0: EndIf
  etapaPrivadaRecuperacion=etapa
  meta=etapa+"/datos_recuperacion": CreateDirectory(meta)
  If Not CopyFile(base+"/bin/restaurar_sistema",meta+"/restaurar_sistema"): FreeMemory(*buf): ProcedureReturn 0: EndIf
  j=CreateJSON(#PB_Any): r=SetJSONObject(JSONValue(j)): a=SetJSONArray(AddJSONMember(r,"cuentas"))
  For i=1 To 2
    nombre=StringField("pbremote|pbbuild",i,"|"): linea=EjecutarRecuperacion("/usr/bin/getent","passwd "+nombre)
    If retornoRecuperacion<>0 Or CountString(linea,":")<>6: PrintN("No se reconoce la cuenta "+nombre): FreeJSON(j): FreeMemory(*buf): ProcedureReturn 0: EndIf
    e=SetJSONObject(AddJSONElement(a)): SetJSONString(AddJSONMember(e,"nombre"),nombre)
    SetJSONInteger(AddJSONMember(e,"uid"),Val(StringField(linea,3,":"))): SetJSONInteger(AddJSONMember(e,"gid"),Val(StringField(linea,4,":")))
    home=StringField(linea,6,":")
    If nombre="pbremote" And home<>"/var/lib/pbremote-ssh" And home<>"/home/pbremote": PrintN("Home SSH no reconocido; no se crea un respaldo incompleto."): FreeJSON(j): FreeMemory(*buf): ProcedureReturn 0: EndIf
    If nombre="pbremote" And FileSize(home+"/.ssh/authorized_keys")<1: PrintN("No se encuentra la autorizacion SSH del gestor."): FreeJSON(j): FreeMemory(*buf): ProcedureReturn 0: EndIf
    SetJSONString(AddJSONMember(e,"home"),home): SetJSONString(AddJSONMember(e,"shell"),StringField(linea,7,":"))
    grupo=EjecutarRecuperacion("/usr/bin/getent","group "+StringField(linea,4,":")): grupo=StringField(grupo,1,":")
    If Not NombreCuentaRecuperacion(grupo): FreeJSON(j): FreeMemory(*buf): ProcedureReturn 0: EndIf
    SetJSONString(AddJSONMember(e,"grupo"),grupo)
    linea=EjecutarRecuperacion("/usr/bin/getent","shadow "+nombre)
    If retornoRecuperacion<>0: PrintN("No se pudo preservar el estado de la cuenta."): FreeJSON(j): FreeMemory(*buf): ProcedureReturn 0: EndIf
    SetJSONString(AddJSONMember(e,"clave"),StringField(linea,2,":"))
  Next
  a=SetJSONArray(AddJSONMember(r,"rutas"))
  For i=1 To 13
    ruta=StringField("opt/pbremote|opt/purebasic|etc/pbremote|srv/pbremote|var/lib/pbremote-ssh|home/pbremote|etc/systemd/system/pbremote.socket|etc/systemd/system/pbremote@.service|etc/systemd/system/pbremote-gui.service|etc/systemd/system/pbremote-zona.socket|etc/systemd/system/pbremote-zona@.service|etc/systemd/system/pbremote-gui.service.d|etc/systemd/system/pbremote@.service.d",i,"|")
    AgregarRutaRecuperacion(a,ruta)
  Next
  ruta=EjecutarRecuperacion("/usr/bin/readlink","-f /opt/purebasic")
  If ruta<>"/opt/purebasic" And Left(ruta,14)<>"/opt/pbremote/"
    If Not RutaNucleoRecuperacion(Mid(ruta,2)): PrintN("El SDK esta fuera de las rutas admitidas."): FreeJSON(j): FreeMemory(*buf): ProcedureReturn 0: EndIf
    AgregarRutaRecuperacion(a,Mid(ruta,2))
  EndIf
  If incluirZona: AgregarRutaRecuperacion(a,"root/Zona_De_Trabajo"): EndIf
  For i=0 To JSONArraySize(a)-1: lista+" "+CitaRecuperacion(GetJSONString(GetJSONElement(a,i))): Next
  a=SetJSONArray(AddJSONMember(r,"red"))
  For i=1 To 2
    ruta=StringField("etc/ssh|etc/wireguard",i,"|")
    If FileSize("/"+ruta)=-2: SetJSONString(AddJSONElement(a),ruta): lista+" "+CitaRecuperacion(ruta): EndIf
  Next
  a=SetJSONArray(AddJSONMember(r,"servicios"))
  For i=1 To 3
    unidad=StringField("pbremote.socket|pbremote-zona.socket|pbremote-gui.service",i,"|")
    If FileSize("/etc/systemd/system/"+unidad)<0: Continue: EndIf
    e=SetJSONObject(AddJSONElement(a)): SetJSONString(AddJSONMember(e,"nombre"),unidad)
    SetJSONBoolean(AddJSONMember(e,"habilitado"),Bool(EjecutarRecuperacion("/usr/bin/systemctl","is-enabled "+unidad)="enabled"))
    SetJSONBoolean(AddJSONMember(e,"activo"),Bool(EjecutarRecuperacion("/usr/bin/systemctl","is-active "+unidad)="active"))
  Next
  revision=Trim(LeerRecuperacion("/etc/pbremote/revision"),Chr(10))
  SetJSONString(AddJSONMember(r,"revision"),revision): SetJSONInteger(AddJSONMember(r,"creado"),Date())
  ok=SaveJSON(j,meta+"/perfil.json",#PB_JSON_PrettyPrint): FreeJSON(j)
  If Not ok: PrintN("No se pudo guardar el perfil."): FreeMemory(*buf): ProcedureReturn 0: EndIf
  PrintN("Creando archivo integrado; se incluyen SDK, proyectos y configuracion privada...")
  datos=etapa+"/datos.tar.gz"
  ruta="--create --gzip --file "+CitaRecuperacion(datos)+" --exclude=opt/pbremote/respaldo-* --exclude=opt/pbremote/.recuperacion-* --exclude=root/Zona_De_Trabajo/Recuperar_RemoteStudio_* --directory /"+lista+" --directory "+CitaRecuperacion(etapa)+" datos_recuperacion"
  EjecutarRecuperacion("/usr/bin/tar",ruta)
  If retornoRecuperacion<>0: PrintN("No se pudo crear una copia consistente. "+errorRecuperacion): PrintN("Carpeta temporal de la operacion: "+etapa): FreeMemory(*buf): ProcedureReturn 0: EndIf
  huella=LCase(FileFingerprint(datos,#PB_Cipher_SHA2,256))
  If Len(huella)<>64: PrintN("No se pudo calcular la huella del archivo integrado."): FreeMemory(*buf): ProcedureReturn 0: EndIf
  plantilla=ReplaceString(plantilla,"@HUELLA@",huella): plantilla=ReplaceString(plantilla,"@REVISION@",CitaShellRecuperacion("Recuperacion Remote Studio "+revision))
  antes=StringField(plantilla,1,"@DATOS@"): despues=StringField(plantilla,2,"@DATOS@")
  temporal=destino+".temporal-"+Str(Random(2147483647))
  If tipo(temporal)<>-2: FreeMemory(*buf): ProcedureReturn 0: EndIf
  temporalSalidaRecuperacion=temporal
  f=CreateFile(#PB_Any,temporal): g=ReadFile(#PB_Any,datos)
  If Not f Or Not g
    If f: CloseFile(f): EndIf
    If g: CloseFile(g): EndIf
    FreeMemory(*buf): ProcedureReturn 0
  EndIf
  WriteString(f,antes,#PB_UTF8): esperado=StringByteLength(antes,#PB_UTF8)
  While Not Eof(g)
    leidos=ReadData(g,*buf,786432): If leidos<1: Break: EndIf
    codificado=Base64Encoder(*buf,leidos): WriteString(f,codificado+Chr(10),#PB_UTF8): esperado+Len(codificado)+1
  Wend
  CloseFile(g): WriteString(f,despues,#PB_UTF8): esperado+StringByteLength(despues,#PB_UTF8): CloseFile(f): FreeMemory(*buf)
  If FileSize(temporal)<>esperado: PrintN("Escritura incompleta."): ProcedureReturn 0: EndIf
  SetFileAttributes(temporal,#PB_FileSystem_ReadUser|#PB_FileSystem_WriteUser|#PB_FileSystem_ExecUser)
  PrintN("Verificando el .sh generado antes de publicarlo...")
  EjecutarRecuperacion("/bin/sh",CitaRecuperacion(temporal)+" --verificar")
  If retornoRecuperacion<>0: PrintN("El archivo no supera su verificacion; no se publica."): ProcedureReturn 0: EndIf
  If Not mover(temporal,destino): PrintN("No se pudo publicar el archivo."): ProcedureReturn 0: EndIf
  temporalSalidaRecuperacion=""
  ; La copia temporal contiene identidades: retirar solo el directorio propio.
  EjecutarRecuperacion("/usr/bin/rm","-rf -- "+CitaRecuperacion(etapa)): etapaPrivadaRecuperacion=""
  PrintN("Archivo de recuperacion creado: "+destino)
  PrintN("SHA-256: "+LCase(FileFingerprint(destino,#PB_Cipher_SHA2,256)))
  PrintN("Contiene datos y claves privadas del servidor. Guardalo fuera del VPS y no lo publiques.")
  PrintN("La integridad se ha comprobado; la restauracion funcional requiere una prueba en otro VPS Debian 12 amd64.")
  ProcedureReturn 1
EndProcedure
CompilerIf Not Defined(SondaCrearRecuperacion,#PB_Constant)
OpenConsole(): MascaraRecuperacion(63)
If IdentidadEfectiva()<>0: PrintN("Ejecuta como root."): End 1: EndIf
Define base.s=RTrim(GetPathPart(ProgramFilename()),"/")+"/..",destino.s,conZona.i=1,correcto.i,admin.i,operacion.i
If CountProgramParameters()<1 Or CountProgramParameters()>2: PrintN("Uso: crear_recuperacion /root/Zona_De_Trabajo/Recuperar_RemoteStudio_FECHA.sh [--sin-zona]"): End 1: EndIf
destino=ProgramParameter(0)
If Left(GetFilePart(destino),Len("Recuperar_RemoteStudio_"))<>"Recuperar_RemoteStudio_": PrintN("Usa un nombre Recuperar_RemoteStudio_FECHA.sh para excluir los respaldos anteriores."): End 1: EndIf
If Left(destino,1)<>"/" Or CitaRecuperacion(destino)="": PrintN("Indica una ruta absoluta sin comillas ni saltos."): End 1: EndIf
If CountProgramParameters()=2
  If ProgramParameter(1)<>"--sin-zona": PrintN("Opcion no reconocida."): End 1: EndIf
  conZona=0
EndIf
admin=AbrirRecuperacion("/opt/pbremote/bin",$B0000,0): operacion=AbrirRecuperacion("/var/cache/pbremote/operaciones.lock",$A0000,0)
If admin>=0 And operacion>=0 And BloquearRecuperacion(admin,6)=0 And BloquearRecuperacion(operacion,6)=0
  correcto=CrearRecuperacion(destino,base,conZona)
Else: PrintN("Hay un trabajo remoto o actualizacion. Cierra Remote Studio y repite.")
EndIf
If temporalSalidaRecuperacion<>"": DeleteFile(temporalSalidaRecuperacion): EndIf
If etapaPrivadaRecuperacion<>"": EjecutarRecuperacion("/usr/bin/rm","-rf -- "+CitaRecuperacion(etapaPrivadaRecuperacion)): EndIf
If operacion>=0: CerrarRecuperacion(operacion): EndIf
If admin>=0: CerrarRecuperacion(admin): EndIf
End Bool(Not correcto)
CompilerEndIf
