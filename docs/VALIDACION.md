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
- Prueba visual nativa Windows del cliente del repositorio.
- Restauracion completa del arbol consolidado en otro VPS.
- Fallos reales de apt, interrupciones de proceso y recuperacion de una instalacion parcialmente aplicada.

La instalacion anterior, ensamblada incrementalmente, si obtuvo captura X11 real y programa activo en el VPS del usuario con la correccion 0.9.2. Ese resultado se conserva como antecedente de los agentes, no como prueba de los nuevos instaladores.

No se declara esta integracion una version estable. La siguiente validacion debe realizarse en un VPS limpio de prueba. La instalacion base rechaza el VPS de trabajo existente y no se ha modificado desde este desarrollo.

## Revision posterior

El 4 de diciembre de 2026 se corrigieron defectos administrativos y se ampliaron las pruebas automaticas, incluida ejecucion del .sh y carga de una .so. Consulta la [auditoria completa](AUDITORIA_2026-12-04.md) y su [registro](VALIDACION_AUDITORIA.txt). Se mantienen expresamente los limites de despliegue y Windows indicados arriba.
