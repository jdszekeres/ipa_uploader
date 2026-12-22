format PE GUI 4.0
entry start
include '%fasminc%\win32w.inc'
include 'pwsh.inc'

section '.data' data readable writeable
    wTitle  TCHAR 'IPA Uploader',0
    wClsName TCHAR 'IPAuploader',0
    msgTxt  TCHAR 'Drop an IPA and AppStore info file here',0
    wMsg    MSG
    wCls    WNDCLASS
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

    buttonClass TCHAR 'BUTTON',0
    buttonHwnd dd ?
    buttonText TCHAR 'Upload',0

    hwnd    dd ?
    ps     PAINTSTRUCT

section '.text' code readable executable
start:
    invoke  GetModuleHandle, 0
    mov     [wCls.hInstance], eax
    mov     [wCls.style], CS_HREDRAW or CS_VREDRAW
    mov     [wCls.lpfnWndProc], window_procedure
    mov     [wCls.lpszClassName], wClsName
    mov     [wCls.hbrBackground], COLOR_BTNFACE+1
    invoke  LoadIcon, NULL, IDI_APPLICATION
    mov     [wCls.hIcon], eax
    invoke  LoadCursor, NULL, IDC_ARROW
    mov     [wCls.hCursor], eax
    invoke  RegisterClass, wCls

    invoke  CreateWindowEx, WS_EX_ACCEPTFILES, wClsName, wTitle, \
            WS_OVERLAPPEDWINDOW+WS_VISIBLE, \
            CW_USEDEFAULT,CW_USEDEFAULT,400,300, \
            NULL,NULL,[wCls.hInstance],NULL
    mov     [hwnd], eax

    invoke  CreateWindowEx, 0, buttonClass, buttonText, \
        WS_CHILD or WS_VISIBLE or BS_PUSHBUTTON, \
        150, 200, 100, 30, \
        [hwnd], NULL, [wCls.hInstance], NULL
    mov     [buttonHwnd], eax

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
    je      .button_click
    invoke  DefWindowProc, [hWnd],[uMsg],[wParam],[lParam]
    ret
.wm_paint:
    invoke  BeginPaint, [hWnd], ps
    mov     [expHdc], eax
    invoke  GetClientRect, [hWnd], expRect
    invoke  DrawText, [expHdc], msgTxt, -1, expRect, \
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

.button_click:
    ; Check if both files are selected
    invoke  lstrlen, ipaPath
    test    eax, eax
    jz      .no_ipa
    invoke  lstrlen, assetPath
    test    eax, eax
    jz      .no_asset

    ; Both files are selected, proceed with upload
    stdcall  upload, ipaPath, assetPath, apiKeyStr, apiIssuerStr
    jmp     .handled

.no_ipa:
    invoke  MessageBox, [hWnd], noIpaMsg, noIpaMsg, MB_OK or MB_ICONERROR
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