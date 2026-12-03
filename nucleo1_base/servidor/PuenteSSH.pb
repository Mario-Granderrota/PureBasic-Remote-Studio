EnableExplicit
XIncludeFile "00_posix.pbi"
XIncludeFile "01_protocolo.pbi"
PosSenal(13,1): PosAlarma(330)
If GetEnvironmentVariable("SSH_ORIGINAL_COMMAND")<>"pbremote-v0": End 1: EndIf
Define *entrada=AllocateMemory(#MaxMensaje+1),*salida=AllocateMemory(#MaxMensaje+1),n.i,fd.i,lf.a=10,j.i,texto.s
If Not *entrada Or Not *salida: End 1: EndIf
n=LeerTramaFD(0,*entrada,#MaxMensaje)
If n<0: End 1: EndIf
texto=PeekS(*entrada,-1,#PB_UTF8)
If StringByteLength(texto,#PB_UTF8)<>n: End 1: EndIf
j=Analizar(texto): If Not j: End 1: EndIf
FreeJSON(j): fd=ConectarLocal("/run/pbremote.sock",310)
If fd<0: End 1: EndIf
If Not EnviarFD(fd,*entrada,n,1) Or Not EnviarFD(fd,@lf,1,1): PosCerrar(fd): End 1: EndIf
PosApagar(fd,1): n=LeerTramaFD(fd,*salida,#MaxMensaje): PosCerrar(fd)
If n<0: End 1: EndIf
texto=PeekS(*salida,-1,#PB_UTF8): j=Analizar(texto)
If Not j: End 1: EndIf
FreeJSON(j)
If Not enviar_trama(*salida,n): End 1: EndIf
FreeMemory(*entrada): FreeMemory(*salida)
