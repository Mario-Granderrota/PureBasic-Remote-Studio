# Correspondencia con PureBasic

Base de referencia: `4df5374b013ca360c704f79bf8ae2c86b8c56ff7`. La correspondencia es de responsabilidades y protocolo, no una identidad binaria o linea por linea.

| PureBasic | C++ |
| --- | --- |
| `comun/linux/01_protocolo.pbi` | `comun/json.hpp`: enteros, limites, profundidad, claves duplicadas y Unicode |
| `comun/linux/00_posix.pbi` | `comun/posix.hpp`: descriptores RAII, marcos, sockets, bloqueo, procesos y publicacion |
| `Administracion.pbi`, `Manifiesto.pbi` | `comun/administracion.hpp`, `nucleo1/archivos.hpp` |
| `02_archivos.pbi`, `04_gestion.pbi` | `nucleo1/archivos.hpp`, `nucleo1/gestor.hpp` |
| `GestorRemoto.pb`, `03_operaciones.pbi` | `nucleo1/gestor.hpp` |
| `PuenteSSH.pb` | `puentePrincipal`, en `nucleo1/gestor.hpp` |
| `ZonaRemota.pb` | `nucleo1/zona.hpp` |
| `AislarTrabajo.pb`, `AdaptadorGcc.pb` | `nucleo1/aislamiento.hpp` |
| `GraficoServicio.pb` | `nucleo1/visor.hpp` |
| `GraficoAgente.pb`, `ConsolaAgente.pb` | `nucleo1/agentes.hpp` |
| `InstalarBase.pb` | `nucleo1/instalador.hpp` |
| `GestionarSDK.pb` | `nucleo2/sdk.hpp` |
| `Diagnostico.pb`, verificadores | `nucleo1/diagnostico.hpp`, `principal.cpp` |
| Modelo, perfil, transporte, transferencias y salidas | `nucleo3/cliente.hpp`, `comun/datos.hpp`, `comun/json.hpp` |
| `RemoteStudio.pb`, editor, zona, consola y visor | `nucleo3/windows.cpp` |
| `pbremote_cli.pb` | `nucleo3/cli.cpp` |
| Generador y restaurador privados | `recuperacion/recuperacion.hpp` |
| Construccion y empaquetado | `Makefile`, `CMakeLists.txt`, `herramientas/distribucion.hpp` |

## Decisiones de traduccion

- RAII sustituye cierres manuales de archivos, procesos y bibliotecas. El objetivo es preservar los contratos y acotar errores de traduccion.
- JSON y Base64 se validan estrictamente; SHA-256 utiliza OpenSSL en Linux y BCrypt en Windows. No se implementa una criptografia propia.
- Los procesos reciben vectores de argumentos. El protocolo no se convierte en una cadena de shell.
- El agente grafico carga Xlib y Xtst dinamicamente. La estructura XImage LP64 procede del contrato ABI ya comprobado en PureBasic; se verifica con Xlib real sin pantalla. La primera plataforma sigue siendo Linux x64.
- La interfaz Windows se reconstruye con Win32. No conserva exactamente la disposicion ni todos los paneles de la interfaz PureBasic: se concentra en proyectos, archivos, zona, editor, pruebas y exportacion. El mantenimiento administrativo del SDK se realiza con la herramienta del servidor.
- El servidor sigue compilando programas PureBasic. Reescribir la herramienta en C++ no anade automaticamente un lenguaje C++ a los proyectos del usuario.
- Las salidas de error pueden tener una redaccion diferente. Las operaciones correctas examinadas mantienen los datos, huellas, revisiones y tipos del protocolo.
- El muestreo del visor conserva peticiones individuales por SSH; no se ha introducido una optimizacion de transporte ni se promete una mejora de latencia.

## Diferencias y puntos pendientes

No se ha demostrado una equivalencia completa de los dos sistemas. Deben probarse instalacion limpia, restauracion privada, GUI Windows, captura X11 de un programa real y entrada interactiva en el nuevo conjunto. La compilacion de la GUI no sustituye esa comprobacion visual.

La ventana de zona completa conserva el modo de solo lectura y la ordenacion de la pagina visible. La GUI alternativa no ofrece todos los formatos avanzados y paneles de diagnostico del original; el CLI permite acceder a las operaciones disponibles del protocolo. La migracion desde instalaciones existentes y la actualizacion entre varios SDK siguen pendientes en ambas implementaciones.
