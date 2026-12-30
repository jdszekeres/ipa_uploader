format PE GUI 4.0
entry start
include '%fasminc%\win32w.inc'
include 'pwsh.inc'


; Define icon and manifest resources
section '.rsrc' resource data readable
    directory RT_ICON,icons,\
          RT_GROUP_ICON,group_icons,\
          24,manifests   
    resource group_icons, 101, LANG_NEUTRAL, main_icon
    resource icons, 101, LANG_NEUTRAL, main_icon_data
    icon main_icon, main_icon_data, 'logo.ico'


    ; Manifest is needed to set placeholder text for text boxes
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

    ; Define window class and title
    wTitle  TCHAR 'IPA Uploader',0
    wClsName TCHAR 'IPAuploader',0
    msgTxt  TCHAR 'Drop an IPA and AppStore info file here,',0
    msgTxt2 TCHAR 'then enter your API credentials.',0
    wMsg    MSG
    wCls    WNDCLASSEX
    expHdc  dd ?
    expRect RECT

    ; Define variables for drag-and-droping files
    count  dd ?
    i      dd ?
    _buf   TCHAR MAX_PATH dup(0)
    wParam dd ?

    ; validate file names
    ipaMatch TCHAR '.ipa',0
    assetMatch TCHAR 'AppStoreInfo.plist',0

    ; Text buffer for displaying selected file paths
    ipaText TCHAR MAX_PATH+32 dup(0)
    assetText TCHAR MAX_PATH+32 dup(0)

    ; Prefix for text buffer
    ipaPreview TCHAR 'IPA file: ',0
    assetPreview TCHAR 'AppStoreInfo file: ',0

    ; Location of file path
    assetPath TCHAR MAX_PATH dup(0)
    ipaPath TCHAR MAX_PATH dup(0)

    ; Define variables for API key and issuer
    apiKeyStr TCHAR 20 dup(0)
    apiIssuerStr TCHAR 70 dup(0)

    ; Error messages
    noIpaMsg TCHAR 'Please select an IPA file.',0
    noAssetMsg TCHAR 'Please select an AppStoreInfo.plist file.',0
    noApiKeyMsg TCHAR 'Please enter an API Key.',0
    noApiIssuerMsg TCHAR 'Please enter an API Issuer.',0

    ; Button config
    buttonClass TCHAR 'BUTTON',0
    buttonHwnd dd ?
    buttonId   dd 1
    buttonText TCHAR 'Upload',0

    ; Text box config
    textBoxClass TCHAR 'EDIT',0
    keyHwnd dd ?
    issuerHwnd dd ?
    keyText du 'Enter API Key',0
    issuerText du 'Enter API Issuer',0
    keyId dd 2
    issuerId dd 3

    ; File to store api key and issuer for future use
    apiFileName TCHAR 'api.hex',0
    apiFileHandle dd ?

    ; window handler and paint struct
    hwnd    dd ?
    ps     PAINTSTRUCT

    ; The variable for setting placeholder tet
    EM_SETCUEBANNER equ 0x1501

section '.text' code readable executable
start:
    ; Create class and set logo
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

    ; Create the main window
    invoke  CreateWindowEx, WS_EX_ACCEPTFILES, wClsName, wTitle, \
            WS_OVERLAPPEDWINDOW+WS_VISIBLE, \
            CW_USEDEFAULT,CW_USEDEFAULT,400,300, \
            NULL,NULL,[wCls.hInstance],NULL
    mov     [hwnd], eax

    ; Create the upload button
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

    invoke SendMessage, [keyHwnd], EM_SETCUEBANNER, FALSE, keyText ; sets placeholder text for API key text box

    invoke  CreateWindowEx, 0, textBoxClass, NULL, \
        WS_CHILD or WS_VISIBLE or WS_BORDER or ES_AUTOHSCROLL, \
        50, 200, 300, 20, \
        [hwnd], [issuerId], [wCls.hInstance], NULL
    mov    [issuerHwnd], eax

    invoke SendMessage, [issuerHwnd], EM_SETCUEBANNER, FALSE, issuerText ; sets placeholder text for API issuer text box

    ; open the api.txt file to read the API key and issuer if they exist
    invoke  CreateFile, apiFileName, GENERIC_READ, 0, NULL, OPEN_EXISTING, FILE_ATTRIBUTE_NORMAL, NULL
    mov     [apiFileHandle], eax
    cmp     eax, INVALID_HANDLE_VALUE
    je      .no_api_file
    ; read the API key and issuer from the file
    invoke  ReadFile, [apiFileHandle], apiKeyStr, 20, NULL, NULL

    invoke  ReadFile, [apiFileHandle], apiIssuerStr, 70, NULL, NULL
    invoke  CloseHandle, [apiFileHandle]

    invoke lstrlen, apiKeyStr
    test eax, eax
    jz .no_api_file
    
    invoke lstrlen, apiIssuerStr
    test eax, eax
    jz .no_api_file

    ; Set the API key and issuer text boxes with the values read from the file
    invoke  SetWindowText, [keyHwnd], apiKeyStr
    invoke  SetWindowText, [issuerHwnd], apiIssuerStr

