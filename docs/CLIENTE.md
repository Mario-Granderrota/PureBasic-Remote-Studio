# Nucleo 3: PureBasic Remote Studio

Fuentes completos en `nucleo3_studio`. El constructor Windows esta en esa misma carpeta; se ejecuta con PureBasic 6.41 Windows x64. No se necesita un SDK Linux en el equipo Windows para usar la aplicacion, pero el VPS necesita el suyo para compilar programas Linux.

## Forma de trabajo

Mantén el IDE de PureBasic en Windows para editar y crear los ejecutables Windows. Utiliza Remote Studio para transferir el proyecto y solicitar la compilación y las pruebas Linux en el VPS. No hace falta WSL ni instalar el SDK Linux en Windows. Las adaptaciones de código y dependencias entre plataformas siguen correspondiendo al proyecto.

La carga de compilación y ejecución Linux pasa al servidor; la interfaz, las transferencias y la visualización siguen usando recursos locales. El cliente es un complemento del IDE, y sus ventajas para equipos modestos deben distinguirse de un rendimiento mínimo todavía no medido. Consulta el [escenario de uso](PROPOSITO.md).

## Acciones independientes

| Accion | Resultado |
| --- | --- |
| Comprobar sintaxis | Revisa el codigo sin ejecutar |
| Compilar y enlazar | Produce un artefacto en el VPS sin ejecutar |
| Probar en Linux | Compila temporalmente y abre consola o visor |
| Crear salida | Guarda un unico .sh con ejecutable integrado, una .so u otros formatos avanzados |

Un retorno 0 del compilador no se muestra como prueba funcional de ejecucion. La ventana de resultado distingue compilacion, apertura, proceso activo y terminacion.

## Archivos

En proyectos: subir archivos y arboles, editar textos, renombrar y eliminar con comprobacion de revision. La zona completa del VPS es una vista de solo lectura y descarga; aun no permite borrar paquetes desde esa ventana.

La zona muestra tamaños, modificacion y creacion en el VPS cuando el sistema de archivos ofrece ese dato. La hora local de Windows es el valor predeterminado; se puede consultar UTC. La fecha de nacimiento de la copia en el servidor no acredita su creacion original en otro equipo.

La ordenacion afecta a la pagina visible. La navegacion usa paginas de hasta 256 elementos; no se anuncia una ordenacion global de todas las paginas.

## Salidas

El .sh integrado de un programa contiene su ELF, verifica su huella y ejecuta una copia privada temporal. No instala dependencias ni integra automaticamente los recursos externos. Una .so debe proceder de codigo apropiado de biblioteca, por ejemplo ProcedureDLL; no se ejecuta por si sola.

El .sh de un programa, el instalador base del VPS y la recuperacion privada del sistema son tres productos distintos.
