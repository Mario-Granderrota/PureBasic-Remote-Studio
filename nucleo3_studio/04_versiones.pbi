DeclareModule Versiones
  Declare.s VersionPublica()
EndDeclareModule
Module Versiones
Procedure.s VersionPublica()
  ; CONTRATO C32: consultar solo HTTPS oficial con verificación TLS; si no se identifica la versión, informar desconocida, nunca inferir actualización.
  Protected h.i, avance.i, inicio.i, html.s, regex.i, resultado.s
  h = HTTPRequest(#PB_HTTP_Get,"https://www.purebasic.com/news.php","",#PB_HTTP_Asynchronous | #PB_HTTP_NoRedirect)
  If Not h : ProcedureReturn "" : EndIf
  inicio = ElapsedMilliseconds()
  Repeat
    avance = HTTPProgress(h)
    If avance = #PB_HTTP_Success
      If Val(HTTPInfo(h,#PB_HTTP_StatusCode)) = 200
        html = HTTPInfo(h,#PB_HTTP_Response)
        If Len(html) <= 1024*1024
          regex = CreateRegularExpression(#PB_Any,"(?i)<h[1-6][^>]*>\s*PureBasic\s+([0-9]+\.[0-9]+)\s*</h[1-6]>")
          If regex And ExamineRegularExpression(regex,html)
            If NextRegularExpressionMatch(regex) : resultado = RegularExpressionGroup(regex,1) : EndIf
          EndIf
          If regex : FreeRegularExpression(regex) : EndIf
        EndIf
      EndIf
      Break
    EndIf
    If avance = #PB_HTTP_Failed : Break : EndIf
    If avance > 1024*1024 Or ElapsedMilliseconds()-inicio > 12000 : AbortHTTP(h) : Break : EndIf
    Delay(50)
  ForEver
  FinishHTTP(h)
  ProcedureReturn resultado
EndProcedure
EndModule
