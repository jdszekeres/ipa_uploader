# <img src="logo.ico" width=36>&nbsp;&nbsp; IPA Uploader
## The most efficient ITMS GUI (0.9mb memory)

It ain't pretty, but it's fast! I built IPA Uploader because I build ios apps on a remote server and need to upload them to Testflight and App Store Connect, which must be done through Apple Transporter (Only availiable on CLI on Windows). IPA Uploader is a lightweight portable application that collects the necesary build information and sends it to Transporter. I built it in x86_64 assembly because I needed to practice assembly and it wouldn't hurt to make it fast.

![](screenshot.png)

### How to use
1. Download and install the Transporter for windows at [itunesconnect.apple.com/WebObjects/iTunesConnect.woa/ra/resources/download/public/Transporter__Windows/bin](https://itunesconnect.apple.com/WebObjects/iTunesConnect.woa/ra/resources/download/public/Transporter__Windows/bin)
*Note: You may need to be signed into an Apple Account with an active Apple Developer License*
2. Run IPA Uploader.exe
3. Drag your `.ipa` and `AppStoreInfo.plist` files and enter your API key and API issuer id
4. Press Upload