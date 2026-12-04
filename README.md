# PureBasic Remote Studio

**Desarrolla en Windows y compila y prueba para Linux en tu servidor, sin necesitar WSL.**

Remote Studio acompaña al IDE de PureBasic en Windows y permite trasladar la compilación y las pruebas Linux a un servidor Linux propio o a un VPS que ya tengas contratado o alquiles para este uso. Está orientado también a equipos Windows con recursos limitados: la edición y la interfaz permanecen en el equipo local; el trabajo Linux se realiza en el servidor.

Proyecto independiente, con implementación original en PureBasic y una alternativa experimental en C++17, bajo licencia MIT para el código propio. Primera plataforma de servidor: Debian 12 amd64. El cliente original se construye con PureBasic 6.41 para Windows x64; la alternativa C++ tiene como destino inicial Windows 10/11 x64.

**Estado: 0.10.1-piloto, integracion revisada.** Los programas compilan y hay pruebas locales. La nueva instalacion completa en un VPS limpio todavia debe validarse. La implementación original PureBasic sí se ha utilizado y comprobado funcionalmente con el cliente en Windows y el servidor en un VPS Linux real, instalado de forma incremental. Ese uso no sustituye la validación del nuevo instalador consolidado. No se debe ejecutar sobre aquella instalacion existente: la base rechaza sobrescribirla.

## Para qué sirve

- Seguir utilizando el IDE de PureBasic en Windows y trabajar también con destinos Linux.
- Evitar mantener un entorno Linux local mediante WSL, una máquina virtual o un segundo arranque para este flujo de trabajo.
- Aprovechar la CPU, memoria y almacenamiento de un servidor Linux propio o de un VPS contratado.
- Consultar archivos, transferir proyectos y comprobar programas de consola o gráficos desde el puesto Windows.
- Separar las pruebas Linux del equipo de edición mediante acceso SSH restringido y ejecución aislada en el servidor.

Para generar programas Windows se utiliza el compilador Windows del IDE. Para generar y probar programas Linux se utiliza el SDK Linux instalado en el servidor. El código y sus dependencias deben ser compatibles con cada plataforma; los ejecutables de ambos sistemas son distintos.

La herramienta acompaña al IDE: no ejecuta el IDE Linux dentro de Windows ni pretende sustituir todas sus funciones. Actualmente gestiona proyectos PureBasic. La versión C++ cambia el lenguaje de la herramienta; el soporte de proyectos escritos en otros lenguajes requiere adaptadores de compilación todavía pendientes.

## Ligereza y protección por diseño

El puesto Windows no necesita ejecutar el sistema Linux ni su compilador para usar este flujo remoto. El servidor utiliza agentes nativos, servicios acotados y un visor de pruebas, sin exigir un escritorio Linux completo permanente. La compilación, las bibliotecas y los programas probados sí consumen recursos del VPS; la interfaz, el transporte y la visualización también tienen un coste local. No se han publicado mediciones que permitan prometer un consumo mínimo, una reducción concreta o menor latencia.

El diseño combina claves SSH, verificación del host, cuentas separadas, comandos restringidos, aislamiento con bubblewrap y límites de ejecución y recursos. Estas medidas buscan reducir la exposición de las pruebas; no certifican la seguridad global del VPS. Si ya existe una VPN como WireGuard puede aprovecharse su conectividad, pero Remote Studio no la instala ni la administra.

El objetivo es reutilizar recursos existentes. Las versiones publicadas siguen siendo piloto/experimentales, y el instalador no ofrece una migración automática ni sustituye una instalación Remote Studio existente. Consulta el [propósito, el reparto de trabajo y los límites](docs/PROPOSITO.md).

## Tres nucleos

| Nucleo | Funcion | Entrada principal |
| --- | --- | --- |
| 1. Base del VPS | Cuentas separadas, SSH restringido, gestor, zona de trabajo, archivos y aislamiento | `nucleo1_base/instalador/InstalarBase.pb` |
| 2. SDK de PureBasic | Instala el SDK oficial aportado por el usuario, dependencias y enlace grafico; verifica compilacion y captura reales | `nucleo2_sdk/GestionarSDK.pb` |
| 3. Remote Studio | Cliente Windows: proyectos, editor, consola, visor, compilacion y exportacion | `nucleo3_studio/RemoteStudio.pb` |

La base puede utilizarse para conectar y gestionar archivos antes de instalar el compilador. El SDK se instala despues, sin reinstalar las cuentas ni perder proyectos.

