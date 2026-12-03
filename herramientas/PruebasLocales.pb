EnableExplicit
XIncludeFile "../comun/linux/Administracion.pbi"
OpenConsole()
Define raiz.s=RTrim(GetCurrentDirectory(),"/"),sdk.s=ProgramParameter(0),destino.s=raiz+"/salida/pruebas",i.i,fuente.s,nombre.s,registro.s,temporalAnterior.s
If CountProgramParameters()<>1 Or FileSize(sdk+"/compilers/pbcompilerc")<1:PrintN("Uso desde la raiz: pruebas_locales /ruta/sdk"):End 1:EndIf
If tipo(raiz+"/salida")=-2:CreateDirectory(raiz+"/salida"):EndIf
If tipo(destino)<>-2 Or Not CreateDirectory(destino):PrintN("salida/pruebas debe ser nueva"):End 1:EndIf
SetEnvironmentVariable("PUREBASIC_HOME",sdk)
SetEnvironmentVariable("PATH",raiz+"/salida/linux/bin:"+sdk+"/compilers:"+GetEnvironmentVariable("PATH"))
For i=1 To 8
  fuente=StringField("pruebas/PruebasBase.pb|pruebas/PruebasSDK.pb|pruebas/cliente/PruebasZona.pb|pruebas/PruebasAdministracion.pb|pruebas/PruebasPantalla.pb|pruebas/PruebasTransacciones.pb|pruebas/cliente/PruebasFlujo.pb|pruebas/cliente/PruebasCreacion.pb",i,"|")
  nombre=StringField("base|sdk|zona|administracion|pantalla|transacciones|flujo|creacion",i,"|")
  registro=Ejecutar(sdk+"/compilers/pbcompilerc",Comillas(raiz+"/"+fuente)+" --console --output "+Comillas(destino+"/"+nombre),180000)
  If codigoComando:PrintN(registro+diagnostico):End 1:EndIf
  If nombre="sdk" Or nombre="administracion"
    CreateDirectory(destino+"/copia_"+nombre)
    registro=Ejecutar(destino+"/"+nombre,Comillas(destino+"/copia_"+nombre),35000)
  ElseIf nombre="transacciones"
    CreateDirectory(destino+"/fixture_transacciones")
    registro=Ejecutar(destino+"/"+nombre,Comillas(sdk)+" "+Comillas(destino+"/fixture_transacciones"),180000)
  ElseIf nombre="flujo" Or nombre="creacion"
    CreateDirectory(destino+"/fixture_"+nombre)
    If nombre="flujo"
      registro=Ejecutar(sdk+"/compilers/pbcompilerc",Comillas(raiz+"/nucleo3_studio/Ejemplos/PruebaConsola.pb")+" --console --output "+Comillas(destino+"/consola.elf"),180000)
      If codigoComando: PrintN(registro+diagnostico): End 1: EndIf
      registro=Ejecutar(destino+"/"+nombre,Comillas(destino+"/fixture_flujo")+" "+Comillas(destino+"/consola.elf"),35000)
    Else
      registro=Ejecutar(sdk+"/compilers/pbcompilerc",Comillas(raiz+"/nucleo3_studio/Ejemplos/PruebaBiblioteca.pb")+" --sharedobject "+Comillas(destino+"/biblioteca.so"),180000)
      If codigoComando: PrintN(registro+diagnostico): End 1: EndIf
      registro=Ejecutar(destino+"/"+nombre,Comillas(destino+"/fixture_creacion")+" "+Comillas(destino+"/biblioteca.so"),35000)
    EndIf
  Else
    registro=Ejecutar(destino+"/"+nombre,"",35000)
  EndIf
  PrintN(registro)
  If codigoComando:PrintN(diagnostico):End 1:EndIf
  If nombre="flujo"
    temporalAnterior=GetEnvironmentVariable("TMPDIR"): SetEnvironmentVariable("TMPDIR",destino+"/fixture_flujo")
    registro=Ejecutar("/bin/sh",Comillas(destino+"/fixture_flujo/integrado.sh"),35000)
    If temporalAnterior="": RemoveEnvironmentVariable("TMPDIR"): Else: SetEnvironmentVariable("TMPDIR",temporalAnterior): EndIf
    If codigoComando Or Not FindString(registro,"Resultado: 42"): PrintN("No se confirma el .sh generado: "+diagnostico): End 1: EndIf
    PrintN("CORRECTO: unico .sh generado, verificado y ejecutado; resultado 42.")
  EndIf
Next
PrintN("Pruebas locales completadas. La instalacion real en Debian limpio se valida por separado.")
