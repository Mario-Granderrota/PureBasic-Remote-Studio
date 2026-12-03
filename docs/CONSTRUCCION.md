# Construccion desde los fuentes

Necesitas PureBasic 6.41 Linux x64 para los binarios del VPS y PureBasic 6.41 Windows x64 para el cliente. Un .exe compilado en Windows no sirve como instalador Linux. El SDK de cada sistema se obtiene del fabricante y no forma parte del repositorio.

## Linux

Estos comandos se ejecutan desde la raiz del repositorio. En el VPS de desarrollo actual, se puede usar el SDK existente y su adaptador GCC:

```sh
export PUREBASIC_HOME=/opt/purebasic
export PATH="/opt/pbremote/bin:/opt/pbremote:/opt/purebasic/compilers:/usr/bin:/bin"
mkdir -p salida
/opt/purebasic/compilers/pbcompilerc herramientas/ConstruirLinux.pb --console --output salida/construir_linux
./salida/construir_linux /opt/purebasic
```

El constructor genera `salida/linux/bin`, datos auxiliares, unidades y un manifiesto SHA-256. Compila primero el adaptador GCC nativo para las siguientes compilaciones. `salida/linux` debe ser nueva; el constructor no sustituye una construccion anterior.

Para generar un unico instalador transportable:

```sh
/opt/purebasic/compilers/pbcompilerc herramientas/EmpaquetarBase.pb --console --output salida/empaquetar_base
./salida/empaquetar_base "$PWD/salida/linux" "$PWD/salida/instalar-pbremote.sh"
```

Ese .sh contiene los ejecutables propios compilados, unidades y datos. No contiene el SDK oficial ni configuracion privada. Su envoltorio extrae en una carpeta privada bajo HOME y arranca el instalador PB. Si HOME esta en un montaje noexec, el administrador debe indicar un directorio privado que permita ejecutar mediante `PBREMOTE_TMPDIR`.

Tambien se puede copiar toda `salida/linux` y ejecutar directamente `bin/instalar_base`, sin generar .sh.

## Windows

Abre `nucleo3_studio/ConstruirWindows.pb` en PureBasic Windows x64 y ejecutalo desde el IDE. Selecciona `Compilers/pbcompilerc.exe`. Genera `nucleo3_studio/bin_093/RemoteStudio.exe` y `pbremote-cli.exe`. El cliente consolidado mantiene la interfaz 0.9.3; el nuevo servidor se identifica como 0.10.1-piloto.

Todos los .pb y .pbi usan UTF-8 con BOM. El constructor verifica esa cabecera para evitar textos como `Â·` o puntos suspensivos mal interpretados.

## Pruebas locales PureBasic

Despues de construir Linux:

```sh
/opt/purebasic/compilers/pbcompilerc herramientas/PruebasLocales.pb --console --output salida/pruebas_locales
./salida/pruebas_locales /opt/purebasic
./salida/linux/bin/verificar_captura
./salida/linux/bin/verificar_arranque
```

Las pruebas locales incluyen copia y reversion en carpetas temporales, contencion de bloqueos, captura, flujo, generacion y ejecucion de un .sh y compilacion, descarga y carga de una .so. Los limites apt/systemd se simulan en los casos del gestor SDK. `salida/pruebas` debe ser nueva. Las pruebas locales no instalan nada en el VPS. La comprobacion real de SSH, cuentas, systemd y namespaces se realiza en un Debian limpio de prueba. No se publica como estable hasta completarla.