## Lenguajes de las implementaciones

En la implementación original, la lógica de instalación, puente SSH, protocolo, archivos, aislamiento, SDK, interfaz, pruebas y construcción está en `.pb` y `.pbi`. La alternativa `cpp/` traslada esas responsabilidades a C++17. Ninguna de las dos implementaciones requiere programas propios en Python para funcionar.

Un archivo `.sh` es necesariamente un guion de shell. Aqui lo genera `herramientas/EmpaquetarBase.pb`: solo verifica y extrae el paquete e inicia el instalador PureBasic compilado. La configuracion del VPS no se implementa en shell. Tambien se puede usar directamente el ejecutable `instalar_base`, sin ese envoltorio.

PureBasic puede generar codigo C internamente y utiliza herramientas del sistema; el backend del compilador no cambia el lenguaje de nuestros fuentes.

## Empezar de principio a fin

1. Construir los binarios Linux y, opcionalmente, un unico `.sh`. Consulta [construccion](docs/CONSTRUCCION.md).
2. Aplicar el nucleo base en un VPS limpio, usando la clave publica Ed25519 de Windows y la IP desde la que se conectara. Consulta [instalacion base](docs/INSTALACION_BASE.md).
3. Generar el cliente Windows y cargar su perfil SSH. Se puede explorar y transferir antes de tener el SDK.
4. Aportar el paquete oficial de PureBasic Linux, extraido en una carpeta, e instalarlo con `gestionar_sdk`. Consulta [SDK y pruebas](docs/SDK.md).
5. Comprobar sintaxis, compilar, probar y crear salidas desde Remote Studio. Consulta [cliente](docs/CLIENTE.md).
6. Generar una recuperacion privada del sistema ya configurado. Consulta [recuperacion](docs/RECUPERACION.md).

## Rutas y aislamiento

Los proyectos viven en `/srv/pbremote/proyectos`; la zona completa consultable es `/root/Zona_De_Trabajo`. El cliente usa `pbremote` y una clave forzada al puente nativo; las tareas y compilaciones usan `pbbuild`. Los programas de prueba se copian a la cache, no a `/run`, para evitar su montaje `noexec`. El socket del visor permanece en `/run`.

El SDK se guarda en `/opt/pbremote/sdk/VERSION`; `/opt/purebasic` apunta a la version activa. Esta primera integracion instala una version inicial y rechaza sustituir un SDK activo. La actualizacion y reversion entre varias versiones es un trabajo posterior, no una funcion anunciada como terminada.

La instalacion conserva la red, WireGuard, el firewall y la configuracion general de SSH. Se requiere conectividad SSH existente. Si se usa VPN, debe configurarse antes y debe indicarse la IP del cliente que el VPS ve por ella.

## Desarrollo, asistencia de IA y validación

El proyecto se ha desarrollado con asistencia de IA en código, traducción a C++, documentación y pruebas. El autor ha realizado comprobaciones funcionales de la implementación original PureBasic tanto en Windows como en Linux. Se distinguen esas comprobaciones de uso, las pruebas automáticas y las validaciones pendientes de cada versión en [transparencia y alcance de las pruebas](docs/TRANSPARENCIA.md). No se declara una revisión humana independiente completa ni una certificación de seguridad.

Consulta la [auditoria y sus correcciones](docs/AUDITORIA_2026-12-04.md), [arquitectura](docs/ARQUITECTURA.md), [validacion](docs/VALIDACION.md) y [trabajo pendiente](docs/PENDIENTES.md). Los comandos sin `--aplicar` de los instaladores muestran el plan. El diagnostico completo solo confirma si consigue compilar, abrir un programa y verificar su captura en el VPS real.

Los fuentes `.pb` y `.pbi` se guardan en UTF-8 con BOM, que necesita PureBasic para interpretar sus caracteres. Los binarios generados, el SDK oficial, perfiles reales, claves y recuperaciones privadas se excluyen del repositorio. Los avisos de terceros se conservan en [TERCEROS.md](TERCEROS.md).

## Implementacion alternativa C++

La [carpeta cpp](cpp/README.md) contiene una traduccion funcional experimental derivada de la version PureBasic, con los tres nucleos y pruebas propias. Se publica para estudio y colaboracion; no se ha validado una instalacion o recuperacion completa en VPS limpio ni su uso visual en Windows. Las pruebas ejecutadas y las diferencias estan documentadas en [su validacion](cpp/docs/VALIDACION.md). La implementacion PureBasic permanece en sus carpetas originales.
