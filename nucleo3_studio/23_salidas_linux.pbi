; Generacion de salidas Linux desde un binario verificado. Todo el generador es PureBasic.
DeclareModule SalidasLinux
  Enumeration
    #Binario=0: #Pareja: #Integrado
  EndEnumeration
  Declare.i ELF(ruta.s)
  Declare.s ComillaPOSIX(texto.s)
  Declare.i CrearLanzador(binario.s,destino.s)
  Declare.i CrearIntegrado(binario.s,destino.s)
EndDeclareModule
Module SalidasLinux
Procedure.i ELF(ruta.s)
  Protected f.i=ReadFile(#PB_Any,ruta),Dim cabecera.a(63),ok.i
  If Not f: ProcedureReturn #False: EndIf
  If ReadData(f,@cabecera(),64)=64
    ok=Bool(PeekL(@cabecera())=$464C457F And cabecera(4)=2 And cabecera(5)=1 And PeekU(@cabecera()+18)=62 And (PeekU(@cabecera()+16)=2 Or PeekU(@cabecera()+16)=3))
  EndIf
  CloseFile(f): ProcedureReturn ok
EndProcedure
Procedure.s ComillaPOSIX(texto.s)
  ProcedureReturn Chr(39)+ReplaceString(texto,Chr(39),Chr(39)+Chr(34)+Chr(39)+Chr(34)+Chr(39))+Chr(39)
EndProcedure
Procedure.s CabeceraLanzador()
  ProcedureReturn "#!/bin/sh"+Chr(10)+"set -eu"+Chr(10)+"umask 077"+Chr(10)
EndProcedure
Procedure.s ComprobarHuella(huella.s)
  ProcedureReturn ~"comprobacion=$(sha256sum -- \"$programa\")"+Chr(10)+~"comprobacion=${comprobacion%% *}"+Chr(10)+~"[ \"$comprobacion\" = "+ComillaPOSIX(huella)+~" ] || { printf '%s\\n' 'El ejecutable no supera la comprobacion SHA-256.' >&2; exit 126; }"+Chr(10)
EndProcedure
Procedure.s NuevoTemporal(destino.s)
  Protected ruta.s=destino+".pbremote-"+Str(Random(2147483647))+".tmp"
  If FileSize(destino)<>-1 Or FileSize(ruta)<>-1: ProcedureReturn "": EndIf
  ProcedureReturn ruta
EndProcedure
Procedure.i Publicar(temporal.s,destino.s)
  If Archivos::PublicarDescarga(temporal,destino): ProcedureReturn #True: EndIf
  DeleteFile(temporal): ProcedureReturn #False
EndProcedure
Procedure.i CrearLanzador(binario.s,destino.s)
  Protected f.i,temporal.s,contenido.s,nombre.s=GetFilePart(binario),huella.s
  If Not ELF(binario) Or nombre="" Or FindString(nombre,Chr(10)) Or FindString(nombre,Chr(13)): ProcedureReturn #False: EndIf
  huella=LCase(FileFingerprint(binario,#PB_Cipher_SHA2,256))
  contenido=CabeceraLanzador()+~"directorio=$(CDPATH= cd -- \"$(dirname -- \"$0\")\" && pwd)"+Chr(10)
  contenido+~"programa=\"$directorio\"/"+ComillaPOSIX(nombre)+Chr(10)
  contenido+~"[ -f \"$programa\" ] || { printf '%s\\n' 'Falta el ejecutable que acompana a este lanzador.' >&2; exit 127; }"+Chr(10)
  contenido+ComprobarHuella(huella)+~"[ -x \"$programa\" ] || chmod u+x -- \"$programa\""+Chr(10)
  contenido+~"cd -- \"$directorio\""+Chr(10)+~"exec \"$programa\" \"$@\""+Chr(10)
  temporal=NuevoTemporal(destino): If temporal="": ProcedureReturn #False: EndIf
  f=CreateFile(#PB_Any,temporal): If Not f: ProcedureReturn #False: EndIf
  WriteString(f,contenido,#PB_UTF8): CloseFile(f)
  If FileSize(temporal)<>StringByteLength(contenido,#PB_UTF8): DeleteFile(temporal): ProcedureReturn #False: EndIf
  ProcedureReturn Publicar(temporal,destino)
EndProcedure
Procedure.i CrearIntegrado(binario.s,destino.s)
  Protected f.i,g.i,tam.q,*datos,codificado.s,huella.s,marca.s,temporal.s,cabecera.s,pie.s,i.i,esperado.q
  If Not ELF(binario): ProcedureReturn #False: EndIf
  tam=FileSize(binario): If tam<64 Or tam>Modelo::#MaxArchivo: ProcedureReturn #False: EndIf
  *datos=AllocateMemory(tam): If Not *datos: ProcedureReturn #False: EndIf
  g=ReadFile(#PB_Any,binario)
  If Not g: FreeMemory(*datos): ProcedureReturn #False: EndIf
  i=ReadData(g,*datos,tam): CloseFile(g)
  If i<>tam: FreeMemory(*datos): ProcedureReturn #False: EndIf
  huella=LCase(Fingerprint(*datos,tam,#PB_Cipher_SHA2,256)): codificado=Base64Encoder(*datos,tam): FreeMemory(*datos)
  marca="PBREMOTE_BINARIO_"+Left(huella,24)
  cabecera=CabeceraLanzador()+~"directorio=$(CDPATH= cd -- \"$(dirname -- \"$0\")\" && pwd)"+Chr(10)
  cabecera+~"temporal=$(mktemp -d \"${TMPDIR:-/tmp}/pbprograma.XXXXXXXX\")"+Chr(10)
  cabecera+~"trap 'rm -rf -- \"$temporal\"' 0"+Chr(10)+"trap 'exit 129' HUP"+Chr(10)+"trap 'exit 130' INT"+Chr(10)+"trap 'exit 143' TERM"+Chr(10)
  cabecera+~"programa=\"$temporal/programa\""+Chr(10)+~"base64 -d > \"$programa\" <<'"+marca+"'"+Chr(10)
  pie=marca+Chr(10)+ComprobarHuella(huella)+~"chmod u+x -- \"$programa\""+Chr(10)+~"cd -- \"$directorio\""+Chr(10)
  pie+~"if \"$programa\" \"$@\"; then codigo=0; else codigo=$?; fi"+Chr(10)+~"exit \"$codigo\""+Chr(10)
  temporal=NuevoTemporal(destino): If temporal="": ProcedureReturn #False: EndIf
  f=CreateFile(#PB_Any,temporal): If Not f: ProcedureReturn #False: EndIf
  WriteString(f,cabecera,#PB_UTF8): esperado=StringByteLength(cabecera,#PB_UTF8)
  For i=1 To Len(codificado) Step 76
    WriteString(f,Mid(codificado,i,76)+Chr(10),#PB_UTF8): esperado+Len(Mid(codificado,i,76))+1
  Next
  WriteString(f,pie,#PB_UTF8): esperado+StringByteLength(pie,#PB_UTF8): CloseFile(f)
  If FileSize(temporal)<>esperado: DeleteFile(temporal): ProcedureReturn #False: EndIf
  ProcedureReturn Publicar(temporal,destino)
EndProcedure
EndModule
