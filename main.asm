format PE GUI 4.0
entry start
include '%fasminc%\win32w.inc'
include 'pwsh.inc'

section '.rsrc' resource data readable
    directory RT_ICON,icons,\
          RT_GROUP_ICON,group_icons,\
          24,manifests   
    resource group_icons, 101, LANG_NEUTRAL, main_icon
    resource icons, 101, LANG_NEUTRAL, main_icon_data
    icon main_icon, main_icon_data, 'logo.ico'


    resource manifests, 1, LANG_NEUTRAL, manifest

    resdata manifest
        db '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>',13,10
        db '<assembly xmlns="urn:schemas-microsoft-com:asm.v1" manifestVersion="1.0">',13,10
        db '<dependency><dependentAssembly>',13,10
        db '<assemblyIdentity type="win32" name="Microsoft.Windows.Common-Controls" version="6.0.0.0" processorArchitecture="x86" publicKeyToken="6595b64144ccf1df" language="*"/>',13,10
        db '</dependentAssembly></dependency>',13,10
        db '</assembly>',13,10
    endres   

section '.data' data readable writeable
    wTitle  TCHAR 'IPA Uploader',0
    wClsName TCHAR 'IPAuploader',0
    msgTxt  TCHAR 'Drop an IPA and AppStore info file here,',0
    msgTxt2 TCHAR 'then enter your API credentials.',0
    wMsg    MSG
    wCls    WNDCLASSEX
    expHdc  dd ?
    expRect RECT

    count  dd ?
    i      dd ?
    _buf   TCHAR MAX_PATH dup(0)
    wParam dd ?

    ipaMatch TCHAR '.ipa',0
    assetMatch TCHAR 'AppStoreInfo.plist',0

    ipaPreview TCHAR 'IPA file: ',0
    assetPreview TCHAR 'AppStoreInfo file: ',0

    assetPath TCHAR MAX_PATH dup(0)
    ipaPath TCHAR MAX_PATH dup(0)

    ipaText TCHAR MAX_PATH+32 dup(0)
    assetText TCHAR MAX_PATH+32 dup(0)

    apiKeyStr TCHAR 1024 dup(0)
    apiIssuerStr TCHAR 1024 dup(0)

    noIpaMsg TCHAR 'Please select an IPA file.',0
    noAssetMsg TCHAR 'Please select an AppStoreInfo.plist file.',0
    noApiKeyMsg TCHAR 'Please enter an API Key.',0
    noApiIssuerMsg TCHAR 'Please enter an API Issuer.',0

    buttonClass TCHAR 'BUTTON',0
    buttonHwnd dd ?
    buttonId   dd 1
    buttonText TCHAR 'Upload',0

    textBoxClass TCHAR 'EDIT',0
    keyHwnd dd ?
    issuerHwnd dd ?

    keyText du 'Enter API Key',0
    issuerText du 'Enter API Issuer',0

    keyId dd 2
    issuerId dd 3

    hwnd    dd ?
    ps     PAINTSTRUCT


    EM_SETCUEBANNER equ 0x1501

section '.text' code readable executable
start:
    invoke  GetModuleHandle, 0
    mov     [wCls.hInstance], eax
    mov     [wCls.style], CS_HREDRAW or CS_VREDRAW
    mov     [wCls.lpfnWndProc], window_procedure
    mov     [wCls.lpszClassName], wClsName
    mov     [wCls.hbrBackground], COLOR_BTNFACE+1
    mov [wCls.cbSize], sizeof.WNDCLASSEX



    invoke LoadIcon, [wCls.hInstance], 101
    
    mov     [wCls.hIcon], eax
    mov     [wCls.hIconSm], eax
    invoke  LoadCursor, NULL, IDC_ARROW
    mov     [wCls.hCursor], eax
    invoke  RegisterClassEx, wCls

    invoke  CreateWindowEx, WS_EX_ACCEPTFILES, wClsName, wTitle, \
            WS_OVERLAPPEDWINDOW+WS_VISIBLE, \
            CW_USEDEFAULT,CW_USEDEFAULT,400,300, \
            NULL,NULL,[wCls.hInstance],NULL
    mov     [hwnd], eax

    invoke  CreateWindowEx, 0, buttonClass, buttonText, \
        WS_CHILD or WS_VISIBLE or BS_PUSHBUTTON, \
        150, 220, 100, 30, \
        [hwnd], [buttonId], [wCls.hInstance], NULL
    mov     [buttonHwnd], eax

    ;Create API key and issuer text boxes
    invoke  CreateWindowEx, 0, textBoxClass, NULL, \
        WS_CHILD or WS_VISIBLE or WS_BORDER or ES_AUTOHSCROLL, \
        50, 170, 300, 20, \
        [hwnd], [keyId], [wCls.hInstance], NULL
    mov    [keyHwnd], eax

    invoke SendMessage, [keyHwnd], EM_SETCUEBANNER, FALSE, keyText

    invoke  CreateWindowEx, 0, textBoxClass, NULL, \
        WS_CHILD or WS_VISIBLE or WS_BORDER or ES_AUTOHSCROLL, \
        50, 200, 300, 20, \
        [hwnd], [issuerId], [wCls.hInstance], NULL
    mov    [issuerHwnd], eax

    invoke SendMessage, [issuerHwnd], EM_SETCUEBANNER, FALSE, issuerText

    

