proc upload, pIpa, pInfo, pKey, pIssuer
    cinvoke wsprintf, strUpload, fmtUpload, [pIpa], [pInfo], [pKey], [pIssuer]
    invoke  ShellExecute, NULL, strOpen, strCmd, strUpload, NULL, SW_SHOWNORMAL
    ret
endp



section '.data' data readable writeable
    strOpen   TCHAR 'open',0
    strCmd    TCHAR 'cmd.exe',0
    fmtUpload TCHAR '/k ""C:\Program Files (x86)\itms\iTMSTransporter.cmd"',\
                    ' -m upload -assetFile "%s" -assetDescription "%s"',\
                    ' -apiKey %s -apiIssuer %s"',0
    strUpload TCHAR 1024 dup(0)

    apiKey    TCHAR 'YOUR_KEY_ID',0
    apiIssuer TCHAR 'YOUR_ISSUER_ID',0