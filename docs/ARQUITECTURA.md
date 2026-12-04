# Arquitectura y contratos

## Puesto Windows y servidor Linux

El propósito es mantener el IDE y la interfaz en Windows y trasladar la compilación y las pruebas Linux al servidor. Este flujo no necesita WSL en el cliente. La compilación Windows continúa en su IDE local; Remote Studio no sustituye el IDE ni ejecuta su versión Linux dentro de Windows.

La reutilización de un servidor existente y la reducción de carga local son objetivos del diseño, no garantías de consumo o seguridad global. Actualmente se admiten proyectos PureBasic; la implementación C++ no incorpora por sí misma otros compiladores de proyecto. Consulta el [propósito y sus límites](PROPOSITO.md).

## Flujo

Remote Studio Windows envia una peticion JSON por stdin de OpenSSH. La clave autorizada obliga a ejecutar `puente_ssh`; este valida el comando fijo y la trama y la entrega al socket local. systemd arranca una instancia de `gestor_remoto` como pbbuild por peticion.

El gestor valida operaciones y rutas. Las lecturas de la zona completa se reenvian a un lector de solo lectura con raiz fija. Compilar y ejecutar trabajos usa `aislar_trabajo`, escrito en PureBasic, que construye un vector de argumentos de bubblewrap sin interpretar comandos remitidos por el cliente.

El visor y la consola usan `grafico_servicio`, que mantiene una sesion por vez y sus copias privadas. El agente grafico arranca Xvfb y captura PNG; el de consola usa una PTY. Los ejecutables privados residen bajo la cache, no en el montaje noexec de /run.

## Responsabilidades

- Nucleo 1: protocolo, cuentas, autenticacion por clave ya disponible, almacenamiento, servicios y limites de ejecucion. Funciona sin SDK para las operaciones de archivos.
- Nucleo 2: instalacion administrativa del SDK y de sus bibliotecas de ejecucion, activacion inicial y comprobacion real. No acepta comandos administrativos arbitrarios por el protocolo del usuario.
- Nucleo 3: experiencia de trabajo. Distingue revision, compilacion, prueba y exportacion. No necesita ejecutar un compilador Linux en Windows.
- Recuperacion: genera un producto privado a partir de una instalacion existente; no forma parte del instalador publico distribuible.

## Contratos de compatibilidad

Se conserva el protocolo JSON v0, el comando SSH fijo `pbremote-v0` y los nombres de las cuentas. El servidor consolidado informa `0.10.1-piloto`; el sufijo mantiene desactivado el antiguo mecanismo remoto de actualizacion del SDK, que no es el nuevo gestor administrativo.

No se ejecutan nombres de archivo como instrucciones shell. Se mantienen limites de mensajes, huellas SHA-256, revisiones antes de modificar, rechazo de escapes y enlaces en rutas operativas y limites de tiempo y recursos.

Cada plataforma nueva necesita un perfil de dependencias y pruebas. El objetivo de portabilidad significa reproducir una configuracion admitida; no significa ejecutar un mismo binario x64 en cualquier arquitectura o distribucion.

## Instalacion publica y restauracion privada

El instalador publico contiene el software propio y configuraciones genericas. Recibe una clave publica y parametros del administrador. No contiene el SDK comercial ni secretos reales.

Una restauracion privada contiene el estado de una maquina concreta y puede incluir SDK licenciado y configuracion privada. Ambos productos se construyen en PureBasic, pero tienen propositos y condiciones de distribucion diferentes.
