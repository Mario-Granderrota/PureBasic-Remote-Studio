# Recuperacion privada de una instalacion real

Los fuentes estan en `recuperacion/`; se construyen junto a los binarios Linux. En la instalacion base se conservan el generador, el restaurador y su plantilla.

Cuando la instalacion completa este validada y configurada:

```sh
/opt/pbremote/bin/crear_recuperacion /root/Recuperar_RemoteStudio.sh
```

El archivo resultante contiene el estado real de SDK, cuentas, proyectos y configuracion. Puede contener claves y otros datos privados. Se guarda fuera del VPS y fuera de GitHub. No es el instalador publico del nucleo 1.

El restaurador exige un Debian 12 amd64 limpio y no sustituye una instalacion existente. La recuperacion de configuracion SSH y WireGuard es una opcion separada porque cambia el acceso de red; por defecto se conserva la red del destino.

La adaptacion al SDK anidado en `/opt/pbremote/sdk` esta incluida en los fuentes consolidados. La restauracion completa del nuevo arbol sigue pendiente de prueba real en otro VPS. Las pruebas anteriores sobre archivos temporales no equivalen a esa validacion.
