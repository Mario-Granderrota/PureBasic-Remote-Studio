; Compilar como Biblioteca Linux (.so), no como ejecutable.
; API de ejemplo: funcion exportada Sumar, dos enteros de 64 bits en Linux x64.
ProcedureDLL.i Sumar(a.i, b.i)
  ProcedureReturn a + b
EndProcedure
