Structure EntradaDisco
  ruta.s
  tam.q
EndStructure
Global NewList inventario.EntradaDisco()
Global bytesInventario.q
Global manifiestoCanonico.s
; Contrato N02: rutas relativas portables, sin enlaces ni colisiones.
Procedure.i Nombre(n.s)
  Protected i,c,base.s
  If Len(n)<1 Or Len(n)>80 Or Left(n,1)=" " Or n="." Or n=".." Or Right(n,1)="." Or Right(n,1)=" ": ProcedureReturn 0: EndIf
  For i=1 To Len(n)
    c=Asc(Mid(n,i,1))
    If c<32 Or c=127 Or FindString(Chr(34)+"<>|:*?/"+Chr(92),Chr(c)): ProcedureReturn 0: EndIf
  Next
  base=UCase(RTrim(StringField(n,1,".")," "))
  If FindString("|CON|PRN|AUX|NUL|COM1|COM2|COM3|COM4|COM5|COM6|COM7|COM8|COM9|LPT1|LPT2|LPT3|LPT4|LPT5|LPT6|LPT7|LPT8|LPT9|","|"+base+"|"): ProcedureReturn 0: EndIf
  ProcedureReturn 1
EndProcedure
Procedure.i RutaValida(ruta.s)
  Protected i,n=CountString(ruta,"/")+1
  If Len(ruta)>512 Or n>12: ProcedureReturn 0: EndIf
  For i=1 To n
    If Not Nombre(StringField(ruta,i,"/")): ProcedureReturn 0: EndIf
  Next
  ProcedureReturn 1
EndProcedure
Procedure.i HuellaValida(h.s)
  Protected i
  If Len(h)<>64: ProcedureReturn 0: EndIf
  For i=1 To 64
    If Not FindString("0123456789abcdef",Mid(h,i,1)): ProcedureReturn 0: EndIf
  Next
  ProcedureReturn 1
