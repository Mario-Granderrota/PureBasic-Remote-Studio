EnableExplicit
UseSHA2Fingerprint()
XIncludeFile "../comun/linux/Administracion.pbi"
Procedure.s ManifiestoArbol(raiz.s,carpeta.s)
  Protected d.i=ExamineDirectory(#PB_Any,carpeta,"*"),nombre.s,ruta.s,texto.s
  If Not d: ProcedureReturn "": EndIf
  While NextDirectoryEntry(d)
    nombre=DirectoryEntryName(d): If nombre="." Or nombre="..": Continue: EndIf
    ruta=carpeta+"/"+nombre
    If tipo(ruta)=-1
      texto+ManifiestoArbol(raiz,ruta)
    ElseIf tipo(ruta)>=0
      texto+LCase(FileFingerprint(ruta,#PB_Cipher_SHA2,256))+"  "+Mid(ruta,Len(raiz)+2)+Chr(10)
    EndIf
  Wend
  FinishDirectory(d): ProcedureReturn texto
EndProcedure
OpenConsole()
Define raiz.s=RTrim(GetCurrentDirectory(),"/"),sdk.s=ProgramParameter(0),destino.s=raiz+"/salida/linux",i.i,nombre.s,fuente.s,binario.s,registro.s,f.i,manifesto.s
If CountProgramParameters()<>1 Or FileSize(sdk+"/compilers/pbcompilerc")<1
  PrintN("Uso: construir_linux /ruta/al/sdk/purebasic"): End 1
EndIf
If FileSize(raiz+"/salida")=-1: CreateDirectory(raiz+"/salida"): EndIf
If FileSize(destino)<>-1 Or Not CreateDirectory(destino) Or Not CreateDirectory(destino+"/bin")
  PrintN("El directorio salida/linux debe ser nuevo."): End 1
EndIf
SetEnvironmentVariable("PUREBASIC_HOME",sdk)
SetEnvironmentVariable("PATH",destino+"/bin:"+sdk+"/compilers:"+GetEnvironmentVariable("PATH"))
For i=1 To 14
  nombre=StringField("AdaptadorGcc|GestorRemoto|PuenteSSH|AislarTrabajo|ZonaRemota|GraficoServicio|GraficoAgente|ConsolaAgente|Diagnostico|GestionarSDK|InstalarBase|VerificarCaptura|VerificarArranque|CrearRecuperacion",i,"|")
  binario=StringField("gcc|gestor_remoto|puente_ssh|aislar_trabajo|zona_remota|grafico_servicio|grafico_agente|consola_agente|diagnostico|gestionar_sdk|instalar_base|verificar_captura|verificar_arranque|crear_recuperacion",i,"|")
  fuente=raiz+"/nucleo1_base/servidor/"+nombre+".pb"
  If nombre="GestionarSDK": fuente=raiz+"/nucleo2_sdk/GestionarSDK.pb": EndIf
  If nombre="InstalarBase": fuente=raiz+"/nucleo1_base/instalador/InstalarBase.pb": EndIf
  If nombre="CrearRecuperacion": fuente=raiz+"/recuperacion/CrearRecuperacion.pb": EndIf
  registro=Ejecutar(sdk+"/compilers/pbcompilerc",Comillas(fuente)+" --console --output "+Comillas(destino+"/bin/"+binario),180000)
  If codigoComando: PrintN(registro+Chr(10)+diagnostico): End 1: EndIf
  PrintN("Compilado: "+binario)
  manifesto+LCase(FileFingerprint(destino+"/bin/"+binario,#PB_Cipher_SHA2,256))+"  bin/"+binario+Chr(10)
Next
registro=Ejecutar(sdk+"/compilers/pbcompilerc",Comillas(raiz+"/recuperacion/RestaurarSistema.pb")+" --console --output "+Comillas(destino+"/bin/restaurar_sistema"),180000)
If codigoComando: PrintN(registro+diagnostico): End 1: EndIf
If Not CopyDirectory(raiz+"/nucleo1_base/unidades",destino+"/unidades","",#PB_FileSystem_Recursive): End 1: EndIf
If Not CreateDirectory(destino+"/datos") Or Not CopyDirectory(raiz+"/nucleo2_sdk/datos",destino+"/datos/enlace-gui","",#PB_FileSystem_Recursive): End 1: EndIf
If Not CopyFile(raiz+"/pruebas/servidor/PruebaCaptura.pb",destino+"/datos/PruebaCaptura.pb"): End 1: EndIf
If Not CopyFile(raiz+"/recuperacion/plantilla_recuperacion.txt",destino+"/plantilla_recuperacion.txt"): End 1: EndIf
; La integridad cubre todos los datos y unidades ademas de los binarios.
manifesto=ManifiestoArbol(destino,destino)
If Not PublicarInstalacion(destino+"/ARCHIVOS.sha256",manifesto,420): End 1: EndIf
PrintN("Distribucion Linux preparada en "+destino)
