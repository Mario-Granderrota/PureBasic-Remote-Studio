# Auditoria del repositorio publicado

Fecha de cierre: 4 de diciembre de 2026. Revision inicial examinada: `a0e9e3ddfdd1601c5baba4706ee27048f6a3b659`. Correcciones: servidor `0.10.1-piloto`; cliente `0.9.3`.

## Dictamen

La division en tres nucleos es logica y se puede mantener. El repositorio inicial contenia defectos de instalacion, reversion y documentacion que impedian considerarlo terminado. Esta revision los corrige y amplia la comprobacion automatica. Sigue siendo una version piloto: no acredita todavia una instalacion y restauracion completas en maquinas limpias ni una validacion visual nativa en Windows de la nueva revision consolidada del cliente. El cliente original PureBasic sí se ha utilizado y comprobado funcionalmente en Windows conectado al VPS Linux del autor; ese antecedente se distingue de las comprobaciones de esta revisión.

El usuario no necesita repetir pruebas manuales para obtener este dictamen. Las comprobaciones aqui descritas se han realizado durante la revision. La validacion de despliegue pendiente puede hacerse posteriormente en maquinas desechables; no exige modificar el VPS de trabajo.

## Coherencia del producto

| Elemento | Evaluacion |
| --- | --- |
| Base minima | Apropiada para cuentas, SSH restringido, proyectos, lector de zona y aislamiento. Puede gestionar archivos sin SDK. No configura automaticamente VPN, firewall ni politica general de SSH. |
| SDK separado | Evita mezclar la preparacion del acceso con la licencia y las dependencias del compilador. El SDK oficial lo aporta su titular; no se publica. |
| Cliente PureBasic | Conserva comprobacion de sintaxis, compilacion, prueba y exportacion como acciones distintas. Un retorno 0 del compilador no acredita que el programa se haya ejecutado. |
| Tres archivos .sh diferentes | La salida de un programa, el instalador publico y la recuperacion privada tienen funciones distintas y estan documentados por separado. |
| Portabilidad | Primera combinacion admitida: Debian 12 amd64 y PureBasic 6.41. No se promete funcionamiento en cualquier VPS, distribucion o arquitectura. |
| Versiones | La revision del servidor se centraliza en `comun/linux/Version.pbi`. El cliente conserva su numeracion propia; no es necesario que ambas coincidan. |
| Lenguaje | La logica propia se conserva en PureBasic. Los envoltorios shell generados verifican, extraen o arrancan binarios. No se incorpora Python al proyecto ni a sus instaladores. |

## Defectos encontrados y correcciones

| Gravedad | Hallazgo en la integracion inicial | Correccion |
| --- | --- | --- |
| Alta | La reversion del SDK podia retirar `enlace-gui` sin registrar que lo hubiera publicado esa invocacion, y detener o deshabilitar un visor previo. | Registro separado de publicaciones y de la activacion intentada; conservacion del estado previo, incluida habilitacion temporal. Cuatro escenarios automaticos comprueban estos comportamientos. |
| Alta | La reversion base no registraba todos los efectos parciales y descartaba errores de retirada. | Registro antes de publicar archivos reservados, seguimiento de datos propios y sockets, retirada de instancias propias y aviso explicito de reversion incompleta. Los directorios con datos posteriores se conservan. |
| Alta | La restauracion confundia enlaces rotos con rutas ausentes y comprobaba pocos destinos antes de extraer. | Consulta `lstat`, comprobacion de todas las rutas declaradas y de la cache, rechazo de duplicados e identidades ocupadas, y nueva comprobacion de identidades despues de apt. |
| Media | Una salida administrativa truncada podia utilizarse como si estuviese completa para comprobar dependencias. | Captura por bytes con indicador de truncamiento y decodificacion UTF-8 al final. Las simulaciones incompletas se rechazan. La recuperacion usa el mismo capturador. |
| Media | El manifiesto podia omitir errores de lectura, enlaces o archivos especiales; el empaquetador no exigia que el conjunto fuese exacto. | Construccion que falla ante esas situaciones y verificacion de archivos ausentes, alterados, adicionales y registros duplicados antes de empaquetar o instalar. |
| Media | Una captura PNG con cabecera y huella correctas podia ser una pantalla vacia. | El diagnostico verifica el formato de nuestro agente, descomprime el contenido y exige el color caracteristico de la ventana de prueba. Da un plazo breve para que la ventana se dibuje. |
| Media | La instalacion base confirmaba el lector de zona sin exigir que el aislamiento funcionase realmente. | Antes de confirmar se ejecuta el diagnostico del gestor, zona y aislamiento; no requiere SDK. |
| Media | El envoltorio del instalador no terminaba expresamente tras algunas senales. La recuperacion extraia el ejecutable en `/tmp`, que puede ser noexec. | Salidas explicitas ante HUP/INT/TERM; recuperacion bajo HOME con alternativa `PBREMOTE_TMPDIR`. Archivo comprimido y distribucion extraida quedan separados para no contaminar el manifiesto. |
| Media | Dos fallos de lectura de huella podian producir cadenas vacias iguales. | Las copias administrativas y del SDK exigen una huella SHA-256 de 64 caracteres antes de aceptar la igualdad. |
| Media | La publicacion de una recuperacion no exigia una ruta realmente ausente ni una operacion atomica sin sustitucion. | Rechazo de enlaces rotos y publicacion mediante `renameat2` sin sobrescritura; se exige tambien una huella valida. |
| Baja | El ejemplo `Recuperar_RemoteStudio.sh` no cumplia el prefijo obligatorio del generador. | Ejemplo corregido a `Recuperar_RemoteStudio_2026-12-03.sh`. |
| Baja | La restauracion no preparaba expresamente el archivo de bloqueo de operaciones. | Se crea con propietario pbbuild y permisos 0600 antes de activar servicios. |

