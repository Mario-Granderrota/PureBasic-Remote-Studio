# Transparencia y alcance de las pruebas

Actualizado: 4 de diciembre de 2026.

PureBasic Remote Studio se publica como proyecto piloto para uso experimental, estudio y colaboración. Su implementación original PureBasic cuenta con comprobaciones funcionales reales en Windows y Linux. El alcance de esas comprobaciones se distingue de las pruebas de las versiones posteriores.

## Desarrollo con asistencia de IA

El proyecto ha contado con asistencia de IA en implementación, traducción a C++, documentación, análisis y preparación y ejecución de pruebas. El autor ha definido las necesidades y ha realizado comprobaciones funcionales del sistema PureBasic en su equipo Windows y su VPS Linux.

No se declara una revisión humana independiente completa del código ni una certificación de seguridad. Una compilación correcta o una batería de pruebas no acreditan por sí solas que todo el sistema sea correcto: las pruebas pueden compartir supuestos o errores con la implementación.

## Qué se ha comprobado y qué queda pendiente

| Implementación o componente | Evidencia disponible | Límite de esa evidencia |
| --- | --- | --- |
| Sistema original PureBasic, instalado de forma incremental | Comprobaciones funcionales aportadas por el autor usando el cliente Windows y el servidor Debian 12: conexión, transferencia de archivos, compilación y ejecución de pruebas. La corrección del visor 0.9.2 confirmó programa activo y captura X11 real de 800 × 600; el autor comunicó después una prueba terminada con retorno 0. | No cubre todas las funciones, configuraciones o revisiones posteriores. |
| Integración consolidada PureBasic del repositorio | Construcciones nativas y pruebas locales documentadas, incluidas comprobaciones de protocolos, archivos, fechas, procesos y generación de salidas. | Pendientes la instalación y restauración completas en un VPS limpio y la comprobación visual de la nueva revisión del cliente Windows. |
| Alternativa C++ | Compilación y pruebas automáticas registradas en Linux y Windows, además de pruebas locales e interoperabilidad limitada con PureBasic. | Pendientes el uso visual del cliente, la conexión y ejecución completas contra un despliegue real y la instalación y restauración completas. No se certifica equivalencia funcional total. |

Las comprobaciones de uso del primer grupo proceden de los resultados y capturas aportados por el autor durante el desarrollo. Los registros automáticos del repositorio describen otras pruebas con su propio alcance. No deben confundirse ni sumarse como si validaran una misma versión de principio a fin.

En particular, «pendiente de comprobación visual en Windows» se refiere a una revisión concreta del cliente consolidado o a la alternativa C++. No significa que la implementación original PureBasic nunca se haya probado en Windows.

## Cómo interpretar el estado del proyecto

El objetivo es trabajar desde Windows y aprovechar un servidor Linux propio o alquilado para compilar y probar programas PureBasic, sin necesitar WSL. La traducción de la herramienta a C++ no incorpora automáticamente soporte para proyectos escritos en otros lenguajes.

El estado piloto mantiene visibles los límites y las pruebas pendientes. No convierte los defectos en aceptables ni reemplaza su corrección. La validación de los nuevos instaladores debe realizarse en un VPS limpio de prueba; no debe sustituirse con ellos el sistema incremental de trabajo existente.

SSH restringido, separación de cuentas y aislamiento son controles del diseño. No se presentan como una garantía de seguridad global del VPS. Tampoco se prometen menor latencia ni consumos mínimos sin mediciones.

## Evidencias y seguimiento

- [Validación PureBasic](VALIDACION.md) y [auditoría de la integración](AUDITORIA_2026-12-04.md).
- [Validación C++](../cpp/docs/VALIDACION.md), con el enlace a la ejecución de integración continua.
- [Trabajo pendiente](PENDIENTES.md).
- [Propósito y escenario de uso](PROPOSITO.md).

Las futuras afirmaciones de estabilidad, equivalencia o compatibilidad deberán vincularse a una revisión concreta y a pruebas que permitan comprobarlas.
