# PureBasic Remote Studio

Desarrollo y pruebas de PureBasic Linux desde Windows, con SSH y ejecucion aislada en el VPS.

Proyecto independiente. Codigo propio en PureBasic, con licencia MIT. Primera plataforma de servidor: Debian 12 amd64. El cliente se construye con PureBasic 6.41 para Windows x64.

**Estado: 0.10.1-piloto, integracion revisada.** Los programas compilan y hay pruebas locales. La nueva instalacion completa en un VPS limpio todavia debe validarse. El sistema anterior se probo de forma incremental en un VPS real; eso no sustituye la prueba de este instalador nuevo. No se debe ejecutar sobre aquella instalacion existente: la base rechaza sobrescribirla.

## Tres nucleos

| Nucleo | Funcion | Entrada principal |
| --- | --- | --- |
| 1. Base del VPS | Cuentas separadas, SSH restringido, gestor, zona de trabajo, archivos y aislamiento | `nucleo1_base/instalador/InstalarBase.pb` |
| 2. SDK de PureBasic | Instala el SDK oficial aportado por el usuario, dependencias y enlace grafico; verifica compilacion y captura reales | `nucleo2_sdk/GestionarSDK.pb` |
| 3. Remote Studio | Cliente Windows: proyectos, editor, consola, visor, compilacion y exportacion | `nucleo3_studio/RemoteStudio.pb` |

La base puede utilizarse para conectar y gestionar archivos antes de instalar el compilador. El SDK se instala despues, sin reinstalar las cuentas ni perder proyectos.

## Que significa todo en PureBasic

La logica de instalacion, puente SSH, protocolo, archivos, aislamiento, SDK, interfaz, pruebas y construccion esta en `.pb` y `.pbi`. No hay programas propios en Python, PowerShell, JavaScript o C.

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

## Desarrollo y validacion

Consulta la [auditoria y sus correcciones](docs/AUDITORIA_2026-12-04.md), [arquitectura](docs/ARQUITECTURA.md), [validacion](docs/VALIDACION.md) y [trabajo pendiente](docs/PENDIENTES.md). Los comandos sin `--aplicar` de los instaladores muestran el plan. El diagnostico completo solo confirma si consigue compilar, abrir un programa y verificar su captura en el VPS real.

Los fuentes se guardan en UTF-8 con BOM, que necesita PureBasic para interpretar sus caracteres. Los binarios generados, el SDK oficial, perfiles reales, claves y recuperaciones privadas se excluyen del repositorio. Los avisos de terceros se conservan en [TERCEROS.md](TERCEROS.md).

## Implementacion alternativa C++

La [carpeta cpp](cpp/README.md) contiene una traduccion funcional experimental derivada de la version PureBasic, con los tres nucleos y pruebas propias. Se publica para estudio y colaboracion; no se ha validado una instalacion o recuperacion completa en VPS limpio ni su uso visual en Windows. Las pruebas ejecutadas y las diferencias estan documentadas en [su validacion](cpp/docs/VALIDACION.md). La implementacion PureBasic permanece en sus carpetas originales.
