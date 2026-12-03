EnableExplicit
#SondaAgente=1
XIncludeFile "GraficoAgente.pb"
ImportC "-l:libX11.so.6"
  XInicializarImagen.l(*imagen) As "XInitImage"
  XEscribirPixel.l(*imagen,x.l,y.l,pixel.i) As "XPutPixel"
  XLeerPixel.i(*imagen,x.l,y.l) As "XGetPixel"
EndImport
ImportC "-l:libz.so.1"
  ZDescomprimirCaptura.l(*destino,*tamDestino,*origen,tam.i) As "uncompress"
EndImport
Procedure.i EnteroPNG(*p)
  ProcedureReturn (PeekA(*p)&255)*16777216+(PeekA(*p+1)&255)*65536+(PeekA(*p+2)&255)*256+(PeekA(*p+3)&255)
EndProcedure
OpenConsole()
Define *objeto=AllocateMemory(136),*pixeles=AllocateMemory(800*600*4),*png,tam.i,descomprimidos.i=(800*3+1)*600,*raw=AllocateMemory(descomprimidos),comprimidos.i,ultimo.i
If Not *objeto Or Not *pixeles Or Not *raw: End 1: EndIf
; Construir memoria segun Xlib.h de Debian amd64, independiente del registro PB.
PokeL(*objeto,800): PokeL(*objeto+4,600): PokeL(*objeto+12,2): PokeI(*objeto+16,*pixeles)
PokeL(*objeto+24,0): PokeL(*objeto+28,32): PokeL(*objeto+32,0): PokeL(*objeto+36,32)
PokeL(*objeto+40,24): PokeL(*objeto+44,3200): PokeL(*objeto+48,32)
PokeI(*objeto+56,$FF0000): PokeI(*objeto+64,$FF00): PokeI(*objeto+72,$FF)
If XInicializarImagen(*objeto)=0: PrintN("FALLO: XInitImage real"): End 1: EndIf
XEscribirPixel(*objeto,0,0,$F04020): XEscribirPixel(*objeto,799,599,$1234AB)
If XLeerPixel(*objeto,0,0)<>$F04020 Or XLeerPixel(*objeto,799,599)<>$1234AB: PrintN("FALLO: interoperabilidad real con Xlib"): End 1: EndIf
*png=CodificarPNG(*objeto,@tam)
If Not *png: PrintN("FALLO: captura desde memoria C real; "+errorCaptura): End 1: EndIf
If tam<50 Or EnteroPNG(*png+16)<>800 Or EnteroPNG(*png+20)<>600: PrintN("FALLO: cabecera PNG"): End 1: EndIf
comprimidos=EnteroPNG(*png+33)
If ZDescomprimirCaptura(*raw,@descomprimidos,*png+41,comprimidos)<>0 Or descomprimidos<>(800*3+1)*600: PrintN("FALLO: descompresion PNG real"): End 1: EndIf
ultimo=599*(800*3+1)+1+799*3
If (PeekA(*raw+1)&255)<>$F0 Or (PeekA(*raw+2)&255)<>$40 Or (PeekA(*raw+3)&255)<>$20 Or (PeekA(*raw+ultimo)&255)<>$12 Or (PeekA(*raw+ultimo+1)&255)<>$34 Or (PeekA(*raw+ultimo+2)&255)<>$AB
  PrintN("FALLO: colores de pixeles no coinciden"): End 1
EndIf
If SizeOf(ImagenX)<>136 Or OffsetOf(ImagenX\mascaraRoja)<>56 Or OffsetOf(ImagenX\mascaraVerde)<>64 Or OffsetOf(ImagenX\mascaraAzul)<>72
  PrintN("FALLO: alineacion C de XImage"): End 1
EndIf
FreeMemory(*png): FreeMemory(*raw): FreeMemory(*pixeles): FreeMemory(*objeto)
PrintN("CORRECTO: ABI XImage x64, Xlib real y PNG 800x600 con colores exactos.")
PrintN("Esta comprobacion no requiere un servidor X; la captura real se prueba al instalar.")
