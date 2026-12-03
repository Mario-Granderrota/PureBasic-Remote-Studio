
; CONTRATO C67: infraestructura sin resultados globales; cada invocación posee sus búferes y diagnóstico, con un único mutex para el ciclo de vida de OpenSSH.
DeclareModule Infra
  UseModule Modelo
  Declare.s Enviar(texto.s, *s.Canal)
EndDeclareModule
Module Infra
  UseModule Modelo
  ; CONTRATO C72: serializar lanzamiento, escritura EOF, lectura y cierre de SSH; dos hijos concurrentes pueden heredar tuberías y bloquearse. No se serializan los contextos entre procesos.
  Global mutexProcesos.i = CreateMutex()
  #PlazoTransporte = 330000
  Structure Vigilancia
    programa.i : mutex.i : terminar.i : vencido.i : inicio.i
  EndStructure
  ; CONTRATO C85: el plazo incluye la escritura bloqueante; el vigilante termina SSH sin cerrar su identificador, que pertenece al hilo llamador.
  Procedure Vigilar(*v.Vigilancia)
    Repeat
      LockMutex(*v\mutex)
      If *v\terminar : UnlockMutex(*v\mutex) : Break : EndIf
      If ElapsedMilliseconds()-*v\inicio > #PlazoTransporte
        *v\vencido=#True : KillProgram(*v\programa) : UnlockMutex(*v\mutex) : Break
      EndIf
      UnlockMutex(*v\mutex) : Delay(25)
    ForEver
  EndProcedure
  CompilerIf #PB_Compiler_OS = #PB_OS_Linux
    ; CONTRATO C86: SIGPIPE se bloquea solo en el hilo escritor y se consume si fue generada por el transporte; no se cambia su disposicion global.
    Structure MascaraSignal
      datos.q[16]
    EndStructure
    ImportC ""
      MascaraVacia(*m) As "sigemptyset"
      MascaraAnadir(*m, n.l) As "sigaddset"
      MascaraHilo(modo.l, *nueva, *anterior) As "pthread_sigmask"
      SenalPendiente(*m) As "sigpending"
      MascaraContiene(*m,n.l) As "sigismember"
      EsperarSenal(*m,*info,*plazo) As "sigtimedwait"
    EndImport
  CompilerEndIf
