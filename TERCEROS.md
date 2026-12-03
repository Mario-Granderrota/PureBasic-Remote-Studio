# Componentes de terceros

La licencia MIT del repositorio se aplica al codigo propio de Remote Studio. No cambia las licencias de los datos y componentes de terceros.

`nucleo2_sdk/datos/pkgconfig` contiene descriptores de desarrollo de paquetes Debian 12. `nucleo2_sdk/datos/licencias` conserva sus avisos y licencias originales. `enlaces.tsv` describe enlaces locales que el instalador genera hacia bibliotecas del sistema; el repositorio no contiene esas bibliotecas.

PureBasic es un producto de Fantaisie Software. Este repositorio no contiene el SDK comercial, credenciales de su descarga ni una licencia para utilizarlo. El administrador aporta una carpeta extraida del paquete oficial al instalar el SDK. Los terminos del fabricante se encuentran en https://www.purebasic.com/documentation/mainguide/avertis.html .

OpenSSH, systemd, bubblewrap, GCC, Xvfb y las bibliotecas graficas se instalan desde los repositorios del sistema y conservan sus licencias. No se modifican sus ejecutables. Usar esas herramientas del sistema no añade codigo propio en otros lenguajes al proyecto.
