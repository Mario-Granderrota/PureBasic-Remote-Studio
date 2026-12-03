XIncludeFile "Administracion.pbi"
Global errorManifiesto.s
Procedure.s ManifiestoArbol(raiz.s,carpeta.s)
  Protected d.i=ExamineDirectory(#PB_Any,carpeta,"*"),nombre.s,ruta.s,texto.s,huella.s,clase.q
  If Not d: errorManifiesto="No se pudo examinar "+carpeta: ProcedureReturn "": EndIf
  While NextDirectoryEntry(d)
    nombre=DirectoryEntryName(d): If nombre="." Or nombre="..": Continue: EndIf
    ruta=carpeta+"/"+nombre
    If ruta=raiz+"/ARCHIVOS.sha256": Continue: EndIf
    If FindString(nombre,Chr(10)) Or FindString(nombre,Chr(13)) Or FindString(nombre,Chr(92)): errorManifiesto="Nombre no admitido en el paquete": Break: EndIf
    clase=tipo(ruta)
    If clase=-1
      texto+ManifiestoArbol(raiz,ruta)
    ElseIf clase>=0
      huella=LCase(FileFingerprint(ruta,#PB_Cipher_SHA2,256))
      If Len(huella)<>64: errorManifiesto="No se pudo leer "+ruta: Break: EndIf
      texto+huella+"  "+Mid(ruta,Len(raiz)+2)+Chr(10)
    Else: errorManifiesto="Enlace o archivo especial no admitido: "+ruta
    EndIf
    If errorManifiesto<>"": Break: EndIf
  Wend
  FinishDirectory(d): ProcedureReturn texto
EndProcedure
Procedure.i ValidarManifiestoAdmin(raiz.s)
  Protected texto.s=LeerTexto(raiz+"/ARCHIVOS.sha256"),actual.s,linea.s,ruta.s,i.i,k.i,huella.s
  Protected NewMap esperadas.s()
  If texto="" Or Right(texto,1)<>Chr(10): diagnostico="Manifiesto ausente o incompleto": ProcedureReturn 0: EndIf
  For i=1 To CountString(texto,Chr(10))
    linea=StringField(texto,i,Chr(10)): huella=Left(linea,64): ruta=Mid(linea,67)
    If Len(huella)<>64 Or Mid(linea,65,2)<>"  " Or ruta="" Or FindMapElement(esperadas(),ruta): diagnostico="Registro de manifiesto no valido o duplicado": ProcedureReturn 0: EndIf
    For k=1 To 64
      If Not FindString("0123456789abcdef",Mid(huella,k,1)): diagnostico="Huella no valida": ProcedureReturn 0: EndIf
    Next
    AddMapElement(esperadas(),ruta): esperadas()=huella
  Next
  errorManifiesto="": actual=ManifiestoArbol(raiz,raiz)
  If errorManifiesto<>"" Or CountString(actual,Chr(10))<>MapSize(esperadas()): diagnostico="Conjunto de archivos distinto del manifiesto. "+errorManifiesto: ProcedureReturn 0: EndIf
  For i=1 To CountString(actual,Chr(10))
    linea=StringField(actual,i,Chr(10)): ruta=Mid(linea,67)
    If Not FindMapElement(esperadas(),ruta) Or esperadas()<>Left(linea,64): diagnostico="Archivo ausente o modificado: "+ruta: ProcedureReturn 0: EndIf
  Next
  ProcedureReturn 1
EndProcedure
