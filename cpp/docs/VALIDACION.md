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

Los resultados adicionales de construccion, arranque, empaquetado, sanitizadores y CI se registraran aqui cuando terminen. El flujo automatico `.github/workflows/cpp.yml` compila Linux y Windows y ejecuta pruebas locales, sin instalar nada en un VPS.

## No acreditado

- Despliegue base con apt, cuentas, autenticacion SSH, systemd y namespaces en una maquina limpia.
- Instalacion real del SDK oficial mediante el gestor C++.
- Arranque real de Xvfb, programa grafico, captura e interaccion en el despliegue C++.
- Uso de la consola PTY desde Windows contra ese despliegue.
- Comportamiento visual, escalado, arrastre, editor y ventanas del cliente Windows.
- Restauracion completa en otra maquina y recuperacion ante cortes de proceso, disco lleno o fallos de servicios.
- Compatibilidad completa con otras versiones, distribuciones, arquitecturas o clientes.

El VPS de trabajo del usuario no se ha modificado. Una etiqueta de traduccion experimental refleja estos limites; no sustituye las pruebas que faltan.
