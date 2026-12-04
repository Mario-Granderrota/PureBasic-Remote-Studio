# Antes de una version estable

1. Instalar el paquete base en una maquina Debian 12 amd64 limpia y comprobar clave forzada, restricciones SSH, socket, gestion de proyectos y lectura de zona desde Windows.
2. Instalar el SDK oficial 6.41 aportado por su titular y exigir el diagnostico completo real. Verificar consola, entrada interactiva, ventanas y biblioteca .so, ademas de la prueba automatica de captura.
3. Probar reversion ante fallos reales de apt, systemd, disco lleno, permisos y namespaces; documentar recuperacion de una interrupcion o corte de proceso durante la instalacion.
4. Generar el cliente nativo Windows y comprobar visualmente codificacion, fecha local, ordenacion, navegacion, subida de arboles y exportacion.
5. Crear una recuperacion privada y restaurarla en otro VPS limpio. Comprobar el SDK anidado y el estado de las cuentas.
6. Diseñar actualizacion idempotente y migracion desde la instalacion incremental 0.8.1 con correcciones 0.9.2/0.9.3. La primera base consolidada no sustituye ese sistema existente.
7. Gestionar varias versiones del SDK con activacion y reversion verificadas.
8. Incorporar mas distribuciones y arquitecturas solo despues de sus pruebas.

## Distribución, recursos y ampliación

- Publicar paquetes precompilados identificados como piloto/experimentales, con huellas y procedencia, para que quien solo necesite usar el cliente no tenga que reconstruirlo en un equipo de recursos limitados.
- Medir consumo de memoria, CPU y tráfico en reposo, transferencia, compilación, consola y visor; documentar el equipo Windows, el VPS y la red empleados. Distinguir los límites configurados de los requisitos y el consumo reales.
- Evaluar la convivencia con otros servicios del VPS y documentar el alcance de sus controles de aislamiento antes de afirmar mejoras de seguridad global.
- Diseñar adaptadores para proyectos en otros lenguajes. Actualmente la alternativa C++ es una traducción de la herramienta y sigue compilando proyectos PureBasic.

Mejoras posteriores del explorador: borrado de paquetes en la zona completa con proteccion frente a cambios, ordenacion global entre paginas y consulta de arboles muy grandes. Actualmente esa ventana sigue siendo de solo lectura.