Procedure.s EnviarInterno(texto.s, *s.Canal)
  Protected programa.i, parametros.s, ssh.s, *entrada, *salida, escritos.i, cantidad.i, total.i, n.i, inicio.i, codigo.i, detalle.s, resultado.s
  Protected v.Vigilancia, vigilante.i, listo.i
  CompilerIf #PB_Compiler_OS = #PB_OS_Linux
    Protected anterior.MascaraSignal, nueva.MascaraSignal, pendiente.MascaraSignal, preexistia.i, bloqueada.i, Dim plazo.q(1)
  CompilerEndIf
  ; CONTRATO C18: host fijado, modo no interactivo, clave específica; nunca desactivar StrictHostKeyChecking.
  If Not Conexion::IPValida(*s\ip) Or *s\puerto < 1 Or *s\puerto > 65535
    *s\errorTransporte = "IP IPv4 o puerto no válidos" : ProcedureReturn ""
  EndIf
  If Not Conexion::RutasSSHValidas(*s\clave,*s\hosts)
    *s\errorTransporte = "Selecciona una clave SSH y un known_hosts existente (nombre de known_hosts sin espacios ni tokens; su carpeta sí admite espacios)." : ProcedureReturn ""
  EndIf
  CompilerIf #PB_Compiler_OS = #PB_OS_Windows
    ssh = GetEnvironmentVariable("SystemRoot") + "\System32\OpenSSH\ssh.exe"
  CompilerElse
    ssh = "/usr/bin/ssh"
  CompilerEndIf
  If FileSize(ssh) < 1
    *s\errorTransporte = "Cliente OpenSSH no instalado" : ProcedureReturn ""
  EndIf
  parametros = "-F none -T -o BatchMode=yes -o StrictHostKeyChecking=yes -o GlobalKnownHostsFile=none -o UpdateHostKeys=no -o IdentitiesOnly=yes -o PreferredAuthentications=publickey -o ClearAllForwardings=yes -o ConnectTimeout=8 -o ServerAliveInterval=10 -o ServerAliveCountMax=2 -o UserKnownHostsFile=" + "./" + Mid(*s\hosts,Len(Conexion::Directorio(*s\hosts))+1) + " -i " + Chr(34) + *s\clave + Chr(34) + " -p " + Str(*s\puerto) + " pbremote@" + *s\ip + " pbremote-v0"
  ; CONTRATO C19: no se construye un comando remoto con nombres de archivos; toda petición viaja como JSON por stdin.
  texto + Chr(10)
  cantidad = StringByteLength(texto, #PB_UTF8)
  If cantidad > #MaxMensaje
    *s\errorTransporte = "Petición demasiado grande" : ProcedureReturn ""
  EndIf
  *entrada = UTF8(texto)
  *salida = AllocateMemory(#MaxMensaje + 1)
  If Not *entrada Or Not *salida
    If *entrada : FreeMemory(*entrada) : EndIf
    If *salida : FreeMemory(*salida) : EndIf
    *s\errorTransporte = "Memoria insuficiente" : ProcedureReturn ""
  EndIf
  ; CONTRATO C95: el directorio de trabajo de SSH es el de known_hosts; su nombre relativo seguro permite carpetas portables con espacios.
  programa = RunProgram(ssh, parametros, Conexion::Directorio(*s\hosts), #PB_Program_Open | #PB_Program_Read | #PB_Program_Write | #PB_Program_Error | #PB_Program_Hide | #PB_Program_UTF8)
  If programa
    inicio = ElapsedMilliseconds() : v\programa=programa : v\inicio=inicio : v\mutex=CreateMutex()
    If v\mutex : vigilante=CreateThread(@Vigilar(),@v) : EndIf
    listo=Bool(vigilante<>0)
    CompilerIf #PB_Compiler_OS = #PB_OS_Linux
      If listo
        If MascaraVacia(@nueva)=0 And MascaraAnadir(@nueva,13)=0 And MascaraHilo(0,@nueva,@anterior)=0
          bloqueada=#True
          If SenalPendiente(@pendiente)=0 : preexistia=MascaraContiene(@pendiente,13) : Else : listo=#False : preexistia=1 : EndIf
        Else : listo=#False : EndIf
      EndIf
    CompilerEndIf
    If Not listo : *s\errorTransporte="No se pudo preparar la escritura protegida" : EndIf
    While listo And escritos < cantidad
      n = WriteProgramData(programa, *entrada + escritos, cantidad - escritos)
      If n <= 0 : Break : EndIf
      escritos + n
    Wend
    If listo : WriteProgramData(programa, #PB_Program_Eof, 0) : EndIf
    CompilerIf #PB_Compiler_OS = #PB_OS_Linux
      If bloqueada
        If preexistia=0 : EsperarSenal(@nueva,0,@plazo()) : EndIf
        MascaraHilo(2,@anterior,0)
      EndIf
    CompilerEndIf
    While listo
      n = AvailableProgramOutput(programa)
      If n > 0
        If total + n > #MaxMensaje
          *s\errorTransporte = "Respuesta demasiado grande" : Break
        EndIf
        n = ReadProgramData(programa, *salida + total, n)
        If n > 0 : total + n : EndIf
      EndIf
      detalle = ReadProgramError(programa)
      If Len(*s\errorTransporte) < 4096 And detalle <> "" : *s\errorTransporte + detalle + #LF$ : EndIf
      If ElapsedMilliseconds() - inicio > #PlazoTransporte
        *s\errorTransporte = "Tiempo de espera agotado" : Break
      EndIf
      If Not ProgramRunning(programa) And AvailableProgramOutput(programa) = 0 : Break : EndIf
      Delay(10)
    Wend
    If vigilante
      LockMutex(v\mutex) : v\terminar=#True : UnlockMutex(v\mutex) : WaitThread(vigilante)
      If v\vencido : *s\errorTransporte="Tiempo de espera agotado durante el transporte" : EndIf
    EndIf
    If v\mutex : FreeMutex(v\mutex) : EndIf
    If ProgramRunning(programa) : KillProgram(programa) : EndIf
    WaitProgram(programa)
    codigo = ProgramExitCode(programa)
    CloseProgram(programa)
    If *s\errorTransporte="" And codigo = 0 And escritos = cantidad And total > 0 And PeekA(*salida + total - 1) = 10
      resultado = Archivos::TextoUTF8(*salida,total-1)
      If resultado="" Or FindString(resultado,Chr(10)) : resultado="" : *s\errorTransporte="Trama UTF-8 incompleta o inválida" : EndIf
    ElseIf *s\errorTransporte = ""
      *s\errorTransporte = "SSH interrumpido, salida incompleta o código " + Str(codigo)
    EndIf
  Else
    *s\errorTransporte = "No se pudo iniciar OpenSSH"
  EndIf
  FreeMemory(*entrada) : FreeMemory(*salida)
  ProcedureReturn resultado
EndProcedure
Procedure.s Enviar(texto.s, *s.Canal)
  Protected resultado.s
  If Not mutexProcesos : *s\errorTransporte="No se pudo crear el bloqueo de transporte" : ProcedureReturn "" : EndIf
  LockMutex(mutexProcesos)
  resultado=EnviarInterno(texto,*s)
  UnlockMutex(mutexProcesos)
  ProcedureReturn resultado
EndProcedure
EndModule