## Comprobaciones ejecutadas

- Construccion nativa Linux x64 de los quince ejecutables de distribucion y de las herramientas de construccion y pruebas.
- Compilacion completa del cliente y CLI en Linux. Esto comprueba esa plataforma; no se presenta como un .exe Windows compilado.
- Ocho grupos de pruebas locales PureBasic: parametros base, copia SDK, modelo del explorador, administracion, pantalla, transacciones SDK, flujo de acciones y biblioteca.
- Dieciseis comprobaciones de fechas, UTF-8, tipos y ordenacion; otras dieciseis de estados del flujo y generacion de salidas.
- Captura de salida UTF-8, deteccion de truncamiento, conservacion de archivos y arboles ajenos, retirada de los propios y enlaces rotos.
- Contencion real de `flock`: rechazo al vencer un plazo corto y adquisicion despues de liberarse el bloqueo.
- Manifiesto integro aceptado; archivo adicional, archivo alterado, registro duplicado y enlace roto rechazados.
- Cuatro transacciones del gestor SDK en carpetas temporales: publicacion en conflicto con datos ajenos, fallo del diagnostico con visor inicialmente parado, fallo con visor activo y habilitado temporalmente, y camino correcto. Apt, systemctl y el diagnostico final se simulan; copia, huellas, permisos, enlaces, renombrado, bloqueos y retirada de archivos se ejecutan realmente. No equivalen a instalar el SDK oficial en un VPS limpio.
- PNG sintetico con el color de prueba aceptado; pantalla negra, datos truncados y filtro incompatible rechazados. Esto no sustituye una captura X11 en funcionamiento.
- Verificadores existentes: interoperabilidad real XImage/Xlib y PNG; fork/exec/wait y distincion entre retorno 125 y errores POSIX 2 y 13.
- Un unico .sh de programa generado y ejecutado: salida `Resultado: 42` y retorno 0.
- Biblioteca .so compilada, descargada mediante el flujo del cliente, verificada por SHA-256, cargada y funcion `Sumar(17,25)` ejecutada con resultado 42.
- Instalador .sh generado: cabecera shell validada, integridad comprobada, distribucion extraida y arranque nativo confirmado mediante el rechazo esperado sin root. No se ha aplicado una instalacion administrativa en esa comprobacion.
- Manifiesto de la distribucion extraida verificado completo y paquete con archivo adicional rechazado antes de publicar una salida.
- Todos los fuentes `.pb` y `.pbi` conservan BOM UTF-8. Datos de terceros comprobados con su manifiesto, sin modificarlos.
- Revision de archivos versionados y exclusiones: no se han localizado claves privadas, perfiles operativos ni SDK comercial entre los archivos publicados. Las IP de documentacion son ejemplos.

Registro resumido reproducible: [VALIDACION_AUDITORIA.txt](VALIDACION_AUDITORIA.txt). La entrada automatica es `herramientas/PruebasLocales.pb`; sus fixtures tambien estan escritos en PureBasic.

## Limites que siguen abiertos

1. Instalacion limpia real con apt, cuentas, autenticacion SSH, systemd y namespaces. La politica SSH existente puede impedir la cuenta aunque `sshd -t` acepte la configuracion; el diagnostico local no acredita autenticacion desde Windows.
2. Instalacion real del SDK con el nuevo gestor y captura del nuevo arbol consolidado. La prueba X11 que funciono en el VPS con 0.9.2 es un antecedente valido de los agentes, no una prueba del instalador nuevo.
3. Nueva revisión consolidada del cliente Windows: ventana, escalado y cambios de caracteres y fecha local requieren comprobación visual en Windows. El modelo tiene pruebas, pero eso no certifica el aspecto visual de esta revisión del .exe. El cliente PureBasic original sí tiene comprobaciones funcionales del autor en Windows contra Linux.
4. Recuperacion completa en otro VPS, incluidos permisos, cuentas y arranque. Su integridad SHA-256 acredita contenido, no restauracion funcional. Si falla tras crear cuentas o extraer parcialmente, no hay una reversion transaccional completa.
5. Fallos reales de apt/systemd, disco lleno, SIGKILL y corte electrico. La reversion de errores controlados se ha mejorado, pero no es un diario persistente de instalacion ni elimina paquetes Debian ya instalados.
6. ASM, entrada interactiva y todas las combinaciones de compilacion y recursos no quedan acreditadas por las pruebas de consola, .so y PNG aqui realizadas. La salida .sh integra el ELF; no integra automaticamente bibliotecas del sistema ni recursos externos.
7. Migracion automatica desde el VPS incremental, actualizacion entre varios SDK y otras distribuciones/arquitecturas.
8. Borrado desde la ventana de zona completa y ordenacion global entre paginas. La vista completa sigue siendo de lectura y descarga; las operaciones de modificacion pertenecen a los proyectos.

No se ha modificado el VPS de trabajo. Se puede conservar el repositorio publico como piloto documentado; no debe anunciarse como instalador universal o recuperacion plenamente validada mientras permanezcan estos limites.

## Procedencia y alcance de la revisión

El desarrollo, la traducción y esta revisión han contado con asistencia de IA. Las comprobaciones automáticas y el análisis del código descritos aquí no constituyen una revisión humana independiente completa ni una certificación de seguridad. Las comprobaciones funcionales del autor con PureBasic en Windows y Linux son evidencia de uso real del sistema incremental; no se extienden automáticamente al instalador consolidado ni a C++. Véase [transparencia y alcance de las pruebas](TRANSPARENCIA.md).
