; Presentación nativa: no forma parte del núcleo CLI ni realiza operaciones de red.
DeclareModule PanelEstado
  Structure Contexto
    conexion.i ; 0: sin consultar, 1: respuesta válida, -1: fallo
    aislamiento.i ; 0: desconocido, 1: operativo, -1: no operativo
    c.i
    asm.i
    disco.q ; -1: desconocido
  EndStructure
  Declare Restablecer(*p.Contexto)
  Declare.s Resumen(*p.Contexto)
  Declare Dibujar(gadget.i,*p.Contexto,fuente.i)
EndDeclareModule
Module PanelEstado
Procedure Restablecer(*p.Contexto)
  ClearStructure(*p,Contexto) : *p\disco=-1
EndProcedure
Procedure.s Estado(valor.i)
  Select valor
    Case 1 : ProcedureReturn "Disponible"
    Case -1 : ProcedureReturn "No disponible"
  EndSelect
  ProcedureReturn "Sin consultar"
EndProcedure
Procedure.s Disco(bytes.q)
  If bytes<0 : ProcedureReturn "Sin consultar" : EndIf
  If bytes<1073741824 : ProcedureReturn StrD(bytes/1048576.0,0)+" MiB" : EndIf
  ProcedureReturn StrD(bytes/1073741824.0,1)+" GiB"
EndProcedure
Procedure.s Resumen(*p.Contexto)
  ProcedureReturn "SSH: "+Estado(*p\conexion)+" | Aislamiento: "+Estado(*p\aislamiento)+" | C: "+Estado(*p\c)+" | ASM: "+Estado(*p\asm)+" | Disco libre: "+Disco(*p\disco)
EndProcedure
Procedure Celda(x.i,ancho.i,alto.i,titulo.s,valor.s,estado.i)
  Protected color.i=RGB(101,116,132)
  If estado=1 : color=RGB(26,118,86) : ElseIf estado=-1 : color=RGB(167,67,43) : EndIf
  RoundBox(x+2,1,ancho-5,alto-2,6,6,RGB(242,246,247))
  Circle(x+15,alto/2,4,color)
  DrawText(x+26,alto/2-TextHeight(titulo),titulo,RGB(56,78,89))
  DrawText(x+26,alto/2,valor,RGB(22,51,63))
EndProcedure
Procedure Dibujar(gadget.i,*p.Contexto,fuente.i)
  ; CONTRATO C96: el panel visual es una proyeccion del ultimo estado verificado; los estados desconocidos no se presentan como operativos ni dependen solo del color.
  Protected ancho.i, alto.i, celda.i, compiladores.s="C: ? / ASM: ?", estado.i
  If *p\c=1 : compiladores="C: sí" : ElseIf *p\c=-1 : compiladores="C: no" : Else : compiladores="C: ?" : EndIf
  If *p\asm=1 : compiladores+" / ASM: sí" : ElseIf *p\asm=-1 : compiladores+" / ASM: no" : Else : compiladores+" / ASM: ?" : EndIf
  If *p\c=-1 Or *p\asm=-1 : estado=-1 : ElseIf *p\c=1 And *p\asm=1 : estado=1 : EndIf
  If StartDrawing(CanvasOutput(gadget))
    ; CONTRATO C115: usar las dimensiones reales del destino de dibujo; no mezclar unidades logicas del gadget con pixeles del lienzo en DPI alto.
    ancho=OutputWidth() : alto=OutputHeight() : celda=ancho/4
    Box(0,0,ancho,alto,RGB(225,234,237))
    If fuente : DrawingFont(fuente) : EndIf
    DrawingMode(#PB_2DDrawing_Transparent)
    Celda(0,celda,alto,"Última respuesta SSH",Estado(*p\conexion),*p\conexion)
    Celda(celda,celda,alto,"Aislamiento",Estado(*p\aislamiento),*p\aislamiento)
    Celda(celda*2,celda,alto,"Compiladores detectados",compiladores,estado)
    Celda(celda*3,ancho-celda*3,alto,"Disco libre",Disco(*p\disco),0)
    StopDrawing()
  EndIf
  GadgetToolTip(gadget,Resumen(*p))
EndProcedure
EndModule