EndProcedure
Procedure.i Segura(base.s,ruta.s,crear.i=0)
  Protected i,n=CountString(ruta,"/")+1,parte.s,d.i,vecino.s,t.q
  If Not RutaValida(ruta): ProcedureReturn Fallo("Ruta no valida"): EndIf
  For i=1 To n
    parte=StringField(ruta,i,"/")
    t=tipo(base)
    If t=-1
      d=ExamineDirectory(#PB_Any,base,"*")
      If Not d: ProcedureReturn Fallo("Directorio inaccesible"): EndIf
      While NextDirectoryEntry(d)
        vecino=DirectoryEntryName(d)
        If LCase(vecino)=LCase(parte) And vecino<>parte: FinishDirectory(d): ProcedureReturn Fallo("Colision de nombres"): EndIf
      Wend
      FinishDirectory(d)
    ElseIf t<>-2
      ProcedureReturn Fallo("Directorio inseguro")
    EndIf
    base+"/"+parte: t=tipo(base)
    If t=-3: ProcedureReturn Fallo("Elemento inseguro"): EndIf
    If i<n
      If t=-2 And crear
        If Not CreateDirectory(base): ProcedureReturn Fallo("No se pudo crear directorio"): EndIf
      ElseIf t<>-1 And t<>-2
        ProcedureReturn Fallo("Componente no es directorio")
      EndIf
    EndIf
  Next
  ProcedureReturn 1
EndProcedure
Procedure.i Recorrer(base.s,rel.s,prof.i)
  Protected d.i,n.s,r.s,t.q
  NewMap vistos.i()
  If prof>14 Or tipo(base+rel)<>-1: ProcedureReturn Fallo("Arbol inseguro"): EndIf
  d=ExamineDirectory(#PB_Any,base+rel,"*")
  If Not d: ProcedureReturn Fallo("Inventario inaccesible"): EndIf
  While NextDirectoryEntry(d)
    n=DirectoryEntryName(d)
    If n="." Or n="..": Continue: EndIf
    r=rel+n: t=tipo(base+r)
    If Not Nombre(n) Or FindMapElement(vistos(),LCase(n)) Or t< -1 Or t>#MaxArchivo Or Len(r)>600
      FinishDirectory(d): ProcedureReturn Fallo("Inventario inseguro")
    EndIf
    vistos(LCase(n))=1
    AddElement(inventario()): inventario()\ruta=r: inventario()\tam=t
    If t>=0: bytesInventario+t: EndIf
    If ListSize(inventario())>1024 Or bytesInventario>128*1024*1024
      FinishDirectory(d): ProcedureReturn Fallo("Cuota agotada")
    EndIf
    If t=-1 And Not Recorrer(base,r+"/",prof+1): FinishDirectory(d): ProcedureReturn 0: EndIf
  Wend
  FinishDirectory(d): ProcedureReturn 1
EndProcedure
Procedure.i Inventariar(base.s)
  ClearList(inventario()): bytesInventario=0
  If Not Recorrer(base,"",0): ProcedureReturn 0: EndIf
  SortStructuredList(inventario(),#PB_Sort_Ascending,OffsetOf(EntradaDisco\ruta),#PB_String)
  ProcedureReturn 1
EndProcedure
Procedure.i Cuota(delta.q,entradas.i)
  If Not Inventariar(#Raiz): ProcedureReturn 0: EndIf
  If bytesInventario+delta>128*1024*1024 Or ListSize(inventario())+entradas>1024 Or libre(#Raiz)<#Reserva+delta
    ProcedureReturn Fallo("Cuota o reserva de disco insuficiente")
  EndIf
  ProcedureReturn 1
EndProcedure
Procedure.i Listar(base.s,soloCarpetas.i=0)
  Protected arr,e
  arr=SetJSONArray(AddJSONMember(salida,"entradas"))
  If tipo(base)=-2: ProcedureReturn 1: EndIf
  If Not Inventariar(base+"/"): ProcedureReturn 0: EndIf
  ForEach inventario()
    If soloCarpetas And (inventario()\tam<>-1 Or FindString(inventario()\ruta,"/")): Continue: EndIf
    e=SetJSONObject(AddJSONElement(arr))
    SetJSONString(AddJSONMember(e,"ruta"),inventario()\ruta)
    If inventario()\tam=-1
      SetJSONString(AddJSONMember(e,"tipo"),"carpeta"): SetJSONInteger(AddJSONMember(e,"tam"),0)
    Else
      SetJSONString(AddJSONMember(e,"tipo"),"archivo"): SetJSONInteger(AddJSONMember(e,"tam"),inventario()\tam)
    EndIf
  Next
  ProcedureReturn 1
EndProcedure
Procedure.s Hash(ruta.s)
  If tipo(ruta)<0 Or tipo(ruta)>#MaxArchivo: ProcedureReturn "": EndIf
  ProcedureReturn LCase(FileFingerprint(ruta,#PB_Cipher_SHA2,256))
EndProcedure
Procedure.i Manifiesto(base.s,obj.i)
  Protected h.s,comilla.s=Chr(34),separador.s
  manifiestoCanonico="{"
  If Not Inventariar(base+"/"): ProcedureReturn 0: EndIf
  ForEach inventario()
    If inventario()\tam>=0
      h=Hash(base+"/"+inventario()\ruta)
      If Not HuellaValida(h): ProcedureReturn Fallo("No se pudo calcular huella"): EndIf
      SetJSONString(AddJSONMember(obj,inventario()\ruta),h)
      manifiestoCanonico+separador+comilla+inventario()\ruta+comilla+":"+comilla+h+comilla
      separador=","
    EndIf
  Next
  manifiestoCanonico+"}"
  ProcedureReturn 1
EndProcedure
Procedure.i Leer(ruta.s,*tam.Integer)
  Protected f,t.q,*p
  t=tipo(ruta)
  If t<0 Or t>#MaxArchivo: ProcedureReturn 0: EndIf
  *p=AllocateMemory(t+1): If Not *p: ProcedureReturn 0: EndIf
  f=ReadFile(#PB_Any,ruta)
  If Not f: FreeMemory(*p): ProcedureReturn 0: EndIf
  If ReadData(f,*p,t)<>t Or Lof(f)<>t: CloseFile(f): FreeMemory(*p): ProcedureReturn 0: EndIf
  CloseFile(f): *tam\i=t: ProcedureReturn *p
EndProcedure
