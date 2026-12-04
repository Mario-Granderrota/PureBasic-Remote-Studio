# Remote Studio: traduccion C++ experimental

**ADVERTENCIA: traduccion derivada del codigo PureBasic; no hay equivalencia completa certificada. No se ha validado una instalacion o recuperacion completa en un VPS limpio ni el funcionamiento visual del cliente Windows. No sustituir con ella la instalacion de trabajo existente.**

Origen de la traduccion: [PureBasic, revision 4df5374](https://github.com/Mario-Granderrota/PureBasic-Remote-Studio/tree/4df5374b013ca360c704f79bf8ae2c86b8c56ff7). Se conservan el protocolo v0, las cuentas, las rutas y las responsabilidades de los tres nucleos. Es una traduccion funcional escrita en C++17, no un conversor automatico ni una copia literal linea por linea.

La version PureBasic permanece en las carpetas originales. Esta carpeta contiene la implementacion alternativa. El SDK comercial de PureBasic no forma parte del repositorio y sigue siendo necesario para compilar programas `.pb` en el VPS; no es necesario para construir la herramienta C++.

La construccion y las pruebas automaticas de Linux y Windows han pasado. Esto no sustituye la validacion visual ni el despliegue real; consulta el [registro de validacion](docs/VALIDACION.md).

## Procedencia y comprobaciones

Esta traducción funcional se ha desarrollado con asistencia de IA a partir de PureBasic; no se afirma que sea una copia literal ni que todas sus funciones sean equivalentes. El autor sí ha utilizado y comprobado funcionalmente la implementación original PureBasic en Windows y en un VPS Linux. Esas comprobaciones no validan por sí solas esta alternativa C++. Su compilación y sus pruebas automáticas en Linux y Windows están registradas, mientras que el uso visual y el despliegue completo siguen pendientes. Consulta [transparencia y alcance de las pruebas](../docs/TRANSPARENCIA.md).

## Uso previsto: Windows con recursos modestos y Linux remoto

Esta alternativa mantiene el mismo escenario: trabajar con el IDE de PureBasic en Windows y utilizar un servidor Linux propio o un VPS contratado para compilar y probar para Linux, sin necesitar WSL en el equipo local. El cliente C++ acompaña al IDE y muestra los resultados; no ejecuta el IDE Linux dentro de Windows.

El diseño busca descargar trabajo Linux del puesto Windows y utilizar servicios nativos acotados en el servidor. No hay mediciones publicadas que permitan prometer un consumo mínimo o menor latencia. SSH restringido, cuentas separadas y aislamiento son controles de protección; no una garantía de seguridad global del VPS.

La herramienta está escrita en C++, pero los proyectos siguen siendo PureBasic. Incorporar otros lenguajes requiere adaptadores pendientes. Más detalles en el [propósito y escenario de uso](../docs/PROPOSITO.md).

## Tres nucleos

| Nucleo | Fuentes principales | Funcion |
| --- | --- | --- |
| 1. Base Linux | `nucleo1/` | Gestor, puente SSH, archivos, zona completa, aislamiento, visor, consola e instalador |
| 2. SDK | `nucleo2/sdk.hpp` | Instalacion inicial del SDK oficial, dependencias, enlace GTK y reversion de errores controlados |
| 3. Windows | `nucleo3/windows.cpp`, `cliente.hpp`, `cli.cpp` | Explorador, subida de arboles, editor, consola, visor, compilacion y salidas `.sh`/`.so` |

`recuperacion/` y `herramientas/` contienen la restauracion privada, la distribucion y el generador del instalador `.sh`. Toda la logica propia esta en C++; el envoltorio shell solo verifica, extrae y arranca binarios.

## Construccion Linux

Primera plataforma de servidor: Debian 12 amd64. Dependencias de construccion: `g++`, `make`, `libssl-dev`, `zlib1g-dev`; para los verificadores de Xlib sin pantalla hacen falta las bibliotecas de ejecucion `libx11-6` y `libxtst6`. No se necesita Qt ni un SDK .NET.

Desde esta carpeta:

```sh
make
make test
```

La construccion produce `build/remoto_core` y `build/pbremote-cli`. `remoto_core` selecciona una funcion por el nombre del ejecutable o por su primer argumento. La distribucion publica copias con los nombres esperados por systemd y SSH.

Para preparar una distribucion nueva:

```sh
make distribucion
./build/remoto_core empaquetar_base "$PWD/build/distribucion" "$PWD/build/instalar-pbremote-cpp.sh"
```

`build/distribucion` y el archivo de salida deben ser nuevos. Los datos pkg-config, avisos de terceros, unidades y fuente grafica de comprobacion se toman de las carpetas del repositorio original. El paquete contiene ejecutables C++, no el SDK comercial.

El VPS de destino solo necesita los componentes de ejecucion correspondientes. No necesita instalar g++ para ejecutar los agentes precompilados. Si se van a compilar proyectos C++, o a reconstruir la herramienta alli, si necesitara su compilador.

## Construccion Windows

Destino inicial: Windows 10/11 x64. Utilizar Visual Studio 2022 con desarrollo de escritorio C++, Windows SDK y CMake. En una consola con esas herramientas:

```text
cmake -S cpp -B cpp/build/windows -A x64
cmake --build cpp/build/windows --config Release
ctest --test-dir cpp/build/windows -C Release --output-on-failure
```

Se generan `RemoteStudio.exe` y `pbremote-cli.exe`. La interfaz utiliza Win32, controles comunes, BCrypt y Windows Imaging Component; no requiere Qt. El perfil SSH tiene el mismo formato del ejemplo de PureBasic: `ip`, `puerto`, `clave` y `hosts`. La clave privada permanece en Windows y se conserva la verificacion estricta del host.

La compilacion automatica de Windows comprueba que los fuentes enlazan; sus pruebas comunes no acreditan el funcionamiento visual ni una conexion real desde la interfaz.

## Uso y limites

La base y el gestor SDK muestran el plan sin `--aplicar`. La base rechaza una instalacion existente; no migra el VPS incremental ni la base PureBasic. Para detalles de los comandos administrativos, consulta [instalacion y uso](docs/USO.md).

El cliente diferencia comprobar sintaxis, compilar, probar y exportar. La zona completa permite navegar, ver metadatos y descargar archivos de cualquier tipo por bloques; es de solo lectura y no sigue enlaces. Las fechas se muestran en la hora local de Windows, cuando el VPS proporciona los datos.

El `.sh` de un programa integra el ELF, verifica su huella y conserva argumentos y retorno; no integra automaticamente bibliotecas del sistema ni recursos externos. Una `.so` necesita codigo de biblioteca y un programa que la cargue.

Estado real, pruebas y diferencias: [VALIDACION](docs/VALIDACION.md) y [correspondencia](docs/CORRESPONDENCIA.md). No se promete menor latencia que PureBasic ni portabilidad a cualquier VPS. Codigo propio bajo la [licencia MIT del repositorio](../LICENSE); se conservan los [avisos de terceros](../TERCEROS.md).
