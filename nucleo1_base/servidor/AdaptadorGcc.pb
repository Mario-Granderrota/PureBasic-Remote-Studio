EnableExplicit
ImportC ""
  EjecutarGcc.l(ruta.p-utf8,*argumentos) As "execv"
EndImport
Define cantidad.i=CountProgramParameters(),i.i,envolver.i,memoria.i,base.i,presente.i,argumento.s
Define Dim argumentos.i(cantidad+2)
For i=0 To cantidad-1
  argumento=ProgramParameter(i)
  Select argumento
    Case "-Wl,--wrap=memcpy": envolver=1
    Case "-lpbmimalloc": memoria=1
    Case "-Wl,-u,__wrap_memcpy": presente=1
    Case GetEnvironmentVariable("PUREBASIC_HOME")+"/compilers/systembase.a": base=1
  EndSelect
Next
argumentos(0)=UTF8("/usr/bin/gcc")
For i=0 To cantidad-1: argumentos(i+1)=UTF8(ProgramParameter(i)): Next
If envolver And memoria And base And Not presente: argumentos(cantidad+1)=UTF8("-Wl,-u,__wrap_memcpy"): EndIf
For i=0 To cantidad
  If Not argumentos(i): End 125: EndIf
Next
EjecutarGcc("/usr/bin/gcc",@argumentos())
End 125