.no_api_file:
    invoke  CreateFile, apiFileName, GENERIC_WRITE, 0, NULL, OPEN_ALWAYS, FILE_ATTRIBUTE_NORMAL, NULL
    mov     [apiFileHandle], eax
    test eax, INVALID_HANDLE_VALUE
    jz .skip_close
    invoke  CloseHandle, [apiFileHandle]
    .skip_close:  



; Message loop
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

; Window procedure
proc window_procedure hWnd,uMsg,wParam,lParam
    ;paint command
    mov     eax, [uMsg]
    cmp     eax, WM_PAINT
    je      .wm_paint
    ;close command
    cmp     eax, WM_DESTROY
    je      .wm_destroy
    ;drag and drop command
    cmp     [uMsg], WM_DROPFILES
    je      .drop
    ;handle 'commands' from user input
    cmp     [uMsg], WM_COMMAND
    je      .handle_command
    invoke  DefWindowProc, [hWnd],[uMsg],[wParam],[lParam]
    ret
.wm_paint:
    invoke  BeginPaint, [hWnd], ps
    mov     [expHdc], eax
    invoke  GetClientRect, [hWnd], expRect
    invoke  DrawText, [expHdc], msgTxt, -1, expRect, \
            DT_SINGLELINE or DT_CENTER or DT_VCENTER ; draw first line of text (drop files)

    add    [expRect.top], 40
    invoke  DrawText, [expHdc], msgTxt2, -1, expRect, \
            DT_SINGLELINE or DT_CENTER or DT_VCENTER ; draw second line of text (enter API credentials)

    invoke  lstrcpyn, ipaText, ipaPreview, MAX_PATH+32
    invoke  lstrcat, ipaText, ipaPath
    add     [expRect.top], 10
    invoke  DrawText, [expHdc], ipaText, -1, expRect, DT_SINGLELINE or DT_LEFT ; draw the ipa path

    invoke  lstrcpyn, assetText, assetPreview, MAX_PATH+32
    invoke  lstrcat, assetText, assetPath
    add     [expRect.top], 20
    invoke  DrawText, [expHdc], assetText, -1, expRect, DT_SINGLELINE or DT_LEFT ; draw the asset path

    invoke  EndPaint, [hWnd], ps
    jmp .handled

.handle_command:
    ; only care about commands with the button id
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
    invoke  GetWindowText, [keyHwnd], apiKeyStr, 20
    invoke  GetWindowText, [issuerHwnd], apiIssuerStr, 70

    ; Check if both API key and issuer are entered
    invoke  lstrlen, apiKeyStr
    test    eax, eax
    jz      .no_api_key
    invoke  lstrlen, apiIssuerStr
    test    eax, eax
    jz      .no_api_issuer

    ; Save the API key and issuer to api.txt for future use
    invoke  CreateFile, apiFileName, GENERIC_WRITE, 0, NULL, CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, NULL
    mov     [apiFileHandle], eax
    invoke  WriteFile, [apiFileHandle], apiKeyStr, 20, NULL, NULL
    invoke  WriteFile, [apiFileHandle], apiIssuerStr, 70, NULL, NULL
    invoke  CloseHandle, [apiFileHandle]

    ; call the upload function with the selected files and API credentials
    ; Launches a powershell window
    stdcall  upload, ipaPath, assetPath, apiKeyStr, apiIssuerStr
    jmp     .handled


.no_ipa: ; error for no IPA file selected
    invoke  MessageBox, [hWnd], noIpaMsg, noIpaMsg, MB_OK or MB_ICONERROR
    jmp     .handled

.no_api_key: ; error for no API key entered
    invoke  MessageBox, [hWnd], noApiKeyMsg, noApiKeyMsg, MB_OK or MB_ICONERROR
    jmp     .handled

.no_api_issuer: ; error for no API issuer entered
    invoke  MessageBox, [hWnd], noApiIssuerMsg, noApiIssuerMsg, MB_OK or MB_ICONERROR
    jmp     .handled

.no_asset: ; error for no AppStoreInfo.plist file selected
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
    jmp     .next_file ; repeat for every file

.ipa_found:
    invoke  lstrcpyn, ipaPath, _buf, MAX_PATH ; save the IPA file path
    jmp     .next_file
.asset_found:
    invoke  lstrcpyn, assetPath, _buf, MAX_PATH ; save the AppStoreInfo.plist file path
    jmp     .next_file
.drop_done:
    invoke  DragFinish, [wParam]
    invoke  InvalidateRect, [hWnd], NULL, TRUE ; redraw labels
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