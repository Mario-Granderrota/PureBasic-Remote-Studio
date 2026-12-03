# Nucleo 2: instalacion del SDK y sistema completo

Requiere la base consolidada 0.10.1-piloto. No instala el SDK comercial desde GitHub: el administrador obtiene del fabricante el paquete Linux x64 correspondiente a su licencia y lo extrae en una carpeta.

Ejemplo para una carpeta `/root/purebasic` y version 6.41, primero en modo plan:

```sh
/opt/pbremote/bin/gestionar_sdk --origen /root/purebasic --version 6.41
```

Aplicacion:

```sh
/opt/pbremote/bin/gestionar_sdk --origen /root/purebasic --version 6.41 --aplicar
```

El gestor instala dependencias de compilacion y ejecucion grafica, verifica la simulacion de apt para rechazar la incorporacion de Python, copia y verifica los archivos del SDK y normaliza propietarios y permisos. Rechaza enlaces y archivos especiales en el arbol aportado. Comprueba que la version del compilador coincide con la solicitada.

El SDK se publica en `/opt/pbremote/sdk/6.41` y se activa mediante `/opt/purebasic`. Los descriptores pkg-config y los enlaces a bibliotecas se preparan en `/opt/pbremote/enlace-gui`, sin instalar el conjunto de desarrollo de GTK que introducia dependencias no deseadas en la instalacion anterior.

La carpeta de origen puede estar en un montaje noexec: la consulta del compilador se realiza despues de copiarlo a la etapa de instalacion.

Antes de confirmar, se inicia el visor y se ejecuta el diagnostico completo: aislamiento, lectura de zona, compilacion C, arranque de un programa grafico, captura 800x600 con el color de la ventana, cierre y limpieza del proyecto propio. Si falla, se intenta retirar solo los destinos publicados por esta instalacion y conservar el estado previo del visor. Una retirada incompleta se comunica expresamente. Las dependencias apt permanecen.

Tambien puedes repetir el diagnostico posteriormente:

```sh
/opt/pbremote/bin/diagnostico --completo
```

## Limites de esta primera version

La integracion inicial se prepara para Debian 12 amd64 y PureBasic 6.41. Aceptar un nombre de version no demuestra que esa version sea compatible: otras versiones y distribuciones requieren sus propias pruebas.

La primera implementacion instala el SDK inicial y rechaza sustituir uno activo. Aun no se ofrece actualizacion entre versiones ni reversion automatica a otro SDK conservado. El panel del cliente muestra la version declarada en el perfil instalado. El mantenimiento del SDK permanece como operacion administrativa local, no como una orden arbitraria enviada por SSH.
