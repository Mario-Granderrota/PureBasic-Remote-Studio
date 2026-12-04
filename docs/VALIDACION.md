# Estado de validacion de la integracion inicial

Fecha: 3 de diciembre de 2026.

Se ha ejecutado realmente:

- Construccion nativa Linux x64 de gestor, puente SSH, lanzador de aislamiento, lector de zona, visor, agentes, diagnostico, gestor SDK, instalador base, verificadores y herramientas de recuperacion.
- Construccion del cliente completo y CLI para Linux; no equivale a generar su .exe Windows.
- Pruebas PureBasic de direcciones autorizadas, nombres de version, copia SDK con huellas y permisos y rechazo de enlaces sin seguirlos.
- Dieciseis comprobaciones del modelo de fechas, UTF-8 y ordenacion. Las pruebas adicionales de hora de Madrid pueden activarse con el argumento madrid si el equipo usa esa zona.
- Interoperabilidad real con libX11 y conversion PNG, sin servidor X: XInitImage, XPutPixel y XGetPixel, colores exactos y alineacion C de XImage.
- Fork, exec y wait reales; retorno 125 de una aplicacion diferenciado de errores de arranque POSIX 2 y 13.
- Generacion real del .sh, verificacion de su paquete, extraccion, arranque del instalador PB y rechazo al ejecutarse sin root. No se han aplicado operaciones administrativas de instalacion en esa prueba.

Registro: [VALIDACION_LOCAL.txt](VALIDACION_LOCAL.txt).

Todavia no se ha ejecutado:

- Instalacion base completa en un Debian limpio, con cuentas y systemd reales.
- Instalacion del SDK mediante el nuevo gestor y diagnostico grafico completo del nuevo arbol consolidado.
- Prueba visual nativa en Windows de la nueva revisión consolidada del cliente, incluidos los cambios de caracteres, fechas y presentación. El cliente PureBasic anterior sí se ha usado funcionalmente en Windows, como se detalla a continuación.
- Restauracion completa del arbol consolidado en otro VPS.
- Fallos reales de apt, interrupciones de proceso y recuperacion de una instalacion parcialmente aplicada.

## Comprobaciones funcionales del sistema original

El autor ha utilizado y comprobado la implementación original PureBasic con el cliente ejecutándose en Windows y el servidor en su VPS Linux Debian 12. Durante ese desarrollo incremental aportó resultados de conexión, transferencia de archivos, compilación PureBasic y ejecución de pruebas. La corrección del visor 0.9.2 confirmó un programa activo y una captura X11 real de 800 × 600 en el VPS; posteriormente el autor comunicó una prueba finalizada con retorno 0 desde el cliente Windows.

Son comprobaciones funcionales reales aportadas por el autor en su entorno. No se afirma que cubran todas las funciones, combinaciones o versiones posteriores. La validación pendiente en Windows indicada arriba se refiere a la nueva revisión consolidada y a sus cambios de interfaz; no significa que el cliente PureBasic nunca se haya probado en Windows. El uso del sistema incremental tampoco acredita los nuevos instaladores ni la traducción C++.

La procedencia del desarrollo y la separación de estas evidencias se documentan en [transparencia y alcance de las pruebas](TRANSPARENCIA.md).

No se declara esta integracion una version estable. La siguiente validacion debe realizarse en un VPS limpio de prueba. La instalacion base rechaza el VPS de trabajo existente y no se ha modificado desde este desarrollo.

## Revision posterior

El 4 de diciembre de 2026 se corrigieron defectos administrativos y se ampliaron las pruebas automaticas, incluida ejecucion del .sh y carga de una .so. Consulta la [auditoria completa](AUDITORIA_2026-12-04.md) y su [registro](VALIDACION_AUDITORIA.txt). Se mantienen expresamente los limites de despliegue y Windows indicados arriba.
