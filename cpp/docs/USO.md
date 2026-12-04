# Instalacion y uso: C++ experimental

Esta documentacion explica el diseno y los comandos. No acredita que se haya validado el despliegue completo. Utilizar solo un VPS Debian 12 amd64 de ensayo, limpio y prescindible. La instalacion de trabajo anterior se conserva.

## Escenario de trabajo

Se utiliza el IDE de PureBasic en Windows y se delegan la compilación y las pruebas Linux en el servidor, sin necesitar WSL local. La compilación de programas Windows continúa en el IDE Windows. La interfaz y las transferencias consumen recursos locales; el SDK y los programas de prueba utilizan los del VPS.

Se busca aprovechar un servidor propio o un VPS ya contratado, con controles de acceso y aislamiento, sin prometer un consumo mínimo o seguridad global. La implementación C++ no añade automáticamente proyectos de otros lenguajes. El [propósito general](../../docs/PROPOSITO.md) describe estas condiciones y los límites de reutilización de un servidor existente.

## Base

Subir el instalador generado y una clave publica Ed25519. La IP es la del cliente tal como la ve el VPS, por ejemplo a traves de WireGuard:

```sh
sh ./instalar-pbremote-cpp.sh --cliente 10.8.0.2 --clave-publica /root/id_ed25519.pub
sh ./instalar-pbremote-cpp.sh --cliente 10.8.0.2 --clave-publica /root/id_ed25519.pub --aplicar
```

No se crea VPN ni se modifica la politica general de SSH, red o firewall. Debe existir acceso SSH administrativo. El instalador comprueba el manifiesto, separa las cuentas y exige un diagnostico local antes de confirmar. Ese diagnostico no prueba la autenticacion desde Windows. Los paquetes Debian instalados permanecen si falla una fase. Un corte de proceso no dispone de una transaccion persistente de recuperacion.

## SDK oficial

El titular obtiene y extrae su SDK oficial Linux. La primera version instala uno inicial y rechaza sustituir un SDK activo:

```sh
/opt/pbremote/bin/gestionar_sdk --origen /root/purebasic --version 6.41
/opt/pbremote/bin/gestionar_sdk --origen /root/purebasic --version 6.41 --aplicar
/opt/pbremote/bin/diagnostico --completo
```

La simulacion de apt rechaza incorporar Python y rechaza una salida incompleta. La consulta del compilador se realiza despues de copiarlo a una etapa ejecutable. El SDK se activa mediante `/opt/purebasic`. El diagnostico completo intenta compilar, abrir un programa y comprobar una captura con el color esperado. No certifica el comportamiento funcional de programas arbitrarios.

## Cliente Windows y CLI

Carga el perfil de conexion existente. Antes de usar el cliente debe estar verificada la clave de host del VPS en known_hosts. Las claves con frase de paso deben estar cargadas en el agente OpenSSH, porque el transporte usa modo no interactivo.

Selecciona un proyecto para modificar archivos. La vista Zona completa es de solo lectura. Doble clic abre carpetas o una vista de texto/hexadecimal. La vista previa de zona se limita al primer bloque; Descargar transfiere el archivo completo por bloques con revision estable y SHA-256 por bloque. Los enlaces y archivos especiales se muestran, pero no se abren.

La subida de carpetas prepara un inventario y rechaza enlaces, rutas no portables y colisiones. Si una transferencia se interrumpe puede quedar una subida parcial de archivos ya confirmados. Actualizar permite consultar el estado real.

La prueba grafica aparece en una ventana separada. La consola admite entrada de texto. Cerrar prueba retira la sesion; el servidor tambien limita su inactividad a cinco minutos y su duracion total a quince minutos. El cierre abrupto del cliente puede dejar la sesion hasta su caducidad.

Ejemplos CLI:

```text
pbremote-cli conexion.json estado
pbremote-cli conexion.json proyectos
pbremote-cli conexion.json listar Pruebas_1
pbremote-cli conexion.json subir Pruebas_1 /ruta/local/carpeta
pbremote-cli conexion.json compilar Pruebas_1 PrimeraPrueba.pb c check
pbremote-cli conexion.json probar Pruebas_1 PrimeraPrueba.pb c gui
pbremote-cli conexion.json exportar-sh Pruebas_1 PrimeraPrueba.pb programa.sh gui
pbremote-cli conexion.json exportar-so Pruebas_1 Biblioteca.pb biblioteca.so
pbremote-cli conexion.json zona
pbremote-cli conexion.json zona-descargar paquete.tar.gz copia.tar.gz
```

`rpc` permite utilizar el protocolo ya validado por el servidor; no concede una consola SSH general ni comandos administrativos arbitrarios.

## Recuperacion privada

```sh
/opt/pbremote/bin/crear_recuperacion /root/Recuperar_RemoteStudio_2026-12-04.sh
sh /root/Recuperar_RemoteStudio_2026-12-04.sh --verificar
```

La recuperacion contiene SDK licenciado, proyectos e identidades privadas. Guardarla fuera del VPS y de GitHub. `--verificar` acredita integridad, no restauracion funcional.

El envoltorio admite `--extraer /ruta/nueva`, `--restaurar` y `--restaurar-con-red-y-ssh`. La opcion de red puede cambiar el acceso y debe utilizarse unicamente con acceso de recuperacion al VPS. Por defecto conserva la red del destino. La restauracion exige destinos e identidades libres. Un fallo despues de crear cuentas o extraer puede dejar una restauracion parcial; no hay reversion transaccional completa.
