Declare.s RevisionArbol(ruta.s)
Procedure.i PublicarSubida(base.s,ruta.s)
  Protected datos.s,h.s,anterior.s,actual.s,*p,t.i,viejo.q,nuevas.i,i.i,rel.s
  If Not EsCadena("datos") Or Not EsCadena("sha256") Or Not EsCadena("anterior"): ProcedureReturn Fallo("Campos de transferencia invalidos"): EndIf
  datos=Cadena("datos"): h=Cadena("sha256"): anterior=Cadena("anterior")
  If Not HuellaValida(h) Or Len(datos)>((#MaxArchivo+2)/3)*4+4: ProcedureReturn Fallo("Datos invalidos"): EndIf
  viejo=tipo(base+"/"+ruta)
  If viejo>=0
    actual=Hash(base+"/"+ruta)
    If Not HuellaValida(actual): ProcedureReturn Fallo("Archivo previo invalido"): EndIf
  ElseIf viejo=-2
    viejo=0
  Else
    ProcedureReturn Fallo("Destino no valido")
  EndIf
  If anterior<>actual: ProcedureReturn Fallo("Conflicto de huella anterior"): EndIf
  *p=AllocateMemory(#MaxArchivo+3): If Not *p: ProcedureReturn Fallo("Sin memoria"): EndIf
  t=Base64Decoder(datos,*p,#MaxArchivo+2)
  If datos="": t=0: EndIf
  If t<0 Or t>#MaxArchivo: FreeMemory(*p): ProcedureReturn Fallo("Tamano no valido"): EndIf
  If Base64Encoder(*p,t)<>datos Or LCase(Fingerprint(*p,t,#PB_Cipher_SHA2,256))<>h
    FreeMemory(*p): ProcedureReturn Fallo("Base64 o SHA-256 incorrectos")
  EndIf
  If Not Inventariar(base+"/"): FreeMemory(*p): ProcedureReturn 0: EndIf
  If bytesInventario+t-viejo>32*1024*1024: FreeMemory(*p): ProcedureReturn Fallo("Cuota de proyecto"): EndIf
  For i=1 To CountString(ruta,"/")+1
    rel+"/"+StringField(ruta,i,"/")
    If tipo(base+rel)=-2: nuevas+1: EndIf
  Next
  If libre(#Raiz)<#Reserva+t Or Not Cuota(t-viejo,nuevas) Or Not Segura(base,ruta,1)
    FreeMemory(*p): ProcedureReturn Fallo("Cuota o ruta no valida")
  EndIf
  If Not publicar(base+"/"+ruta,*p,t): FreeMemory(*p): ProcedureReturn Fallo("Publicacion no confirmada; consultar huellas"): EndIf
  FreeMemory(*p): Texto("sha256",h): Texto("mensaje","Archivo publicado")
  ProcedureReturn 1
EndProcedure
Procedure.i Descargar(base.s,ruta.s,resultado.i)
  Protected *p,t.i,h.s
  *p=Leer(base+"/"+ruta,@t)
  If Not *p: ProcedureReturn Fallo("Archivo no disponible"): EndIf
  h=LCase(Fingerprint(*p,t,#PB_Cipher_SHA2,256))
  If resultado And ruta<>h+".elf" And ruta<>h+".so": FreeMemory(*p): ProcedureReturn Fallo("Resultado incoherente"): EndIf
  Texto("datos",Base64Encoder(*p,t)): Texto("sha256",h): Numero("tam",t): FreeMemory(*p)
  ProcedureReturn 1
EndProcedure
Procedure.s NuevoTrabajo()
  Protected *p=AllocateMemory(256),r.s
  If *p
    If crear_trabajo(*p,256): r=PeekS(*p,-1,#PB_UTF8): EndIf
    FreeMemory(*p)
  EndIf
  ProcedureReturn r
EndProcedure
Procedure.i EjecutarTrabajo(dir.s,motor.s,ruta.s,formato.s,hilos.s,opt.s)
  Protected codigo.i,log.s,archivo.i,t.i,*p
  codigo=trabajo(dir+"/datos",motor,ruta,formato,hilos,opt,dir+"/registro")
  archivo=ReadFile(#PB_Any,dir+"/registro")
  If archivo
    t=Lof(archivo): If t>131072: t=131072: EndIf
    *p=AllocateMemory(t+1)
    If *p
      If ReadData(archivo,*p,t)=t
        ; Mostrar NUL sin truncar el resto.
        Protected i.i,nul.i
        For i=0 To t-1
          If PeekA(*p+i)=0: PokeA(*p+i,63): nul=1: EndIf
        Next
        log=PeekS(*p,-1,#PB_UTF8)
        If nul: log+Chr(10)+"[Registro contenia NUL]": EndIf
        If Lof(archivo)>t: log+Chr(10)+"[Registro truncado]": EndIf
      EndIf
      FreeMemory(*p)
    EndIf
    CloseFile(archivo)
  EndIf
  Numero("codigo",codigo): Texto("registro",log): Logico("registro_contiene_nul",nul)
  ProcedureReturn codigo
EndProcedure
Procedure.i ELF(*p,t.i,so.i)
  If t<64: ProcedureReturn 0: EndIf
  If PeekL(*p)<>$464c457f Or PeekA(*p+4)<>2 Or PeekA(*p+5)<>1 Or PeekU(*p+18)<>62: ProcedureReturn 0: EndIf
  If so: ProcedureReturn Bool(PeekU(*p+16)=3): EndIf
  ProcedureReturn Bool(PeekU(*p+16)=2 Or PeekU(*p+16)=3)
EndProcedure
Procedure.i ReenviarZona()
  Protected fd.i=ConectarLocal("/run/pbremote-zona.sock",20),*a=UTF8(ComposeJSON(peticion)),*b=AllocateMemory(1024*1024),n.i=-1,lf.a=10,j.i,r.i
  If fd>=0 And *a And *b
    If EnviarFD(fd,*a,StringByteLength(ComposeJSON(peticion),#PB_UTF8),1) And EnviarFD(fd,@lf,1,1): PosApagar(fd,1): n=LeerTramaFD(fd,*b,1024*1024-1): EndIf
  EndIf
  If fd>=0: PosCerrar(fd): EndIf
  If *a: FreeMemory(*a): EndIf
  If n>=0: j=Analizar(PeekS(*b,-1,#PB_UTF8)): EndIf
  If *b: FreeMemory(*b): EndIf
  If Not j: ProcedureReturn Fallo("Zona remota no disponible; revisar pbremote-zona.socket"): EndIf
  r=JSONValue(j): FreeJSON(respuesta): respuesta=j: salida=r
  If Not GetJSONBoolean(GetJSONMember(r,"ok"))
    errorTexto=GetJSONString(GetJSONMember(r,"mensaje")): ProcedureReturn #False
  EndIf
  ProcedureReturn #True
EndProcedure
Procedure.i Compilar(base.s,destino.s,ruta.s,verificado.i)
  Protected motor.s=Cadena("motor"),formato.s=Cadena("formato"),dir.s,codigo.i,archivo.s,h.s,*p,t.i,obj.i,real.i,esperado.i,k.s,m.i,n.i,temporal.s,*patron,jMeta.i,rMeta.i,fMeta.i,revisionFuentes.s,errorSistema.i
  If FileSize("/opt/purebasic/compilers/pbcompilerc")<1: ProcedureReturn Fallo("Instala el SDK de PureBasic en el VPS antes de compilar"): EndIf
  If motor<>"c" And motor<>"asm": ProcedureReturn Fallo("Backend no valido"): EndIf
  If Cadena("op")="probar" And formato<>"consola" And formato<>"gui": ProcedureReturn Fallo("Solo se prueban ejecutables de consola o graficos"): EndIf
  If formato<>"consola" And formato<>"so" And formato<>"check" And formato<>"gui": ProcedureReturn Fallo("Formato no valido"): EndIf
  If Not EsBooleano("hilos") Or Not EsBooleano("optimizar") Or LCase(GetExtensionPart(ruta))<>"pb" Or tipo(base+"/"+ruta)<0: ProcedureReturn Fallo("Fuente u opciones invalidas"): EndIf
  If Not Inventariar(base+"/"): ProcedureReturn 0: EndIf
  If bytesInventario>32*1024*1024 Or libre(#Raiz)<#Reserva+2*bytesInventario+#MaxArchivo Or libre(#Cache)<2*bytesInventario+#MaxArchivo: ProcedureReturn Fallo("Espacio insuficiente"): EndIf
  dir=NuevoTrabajo()
  If dir="" Or Not CreateDirectory(dir+"/datos"): ProcedureReturn Fallo("No se pudo crear trabajo"): EndIf
  If Not CopyDirectory(base,dir+"/datos/fuentes","",#PB_FileSystem_Recursive): ProcedureReturn Fallo("Copia de fuentes incompleta"): EndIf
  If verificado
    esperado=GetJSONMember(entrada,"manifiesto")
    If Not esperado Or JSONType(esperado)<>#PB_JSON_Object Or JSONObjectSize(esperado)<1: ProcedureReturn Fallo("Manifiesto no valido"): EndIf
    obj=CreateJSON(#PB_Any): real=SetJSONObject(JSONValue(obj))
    If Not Manifiesto(dir+"/datos/fuentes",real): FreeJSON(obj): ProcedureReturn 0: EndIf
    If JSONObjectSize(real)<>JSONObjectSize(esperado): FreeJSON(obj): ProcedureReturn Fallo("Conflicto de instantanea"): EndIf
    If ExamineJSONMembers(real)
      While NextJSONMember(real)
        k=JSONMemberKey(real): m=GetJSONMember(esperado,k)
        If Not m Or JSONType(m)<>#PB_JSON_String Or GetJSONString(m)<>GetJSONString(JSONMemberValue(real)): FreeJSON(obj): ProcedureReturn Fallo("Conflicto de instantanea"): EndIf
      Wend
    EndIf
    ; Serializacion canonica independiente del orden interno del mapa JSON.
    h=manifiestoCanonico: FreeJSON(obj)
    *p=UTF8(h): Texto("fuentes_sha256",LCase(Fingerprint(*p,StringByteLength(h,#PB_UTF8),#PB_Cipher_SHA2,256))): FreeMemory(*p)
    Texto("motor",motor): Texto("formato",formato): Texto("principal",ruta)
    Logico("hilos",Val(Booleano("hilos"))): Logico("optimizar",Val(Booleano("optimizar")))
  EndIf
  codigo=EjecutarTrabajo(dir,motor,ruta,formato,Booleano("hilos"),Booleano("optimizar"))
  Texto("sdk_identificador","original"): Logico("adaptador_gcc",1)
  If codigo<>0: Texto("mensaje","Compilacion fallida"): ProcedureReturn 1: EndIf
  Texto("mensaje","Compilacion finalizada")
  If formato="check": Texto("mensaje","Comprobacion de sintaxis finalizada; no se ha creado ni ejecutado un programa"): ProcedureReturn 1: EndIf
  archivo=dir+"/datos/resultado": If formato="so": archivo+".so": EndIf
  *p=Leer(archivo,@t)
  If Not *p: ProcedureReturn Fallo("Resultado ausente o inseguro"): EndIf
  If Not ELF(*p,t,Bool(formato="so")): FreeMemory(*p): ProcedureReturn Fallo("Resultado ELF no valido"): EndIf
  h=LCase(Fingerprint(*p,t,#PB_Cipher_SHA2,256))
  If Cadena("op")="probar"
    FreeMemory(*p): *patron=UTF8("/var/cache/pbremote/pruebas/prueba-XXXXXX")
    If Not *patron: ProcedureReturn Fallo("Sin memoria"): EndIf
    If PosCarpetaTemporal(*patron): temporal=PeekS(*patron,-1,#PB_UTF8): EndIf
    FreeMemory(*patron)
    If temporal="": ProcedureReturn Fallo("No se pudo crear la prueba temporal"): EndIf
    Texto("fase","preparar_prueba")
    If Not CopyFile(archivo,temporal+"/"+h+".elf")
      errorSistema=ErrorPosix(): Numero("error_posix",errorSistema): borrar(temporal)
      ProcedureReturn Fallo("No se pudo copiar el ejecutable temporal; error POSIX "+Str(errorSistema))
    EndIf
    If Hash(temporal+"/"+h+".elf")<>h
      borrar(temporal): ProcedureReturn Fallo("La copia del ejecutable no supera la verificacion SHA-256")
    EndIf
    revisionFuentes=RevisionArbol(dir+"/datos/fuentes")
    If revisionFuentes=""
      borrar(temporal): ProcedureReturn Fallo("No se pudo verificar la instantanea de fuentes antes de copiarla")
    EndIf
    ; Una copia funciona tambien cuando systemd monta ambas areas por separado.
    ; No usar renameat2 entre trabajos y pruebas, ni relajar el aislamiento.
    If Not CopyDirectory(dir+"/datos/fuentes",temporal+"/fuentes","",#PB_FileSystem_Recursive)
      errorSistema=ErrorPosix(): Numero("error_posix",errorSistema): borrar(temporal)
      ProcedureReturn Fallo("No se pudo copiar la instantanea de fuentes; error POSIX "+Str(errorSistema))
    EndIf
    If RevisionArbol(temporal+"/fuentes")<>revisionFuentes
      borrar(temporal): ProcedureReturn Fallo("La copia de fuentes y recursos no coincide con la instantanea compilada")
    EndIf
    jMeta=CreateJSON(#PB_Any): rMeta=SetJSONObject(JSONValue(jMeta))
    SetJSONString(AddJSONMember(rMeta,"proyecto"),Cadena("proyecto")): SetJSONString(AddJSONMember(rMeta,"formato"),formato)
    SetJSONString(AddJSONMember(rMeta,"ruta"),h+".elf"): SetJSONInteger(AddJSONMember(rMeta,"creado"),Date())
    fMeta=SaveJSON(jMeta,temporal+"/PRUEBA.json"): FreeJSON(jMeta)
    If Not fMeta: borrar(temporal): ProcedureReturn Fallo("No se pudo guardar la prueba"): EndIf
    Texto("prueba",GetFilePart(temporal)): Texto("ruta",h+".elf"): Texto("sha256",h): Texto("formato",formato)
    Texto("mensaje","Compilado para prueba temporal; pendiente de ejecutar")
    borrar(dir): ProcedureReturn 1
  EndIf
  ruta=h+".elf": If formato="so": ruta=h+".so": EndIf
  If Not Segura(destino,ruta): FreeMemory(*p): ProcedureReturn 0: EndIf
  If tipo(destino+"/"+ruta)=-2
    If libre(#Raiz)<#Reserva+t Or Not Cuota(t,1+Bool(tipo(destino)=-2)): FreeMemory(*p): ProcedureReturn Fallo("Cuota de resultados"): EndIf
    If tipo(destino)=-2 And Not CreateDirectory(destino): FreeMemory(*p): ProcedureReturn Fallo("No se pudo crear resultados"): EndIf
    If Not publicar(destino+"/"+ruta,*p,t): FreeMemory(*p): ProcedureReturn Fallo("Publicacion no confirmada"): EndIf
  ElseIf Hash(destino+"/"+ruta)<>h
    FreeMemory(*p): ProcedureReturn Fallo("Resultado incoherente")
  EndIf
  FreeMemory(*p): Texto("ruta",ruta): Texto("sha256",h): ProcedureReturn 1
EndProcedure
Procedure.i Ejecutar(destino.s,ruta.s)
  Protected *p,t.i,h.s,dir.s,f.i
  *p=Leer(destino+"/"+ruta,@t)
  If Not *p: ProcedureReturn Fallo("Resultado ausente"): EndIf
  h=LCase(Fingerprint(*p,t,#PB_Cipher_SHA2,256))
  If ruta<>h+".elf" Or Not ELF(*p,t,0): FreeMemory(*p): ProcedureReturn Fallo("Ejecutable no autorizado"): EndIf
  dir=NuevoTrabajo()
  If dir="" Or Not CreateDirectory(dir+"/datos"): FreeMemory(*p): ProcedureReturn Fallo("No se pudo crear trabajo"): EndIf
  f=CreateFile(#PB_Any,dir+"/datos/programa")
  If Not f: FreeMemory(*p): ProcedureReturn Fallo("No se pudo copiar programa"): EndIf
  If WriteData(f,*p,t)<>t: CloseFile(f): FreeMemory(*p): ProcedureReturn Fallo("Copia incompleta"): EndIf
  CloseFile(f): FreeMemory(*p)
  If Not SetFileAttributes(dir+"/datos/programa",#PB_FileSystem_ReadUser|#PB_FileSystem_WriteUser|#PB_FileSystem_ExecUser): ProcedureReturn Fallo("Permisos de ejecucion"): EndIf
  EjecutarTrabajo(dir,"ejecutar","","","0","0"): Texto("mensaje","Prueba temporal terminada"): ProcedureReturn 1
EndProcedure
XIncludeFile "04_gestion.pbi"
Procedure.i Operar()
  Protected op.s=Cadena("op"),proyecto.s,ruta.s,base.s,destino.s,campos.s,m.i,dir.s,codigo.i,arr.i
  If Left(op,5)="zona_": ProcedureReturn ReenviarZona(): EndIf
  Select op
    Case "estado","proyectos","sdk_estado": campos=""
    Case "crear","listar","huellas","resultados": campos="proyecto"
    Case "revision": campos="proyecto ruta ambito"
    Case "borrar": campos="proyecto ruta ambito revision"
    Case "renombrar": campos="proyecto ruta ambito revision nuevo"
    Case "gui_iniciar": campos="proyecto ruta"
    Case "prueba_iniciar": campos="proyecto ruta prueba formato"
    Case "gui_ver","gui_cerrar": campos="proyecto sesion"
    Case "gui_evento": campos="proyecto sesion tipo x y tecla"
    Case "mkdir": campos="proyecto ruta"
    Case "subir": campos="proyecto ruta datos sha256 anterior"
    Case "descargar": campos="proyecto ruta origen"
    Case "compilar","probar": campos="proyecto ruta motor formato hilos optimizar"
    Case "compilar_verificado": campos="proyecto ruta motor formato hilos optimizar manifiesto"
    Case "ejecutar": campos="proyecto ruta"
    Default: ProcedureReturn Fallo("Operacion no disponible en piloto nativo; actualizaciones SDK deshabilitadas")
  EndSelect
  If Not Esquema(campos): ProcedureReturn Fallo("Campos no autorizados"): EndIf
  If Left(op,4)="gui_" Or op="prueba_iniciar": ProcedureReturn OperarGrafico(): EndIf
  If op="estado"
    dir=NuevoTrabajo(): If dir="" Or Not CreateDirectory(dir+"/datos"): ProcedureReturn Fallo("No se pudo crear trabajo"): EndIf
    codigo=EjecutarTrabajo(dir,"estado","","","0","0")
    Texto("mensaje","Conexion correcta"): Texto("revision_gestor",#RevisionServidor)
    Numero("libre",libre(#Raiz)): Logico("c_instalado",Bool(tipo("/opt/purebasic/compilers/pbcompilerc")>0)): Logico("asm_instalado",Bool(tipo("/opt/purebasic/compilers/pbcompiler")>0))
    Logico("sandbox_instalado",Bool(tipo("/usr/bin/bwrap")>0)): Logico("sandbox_operativo",Bool(codigo=0))
    Texto("diagnostico_sandbox",GetJSONString(GetJSONMember(salida,"registro")))
    arr=SetJSONArray(AddJSONMember(salida,"capacidades")): SetJSONString(AddJSONElement(arr),"huellas"): SetJSONString(AddJSONElement(arr),"compilar_verificado"): SetJSONString(AddJSONElement(arr),"mkdir")
    SetJSONString(AddJSONElement(arr),"pruebas_temporales"): SetJSONString(AddJSONElement(arr),"zona_trabajo"): SetJSONString(AddJSONElement(arr),"gestion"): SetJSONString(AddJSONElement(arr),"gui")
    ProcedureReturn 1
  EndIf
  If op="sdk_estado"
    If FileSize("/opt/purebasic/compilers/pbcompilerc")<1 Or FileSize("/opt/purebasic/compilers/pbcompiler")<1
      Logico("instalado",0): Texto("version",""): Texto("mensaje","Base operativa; instala el SDK para compilar"): ProcedureReturn 1
    EndIf
    Protected perfilSDK.i=LoadJSON(#PB_Any,"/etc/pbremote/sdk.json"),versionSDK.s="desconocida"
    If perfilSDK
      Protected campoSDK.i=GetJSONMember(JSONValue(perfilSDK),"version")
      If campoSDK And JSONType(campoSDK)=#PB_JSON_String: versionSDK=GetJSONString(campoSDK): EndIf
      FreeJSON(perfilSDK)
    EndIf
    Logico("instalado",1): Texto("version",versionSDK): Texto("edicion","SDK local validado en preparacion")
    Texto("activo","original"): SetJSONNull(AddJSONMember(salida,"anterior")): Logico("correccion",1): Logico("correccion_anterior",0): Texto("mensaje","SDK fijo; actualizacion remota no disponible en piloto")
    ProcedureReturn 1
  EndIf
  If op="proyectos": ProcedureReturn Listar(#Raiz+"proyectos",1): EndIf
  proyecto=Cadena("proyecto")
  If Not Nombre(proyecto) Or Not Segura(#Raiz+"proyectos",proyecto) Or Not Segura(#Raiz+"resultados",proyecto): ProcedureReturn Fallo("Proyecto invalido") : EndIf
  base=#Raiz+"proyectos/"+proyecto: destino=#Raiz+"resultados/"+proyecto
  If op="crear"
    If tipo(base)<>-2: ProcedureReturn Fallo("Proyecto existente"): EndIf
    If Not Inventariar(#Raiz+"proyectos/"): ProcedureReturn 0: EndIf
    ForEach inventario(): If Not FindString(inventario()\ruta,"/"): m+1: EndIf: Next
    If m>=64 Or Not Cuota(0,1) Or Not CreateDirectory(base): ProcedureReturn Fallo("No se pudo crear proyecto"): EndIf
    Texto("mensaje","Proyecto creado"): ProcedureReturn 1
  EndIf
  If tipo(base)<>-1: ProcedureReturn Fallo("Proyecto inexistente"): EndIf
  If op="revision" Or op="borrar" Or op="renombrar": ProcedureReturn Gestionar(base,destino,op): EndIf
  Select op
    Case "listar": ProcedureReturn Listar(base)
    Case "resultados": ProcedureReturn Listar(destino)
    Case "huellas": ProcedureReturn Manifiesto(base,SetJSONObject(AddJSONMember(salida,"manifiesto")))
  EndSelect
  ruta=Cadena("ruta")
  If op="ejecutar" Or (op="descargar" And Cadena("origen")="resultado")
    If Not Segura(destino,ruta): ProcedureReturn 0: EndIf
    If op="ejecutar": ProcedureReturn Ejecutar(destino,ruta): EndIf
    ProcedureReturn Descargar(destino,ruta,1)
  EndIf
  If Not Segura(base,ruta): ProcedureReturn 0: EndIf
  Select op
    Case "mkdir"
      ; Contrato N09: crear exclusivamente un directorio nuevo con padre existente, sin enlaces ni colisiones, bajo el bloqueo global.
      Protected padre.s=GetPathPart(ruta)
      If Not EsCadena("ruta") Or tipo(base+"/"+ruta)<>-2: ProcedureReturn Fallo("Carpeta o archivo existente"): EndIf
      If padre<>"" And tipo(base+"/"+RTrim(padre,"/"))<>-1: ProcedureReturn Fallo("Carpeta padre inexistente"): EndIf
      If Not Cuota(0,1) Or Not CreateDirectory(base+"/"+ruta): ProcedureReturn Fallo("No se pudo crear carpeta"): EndIf
      Texto("mensaje","Carpeta creada"): ProcedureReturn 1
    Case "subir": ProcedureReturn PublicarSubida(base,ruta)
    Case "descargar": If Cadena("origen")="proyecto": ProcedureReturn Descargar(base,ruta,0): EndIf
    Case "compilar","compilar_verificado","probar": ProcedureReturn Compilar(base,destino,ruta,Bool(op="compilar_verificado"))
  EndSelect
  ProcedureReturn Fallo("Operacion invalida")
EndProcedure
