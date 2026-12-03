EnableExplicit
XIncludeFile "../comun/linux/Administracion.pbi"
OpenConsole()
Define raiz.s=RTrim(GetCurrentDirectory(),"/"),sdk.s=ProgramParameter(0),destino.s=raiz+"/salida/pruebas",i.i,fuente.s,nombre.s,registro.s
If CountProgramParameters()<>1 Or FileSize(sdk+"/compilers/pbcompilerc")<1:PrintN("Uso desde la raiz: pruebas_locales /ruta/sdk"):End 1:EndIf
If tipo(raiz+"/salida")=-2:CreateDirectory(raiz+"/salida"):EndIf
If tipo(destino)<>-2 Or Not CreateDirectory(destino):PrintN("salida/pruebas debe ser nueva"):End 1:EndIf
SetEnvironmentVariable("PUREBASIC_HOME",sdk)
SetEnvironmentVariable("PATH",raiz+"/salida/linux/bin:"+sdk+"/compilers:"+GetEnvironmentVariable("PATH"))
For i=1 To 3
  fuente=StringField("pruebas/PruebasBase.pb|pruebas/PruebasSDK.pb|pruebas/cliente/PruebasZona.pb",i,"|")
  nombre=StringField("base|sdk|zona",i,"|")
  registro=Ejecutar(sdk+"/compilers/pbcompilerc",Comillas(raiz+"/"+fuente)+" --console --output "+Comillas(destino+"/"+nombre),180000)
  If codigoComando:PrintN(registro+diagnostico):End 1:EndIf
  If nombre="sdk"
    CreateDirectory(destino+"/copia_sdk")
    registro=Ejecutar(destino+"/"+nombre,Comillas(destino+"/copia_sdk"),35000)
  Else
    registro=Ejecutar(destino+"/"+nombre,"",35000)
  EndIf
  PrintN(registro)
  If codigoComando:PrintN(diagnostico):End 1:EndIf
Next
PrintN("Pruebas locales completadas. La instalacion real en Debian limpio se valida por separado.")
