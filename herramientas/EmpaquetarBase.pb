EnableExplicit
UseSHA2Fingerprint()
XIncludeFile "../comun/linux/Manifiesto.pbi"
OpenConsole()
Define origen.s=ProgramParameter(0),destino.s=ProgramParameter(1),temporal.s,plantilla.s,archivo.i,entradaArchivo.i,*buf=AllocateMemory(1048576),n.i,tam.q,pos.q
If CountProgramParameters()<>2 Or tipo(origen)<>-1 Or tipo(destino)<>-2 Or Not *buf
  PrintN("Uso: empaquetar_base /carpeta/salida/linux /ruta/instalar-pbremote.sh"): End 1
EndIf
If Not ValidarManifiestoAdmin(origen): PrintN("Paquete rechazado: "+diagnostico): End 1: EndIf
temporal=destino+".datos.tmp"
If tipo(temporal)<>-2: PrintN("Existe un temporal anterior; se conserva."): End 1: EndIf
Ejecutar("/usr/bin/tar","-czf "+Comillas(temporal)+" -C "+Comillas(origen)+" .",180000)
If codigoComando: PrintN(diagnostico): End 1: EndIf
; El .sh solo extrae y arranca el instalador PB. Todo el despliegue reside en el binario.
plantilla=~"#!/bin/sh\nset -eu\numask 077\n"+
  ~"base=${PBREMOTE_TMPDIR:-$HOME}\n"+
  ~"etapa=$(mktemp -d \"$base/.pbremote-instalar.XXXXXX\")\n"+
  ~"trap 'rm -rf -- \"$etapa\"' EXIT\n"+
  ~"trap 'exit 129' HUP\ntrap 'exit 130' INT\ntrap 'exit 143' TERM\n"+
  ~"linea=$(awk '/^__PBREMOTE_DATOS__$/ {print NR+1; exit}' \"$0\")\n"+
  ~"tail -n +\"$linea\" \"$0\" > \"$etapa/datos.tar.gz\"\n"+
  ~"printf '%s  %s\\n' '"+LCase(FileFingerprint(temporal,#PB_Cipher_SHA2,256))+~"' \"$etapa/datos.tar.gz\" | sha256sum -c -\n"+
  ~"mkdir \"$etapa/paquete\"\ntar -xzf \"$etapa/datos.tar.gz\" -C \"$etapa/paquete\"\n"+
  ~"\"$etapa/paquete/bin/instalar_base\" \"$@\"\nexit $?\n__PBREMOTE_DATOS__\n"
archivo=CreateFile(#PB_Any,destino)
entradaArchivo=ReadFile(#PB_Any,temporal)
If Not archivo Or Not entradaArchivo: PrintN("No se pudo crear el paquete"): End 1: EndIf
WriteString(archivo,plantilla,#PB_UTF8)
tam=Lof(entradaArchivo)
While pos<tam
  n=ReadData(entradaArchivo,*buf,1048576)
  If n<=0 Or WriteData(archivo,*buf,n)<>n: CloseFile(archivo): DeleteFile(destino): End 1: EndIf
  pos+n
Wend
CloseFile(entradaArchivo): CloseFile(archivo): FreeMemory(*buf): DeleteFile(temporal)
PosPermisos(destino,448)
PrintN("Instalador autocontenido generado: "+destino)
