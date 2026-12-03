# Recuperacion privada de una instalacion real

Los fuentes estan en `recuperacion/`; se construyen junto a los binarios Linux. En la instalacion base se conservan el generador, el restaurador y su plantilla.

Cuando la instalacion completa este validada y configurada:

```sh
/opt/pbremote/bin/crear_recuperacion /root/Recuperar_RemoteStudio_2026-12-03.sh
```

El archivo resultante contiene el estado real de SDK, cuentas, proyectos y configuracion. Puede contener claves y otros datos privados. Se guarda fuera del VPS y fuera de GitHub. No es el instalador publico del nucleo 1.

El restaurador exige un Debian 12 amd64 limpio y no sustituye una instalacion existente. La recuperacion de configuracion SSH y WireGuard es una opcion separada porque cambia el acceso de red; por defecto se conserva la red del destino.

La adaptacion al SDK anidado en `/opt/pbremote/sdk` esta incluida en los fuentes consolidados. La restauracion completa del nuevo arbol sigue pendiente de prueba real en otro VPS. Las pruebas anteriores sobre archivos temporales no equivalen a esa validacion.

El envoltorio restaura desde una carpeta privada bajo HOME. Si ese montaje impide ejecutar, indica otro directorio privado ejecutable mediante `PBREMOTE_TMPDIR`. Antes de extraer se rechazan destinos ocupados, enlaces rotos e identidades duplicadas u ocupadas. Un fallo despues de crear cuentas o extraer archivos puede dejar una restauracion parcial; esta version no ofrece reversion transaccional completa.
