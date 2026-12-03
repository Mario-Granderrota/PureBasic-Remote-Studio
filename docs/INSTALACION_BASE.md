# Nucleo 1: base minima del VPS

Estado de esta integracion: compilada, pendiente de validacion completa en Debian 12 amd64 limpio. El instalador conserva una instalacion existente y rechaza sustituirla.

## Antes de aplicar

- Dispones de acceso administrativo al VPS por SSH.
- Tienes una clave Ed25519 en Windows. Solo se sube su archivo .pub. La clave privada permanece en Windows.
- Conoces la IPv4 de origen del cliente tal como la ve el VPS. Si usas WireGuard, es su IP dentro de la VPN y la VPN debe estar funcionando antes.
- Has construido el paquete Linux siguiendo CONSTRUCCION.md.

El instalador no crea una VPN, abre puertos ni cambia las reglas del firewall o la configuracion general de sshd. Esto permite conservar el acceso administrativo que ya se usa para instalarlo.

## Inspeccionar y aplicar

Sube el .sh y la clave publica al VPS. Por ejemplo, con IP del cliente 10.8.0.2:

```sh
sh ./instalar-pbremote.sh --cliente 10.8.0.2 --clave-publica /root/id_ed25519.pub
```

Sin `--aplicar`, se comprueban parametros, plataforma, destinos y cuentas, y se muestra el plan. Para instalar:

```sh
sh ./instalar-pbremote.sh --cliente 10.8.0.2 --clave-publica /root/id_ed25519.pub --aplicar
```

Equivalente usando una distribucion Linux extraida:

```sh
./bin/instalar_base --cliente 10.8.0.2 --clave-publica /root/id_ed25519.pub --aplicar
```

La instalacion crea `pbremote` para el acceso restringido por SSH y `pbbuild` para trabajos. La clave autorizada exige la IP configurada, impide reenvios y obliga a ejecutar el puente nativo. Este solo admite el comando de protocolo `pbremote-v0`; no concede una consola remota general.

Se instalan los sockets RPC y de lectura de la zona. Antes de confirmar se exige el diagnostico local de gestor, zona y aislamiento. Este diagnostico no sustituye la autenticacion desde Windows; la politica SSH existente debe admitir pbremote. La compilacion aun no esta disponible porque el SDK pertenece al nucleo 2. El cliente debe mostrar la base accesible y el SDK ausente.

## Conectar desde Windows

En Remote Studio selecciona la IP y el puerto SSH del VPS, la clave privada correspondiente al .pub instalado y el archivo known_hosts de una conexion SSH ya verificada con ese servidor. Conserva la comprobacion estricta de clave del host.

Si necesitas crear una clave, usa OpenSSH de Windows (`ssh-keygen -t ed25519`). Si tiene frase de paso, cargala en el agente SSH de Windows: el transporte del cliente es no interactivo. La clave privada y known_hosts no deben guardarse en el repositorio.

Primera prueba: conectar, consultar la zona, crear un proyecto y subir un texto. No deberia ser necesario instalar el compilador para esas operaciones.

## Fallos

El instalador intenta retirar las unidades, cuentas y archivos que acaba de crear si falla una fase. Los paquetes Debian instalados permanecen. La retirada no es una transaccion frente a un corte electrico o SIGKILL: revisar el estado de una instalacion interrumpida forma parte de la validacion pendiente y no se sustituye una instalacion parcial automaticamente.
