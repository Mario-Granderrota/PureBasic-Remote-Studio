# Propósito y escenario de uso

Remote Studio permite seguir trabajando con el IDE de PureBasic en Windows y compilar y probar para Linux en un servidor remoto. La compilación y la ejecución Linux se trasladan al servidor; Windows conserva la edición, la gestión de proyectos y la presentación de los resultados.

Es un planteamiento útil para un equipo Windows con recursos limitados que ya puede ejecutar su IDE y el cliente, y para quien desea aprovechar un servidor Linux propio o un VPS que ya tiene contratado. No exige instalar WSL para este flujo. Tampoco exige mantener una máquina virtual Linux, un segundo arranque o un escritorio Linux completo en el equipo Windows.

## Qué hace cada equipo

| Trabajo | Equipo Windows | Servidor Linux |
| --- | --- | --- |
| Editar el proyecto | IDE PureBasic y editor auxiliar del cliente | Guarda la copia remota de fuentes y recursos |
| Crear un ejecutable Windows | Compilador Windows del IDE | No interviene |
| Revisar o compilar para Linux | Solicita la operación y muestra el resultado | Ejecuta el SDK Linux y genera el artefacto |
| Probar un programa de consola | Muestra la salida y envía la entrada | Ejecuta la copia de prueba en su aislamiento |
| Probar un programa gráfico | Muestra la captura y envía eventos | Ejecuta Xvfb y el programa y obtiene la captura |
| Transferir y explorar archivos | Gestiona la transferencia y la vista | Conserva proyectos, resultados y zona de trabajo |

Remote Studio acompaña al IDE; no es una ejecución remota del IDE Linux ni una sustitución completa del IDE Windows. Un mismo proyecto puede dirigirse a Windows y Linux si su código y sus dependencias son compatibles o incorporan las adaptaciones necesarias. Un ejecutable Windows y un ejecutable Linux son productos diferentes.

## Qué significa «ligero»

La ventaja esperada para el puesto Windows es evitar la carga local de un entorno Linux y trasladar su compilación y sus programas de prueba al servidor. El cliente sigue necesitando recursos para su interfaz, transferencias, comprobaciones de integridad y visualización.

El servidor utiliza agentes nativos y servicios con responsabilidades acotadas. La prueba gráfica requiere Xvfb y las bibliotecas correspondientes, pero el diseño no exige un escritorio Linux completo permanente ni una sesión de escritorio remoto general.

El SDK, el compilador y los programas del usuario pueden consumir memoria, CPU y disco considerables. El resultado depende del proyecto, el equipo Windows, el VPS y la red. No hay mediciones publicadas de consumo mínimo o ahorro porcentual ni una garantía de que cualquier equipo antiguo o cualquier VPS sean suficientes. Los límites de las unidades systemd son techos de ejecución, no requisitos mínimos ni mediciones de consumo.

Usar un cliente ya compilado y reconstruirlo desde los fuentes son operaciones distintas. Para reconstruir la variante C++ Windows se necesitan Visual Studio y sus herramientas; ese entorno de desarrollo no es un requisito para ejecutar el cliente ya construido. La disponibilidad de paquetes precompilados y las mediciones de recursos forman parte del trabajo pendiente.

## Aprovechar un servidor existente

El proyecto busca reutilizar un servidor Linux propio o un VPS ya contratado, sin obligar a dedicar otro equipo local a Linux. Si el servidor ya ofrece conectividad privada, por ejemplo mediante WireGuard, Remote Studio puede utilizarla junto con SSH. La VPN y su mantenimiento se administran por separado.

Reutilizar el servidor no significa que el trabajo de compilación sea gratuito en recursos ni que deba mezclarse sin evaluar su capacidad con otros servicios. La primera plataforma admitida es Debian 12 amd64. El despliegue completo de los nuevos instaladores sigue pendiente de validación en una máquina limpia de ensayo.

El instalador conserva la red, el firewall y la configuración general de SSH, pero instala dependencias y crea cuentas, rutas y unidades propias. Rechaza una instalación Remote Studio existente y no incorpora una migración automática del sistema incremental previo. El objetivo de aprovechar un VPS existente no cambia esas condiciones de instalación.

## Qué protección aporta

El diseño incorpora medidas concretas:

- Transporte SSH con autenticación por clave y verificación estricta de la identidad del servidor.
- Clave del cliente limitada a una IP de origen y al puente del protocolo, sin una consola SSH general.
- Separación entre la cuenta de conexión, la cuenta de trabajo y las operaciones administrativas.
- Ejecución mediante bubblewrap, restricciones de systemd y límites de tiempo y recursos.
- Validación de rutas, rechazo de enlaces en operaciones de proyecto y comprobación de revisiones antes de modificar.
- Comprobaciones SHA-256 para verificar contenido en transferencias y artefactos.

Estas medidas buscan reducir accesos y limitar las pruebas a las áreas y recursos previstos. No equivalen a una certificación de seguridad ni a una validación de la ejecución de código hostil. El sistema sigue dependiendo de la configuración, los permisos, las actualizaciones y la administración del servidor. SHA-256 comprueba contenido; por sí solo no acredita la identidad de quien lo entrega.

La protección debe describirse como una propiedad del diseño y sus controles, sin prometer que añadir Remote Studio haga más seguro todo servidor que ya aloje otros servicios.

## PureBasic, C++ y otros lenguajes

Actualmente ambas implementaciones de Remote Studio gestionan y compilan proyectos PureBasic. La implementación original de la herramienta está escrita en PureBasic; la alternativa experimental está escrita en C++17. El SDK oficial Linux de PureBasic sigue siendo necesario para compilar archivos `.pb` en el servidor.

El diseño puede ampliarse a otros lenguajes mediante adaptadores para sus compiladores, dependencias, opciones y pruebas. Esa ampliación todavía no está implementada. Elegir la versión C++ de Remote Studio no activa automáticamente la compilación de proyectos C++.

## Estado y referencias

Las versiones siguen siendo piloto o experimentales. Consulta la [validación original](VALIDACION.md), la [validación C++](../cpp/docs/VALIDACION.md) y el [trabajo pendiente](PENDIENTES.md). Las pruebas automatizadas no sustituyen la instalación y restauración completas ni el uso visual desde Windows.

Referencias de los componentes del escenario: [WSL, documentación de Microsoft](https://learn.microsoft.com/en-us/windows/wsl/about) y [OpenSSH](https://www.openssh.org/).
