@echo off
echo Adding Windows Firewall rule for Flask server on port 5000...
netsh advfirewall firewall add rule name="Python Flask API Server Port 5000" dir=in action=allow protocol=TCP localport=5000
echo.
echo Firewall rule added successfully!
echo You can now use the auto-configure feature in the app.
pause
