; Verifica el PNG RGB sin filtros emitido por nuestro agente, no un PNG arbitrario.
ImportC "-l:libz.so.1"
  DescomprimirPantalla.l(*destino,*tamDestino,*origen,tam.i) As "uncompress"
EndImport
Procedure.i EnteroPNG(*p)
  ProcedureReturn (PeekA(*p)&255)*16777216+(PeekA(*p+1)&255)*65536+(PeekA(*p+2)&255)*256+(PeekA(*p+3)&255)
EndProcedure
Procedure.i MarcadorPantalla(*png,tam.i)
  Protected comprimido.i,tamRGB.i=1440600,*rgb,i.i,y.i,azules.i,ok.i
  If Not *png Or tam<57: ProcedureReturn 0: EndIf
  If PeekQ(*png)<>$0A1A0A0D474E5089 Or EnteroPNG(*png+8)<>13 Or PeekS(*png+12,4,#PB_Ascii)<>"IHDR": ProcedureReturn 0: EndIf
  If EnteroPNG(*png+16)<>800 Or EnteroPNG(*png+20)<>600 Or PeekA(*png+24)<>8 Or PeekA(*png+25)<>2 Or PeekA(*png+26) Or PeekA(*png+27) Or PeekA(*png+28): ProcedureReturn 0: EndIf
  comprimido=EnteroPNG(*png+33)
  If comprimido<1 Or comprimido<>tam-57 Or PeekS(*png+37,4,#PB_Ascii)<>"IDAT" Or EnteroPNG(*png+45+comprimido)<>0 Or PeekS(*png+49+comprimido,4,#PB_Ascii)<>"IEND": ProcedureReturn 0: EndIf
  *rgb=AllocateMemory(tamRGB): If Not *rgb: ProcedureReturn 0: EndIf
  If DescomprimirPantalla(*rgb,@tamRGB,*png+41,comprimido)=0 And tamRGB=1440600
    ok=1
    For y=0 To 599
      If PeekA(*rgb+y*2401): ok=0: Break: EndIf
      For i=y*2401+1 To y*2401+2398 Step 3
        If PeekA(*rgb+i)=20 And PeekA(*rgb+i+1)=65 And PeekA(*rgb+i+2)=125: azules+1: EndIf
      Next
    Next
    ok=Bool(ok And azules>=5000)
  EndIf
  FreeMemory(*rgb): ProcedureReturn ok
EndProcedure
