$env:PATH = "D:\tools\flutter\bin;$env:PATH"
Set-Location "D:\ShikshaEdge\android-app"

Write-Host "Ensuring Flutter Web is enabled..."
flutter config --enable-web
flutter pub get

Write-Host "Launching ShikshaEdge Web Preview at http://localhost:8080 ..."
flutter run -d chrome --web-port=8080
