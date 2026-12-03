EnableExplicit
XIncludeFile "../comun/linux/VerificarPantalla.pbi"
ImportC "-l:libz.so.1"
  ComprimirPrueba.l(*destino,*tamDestino,*origen,tam.i,nivel.l) As "compress2"
EndImport
Procedure BEPrueba(*p,valor.i)
  PokeA(*p,(valor>>24)&255): PokeA(*p+1,(valor>>16)&255): PokeA(*p+2,(valor>>8)&255): PokeA(*p+3,valor&255)
EndProcedure
Procedure.i PantallaPrueba(azul.i,filtro.i)
  Protected *rgb=AllocateMemory(1440600),*png=AllocateMemory(1500000),capacidad.i=1499900,y.i,x.i,resultado.i
  If Not *rgb Or Not *png: End 1: EndIf
  For y=0 To 599
    PokeA(*rgb+y*2401,filtro)
    If azul
      For x=0 To 799
        PokeA(*rgb+y*2401+1+x*3,20): PokeA(*rgb+y*2401+2+x*3,65): PokeA(*rgb+y*2401+3+x*3,125)
      Next
    EndIf
  Next
  PokeQ(*png,$0A1A0A0D474E5089): BEPrueba(*png+8,13): PokeS(*png+12,"IHDR",4,#PB_Ascii|#PB_String_NoZero)
  BEPrueba(*png+16,800): BEPrueba(*png+20,600): PokeA(*png+24,8): PokeA(*png+25,2)
  If ComprimirPrueba(*png+41,@capacidad,*rgb,1440600,3): End 1: EndIf
  BEPrueba(*png+33,capacidad): PokeS(*png+37,"IDAT",4,#PB_Ascii|#PB_String_NoZero): PokeS(*png+49+capacidad,"IEND",4,#PB_Ascii|#PB_String_NoZero)
  resultado=MarcadorPantalla(*png,capacidad+57)
  If MarcadorPantalla(*png,capacidad+56): End 1: EndIf
  FreeMemory(*png): FreeMemory(*rgb): ProcedureReturn resultado
EndProcedure
OpenConsole()
If Not PantallaPrueba(1,0) Or PantallaPrueba(0,0) Or PantallaPrueba(1,1) Or MarcadorPantalla(0,0): End 1: EndIf
PrintN("CORRECTO: pantalla de prueba visible aceptada; captura negra, truncada y formato incompatible rechazados.")
