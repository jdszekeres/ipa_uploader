
macro buildString ipaPath, infoPath, apiKey, apiIssuer {
    db      "Start-Process powershell -ArgumentList '-NoExit', '-Command', 'C:\Program Files (x86)\itms\iTMSTransporter.cmd -m upload -assetFile ",#
            ipaPath,#" -assetDescription ",#
            infoPath,#" -apiKey ",#
            apiKey,#" -apiIssuer ",#
            apiIssuer,#"'",0
}
proc upload, ipaPath, infoPath, apiKey, apiIssuer
    mov     [strUpload], buildString ipaPath, infoPath, apiKey, apiIssuer
    invoke  ShellExecute, NULL, 'open', 'powershell.exe', [strUpload], NULL, SW_SHOWNORMAL
    ret
endp


section '.dpwsh' data readable writeable
    strUpload db ?

    