msg_loop:
    invoke  GetMessage, wMsg, NULL, 0, 0
    cmp     eax, 1
    jb      .done
    jne     msg_loop
    invoke  TranslateMessage, wMsg
    invoke  DispatchMessage, wMsg
    jmp     msg_loop

.done:
    
    invoke ExitProcess, [wMsg.wParam]

proc window_procedure hWnd,uMsg,wParam,lParam
    mov     eax, [uMsg]
    cmp     eax, WM_PAINT
    je      .wm_paint
    cmp     eax, WM_DESTROY
    je      .wm_destroy
    cmp     [uMsg], WM_DROPFILES
    je      .drop
    cmp     [uMsg], WM_COMMAND
    je      .handle_command
    invoke  DefWindowProc, [hWnd],[uMsg],[wParam],[lParam]
    ret
.wm_paint:
    invoke  BeginPaint, [hWnd], ps
    mov     [expHdc], eax
    invoke  GetClientRect, [hWnd], expRect
    invoke  DrawText, [expHdc], msgTxt, -1, expRect, \
            DT_SINGLELINE or DT_CENTER or DT_VCENTER

    add    [expRect.top], 40
    invoke  DrawText, [expHdc], msgTxt2, -1, expRect, \
            DT_SINGLELINE or DT_CENTER or DT_VCENTER

    invoke  lstrcpyn, ipaText, ipaPreview, MAX_PATH+32
    invoke  lstrcat, ipaText, ipaPath
    add     [expRect.top], 10
    invoke  DrawText, [expHdc], ipaText, -1, expRect, DT_SINGLELINE or DT_LEFT

    invoke  lstrcpyn, assetText, assetPreview, MAX_PATH+32
    invoke  lstrcat, assetText, assetPath
    add     [expRect.top], 20
    invoke  DrawText, [expHdc], assetText, -1, expRect, DT_SINGLELINE or DT_LEFT

    invoke  EndPaint, [hWnd], ps
    jmp .handled

.handle_command:
    mov     eax, [wParam]
    cmp     eax, [buttonId]
    je      .button_click

    jmp     .handled


.button_click:
    ; Check if both files are selected
    invoke  lstrlen, ipaPath
    test    eax, eax
    jz      .no_ipa
    invoke  lstrlen, assetPath
    test    eax, eax
    jz      .no_asset

    ; Get API key and issuer from text boxes
    invoke  GetWindowText, [keyHwnd], apiKeyStr, 1024
    invoke  GetWindowText, [issuerHwnd], apiIssuerStr, 1024

    invoke  lstrlen, apiKeyStr
    test    eax, eax
    jz      .no_api_key
    invoke  lstrlen, apiIssuerStr
    test    eax, eax
    jz      .no_api_issuer

    ; Both files are selected, proceed with upload
    stdcall  upload, ipaPath, assetPath, apiKeyStr, apiIssuerStr
    jmp     .handled

.no_ipa:
    invoke  MessageBox, [hWnd], noIpaMsg, noIpaMsg, MB_OK or MB_ICONERROR
    jmp     .handled

.no_api_key:
    invoke  MessageBox, [hWnd], noApiKeyMsg, noApiKeyMsg, MB_OK or MB_ICONERROR
    jmp     .handled

.no_api_issuer:
    invoke  MessageBox, [hWnd], noApiIssuerMsg, noApiIssuerMsg, MB_OK or MB_ICONERROR
    jmp     .handled

.no_asset:
    invoke  MessageBox, [hWnd], noAssetMsg, noAssetMsg, MB_OK or MB_ICONERROR
    jmp     .handled

.drop:
    invoke  DragQueryFile, [wParam], 0xFFFFFFFF, 0, 0
    mov     [count], eax
    mov     [i], 0
.next_file:
    mov     eax, [i]
    cmp     eax, [count]
    jae     .drop_done
    invoke  DragQueryFile, [wParam], [i], _buf, MAX_PATH
    inc     [i]

    ; Check if the file is an IPA
    invoke  StrStrI, _buf, ipaMatch
    test    eax, eax
    jnz     .ipa_found
    ; Check if the file is an AppStoreInfo.plist
    invoke  StrStrI, _buf, assetMatch
    test    eax, eax
    jnz     .asset_found
    jmp     .next_file

.ipa_found:
    invoke  lstrcpyn, ipaPath, _buf, MAX_PATH
    jmp     .next_file
.asset_found:
    invoke  lstrcpyn, assetPath, _buf, MAX_PATH
    jmp     .next_file
.drop_done:
    invoke  DragFinish, [wParam]
    invoke  InvalidateRect, [hWnd], NULL, TRUE
    jmp     .handled

.wm_destroy:
    invoke  PostQuitMessage, 0

.handled:
    xor     eax, eax
    ret
endp

section '.idata' import data readable
library kernel32,'KERNEL32.DLL', user32,'USER32.DLL', shell32,'SHELL32.DLL'
include '%fasminc%\api\kernel32.inc'
include '%fasminc%\api\user32.inc'
include '%fasminc%\api\shell32.inc'
include '%fasminc%\api\comctl32.inc'