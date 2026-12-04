# Validacion de la traduccion C++

**Estado: experimental. Derivada de PureBasic; no se ha validado una instalacion o recuperacion completa en un VPS limpio ni el uso visual del cliente Windows. No se afirma equivalencia completa ni menor latencia.**

Fecha: 4 de diciembre de 2026. Fuente PureBasic: `4df5374b013ca360c704f79bf8ae2c86b8c56ff7`.

## Comprobado localmente

- Compilacion nativa del servidor completo y CLI con g++, C++17, OpenSSL y zlib.
- Ciento veinte comprobaciones locales de protocolo, SHA-256, Base64, UTF-8, nombres, rutas, archivos, proyectos, cuotas, revisiones, renombrado, borrado, artefactos, zona por bloques, paginacion, deteccion de cambios, reversion SDK, bloqueo y captura desde memoria.
- En esas pruebas, los artefactos ELF y .so se construyen realmente con g++. Se simula el ejecutor del compilador PureBasic para comprobar los contratos del gestor; eso no acredita una compilacion PureBasic dentro de bwrap.
- La .so se carga realmente y `Sumar(17,25)` devuelve 42.
- El unico .sh se genera y se ejecuta realmente; conserva un argumento y el retorno 7 del programa de prueba.
- Cuarenta y dos intercambios comparados con el gestor PureBasic compilado desde la referencia: proyectos, carpetas, subida y descarga binaria/UTF-8, orden, manifiestos, revisiones, renombrado, borrado y rechazos. Se utilizan rutas temporales; no SSH ni bwrap. No se comparan literalmente los mensajes de error.
- Comprobacion XImage/Xlib y PNG desde memoria, sin servidor X.

## Comprobaciones adicionales terminadas

- `make test`: correcto; incluye las 120 comprobaciones, pruebas comunes y verificadores de arranque y Xlib/PNG.
- Arranque real: se distinguen `exec` correcto, retorno 125 de una aplicacion, archivo inexistente (POSIX 2) y permiso de ejecucion ausente (POSIX 13).
- AddressSanitizer y UndefinedBehaviorSanitizer: las 120 comprobaciones terminan correctamente. Se desactiva solamente LeakSanitizer porque el entorno local esta instrumentado con ptrace y ese detector no puede ejecutarse; no se acredita ausencia de fugas.
- Distribucion Linux y unico instalador `.sh` generados realmente. Se valida la cabecera shell, la integridad del archivo integrado y el manifiesto completo tras extraer. El instalador arranca y rechaza correctamente ejecutarse sin root; no se aplica una instalacion administrativa.
- Un archivo integrado corrupto se rechaza por SHA-256 antes de extraer. Una distribucion con un archivo adicional se rechaza antes de publicar una salida.
- Comparador escrito en C++ construido y ejecutado: reproduce los 42 intercambios contra el gestor PureBasic compilado. No depende de Python.

## Compilacion y pruebas automaticas en GitHub

[CI verificada: ejecucion 47303726256](https://github.com/Mario-Granderrota/PureBasic-Remote-Studio/actions/runs/47303726256), codigo `0bdf4884d0c0909200548d0f504c3fb582096a4e`:

| Entorno | Resultado | Alcance |
| --- | --- | --- |
| Ubuntu 22.04 | Correcto | Construccion CMake, servidor/CLI y cuatro grupos CTest |
| Windows Server 2022 x64, MSVC 19.44 | Correcto | Compilacion y enlace de `RemoteStudio.exe`, CLI y pruebas comunes; CTest correcto |

La primera compilacion automatica detecto errores de tipos y de seleccion del Windows SDK, que se corrigieron antes de esta ejecucion correcta. Compilar la GUI y ejecutar pruebas comunes no equivale a usar visualmente el programa.

El flujo `.github/workflows/cpp.yml` queda disponible para cambios posteriores y no instala nada en un VPS. Registro resumido: [VALIDACION_EJECUTADA.txt](VALIDACION_EJECUTADA.txt).

Para reproducir la comparacion opcional, con un SDK oficial PureBasic ya disponible y desde `cpp/`:

```sh
make build/comparar_purebasic build/pruebas
./build/comparar_purebasic .. /opt/purebasic "$PWD/build/pruebas" "$PWD/build/comparacion-nueva"
```

La carpeta de comparacion debe ser nueva. Sus copias de los fuentes se adaptan exclusivamente a rutas temporales; no se modifica la instalacion del VPS.

## No acreditado

- Despliegue base con apt, cuentas, autenticacion SSH, systemd y namespaces en una maquina limpia.
- Instalacion real del SDK oficial mediante el gestor C++.
- Arranque real de Xvfb, programa grafico, captura e interaccion en el despliegue C++.
- Uso de la consola PTY desde Windows contra ese despliegue.
- Comportamiento visual, escalado, arrastre, editor y ventanas del cliente Windows.
- Restauracion completa en otra maquina y recuperacion ante cortes de proceso, disco lleno o fallos de servicios.
- Compatibilidad completa con otras versiones, distribuciones, arquitecturas o clientes.

El VPS de trabajo del usuario no se ha modificado. Una etiqueta de traduccion experimental refleja estos limites; no sustituye las pruebas que faltan.

## Procedencia y relación con PureBasic

La traducción, su revisión y la preparación de pruebas han contado con asistencia de IA. No se declara una revisión humana independiente completa. Las pruebas automáticas pueden compartir supuestos con la implementación y no sustituyen esa revisión ni el despliegue real.

El autor ha utilizado y comprobado funcionalmente el sistema original PureBasic con el cliente en Windows y el servidor en Linux, incluida una prueba gráfica del sistema incremental. Este antecedente no acredita el funcionamiento completo de C++ ni los instaladores nuevos. Las evidencias de cada implementación se separan en [transparencia y alcance de las pruebas](../../docs/TRANSPARENCIA.md).
