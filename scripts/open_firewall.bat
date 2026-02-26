@echo off
echo Opening Windows Firewall for Masterclass Chat (port 8080 TCP inbound)...
netsh advfirewall firewall add rule name="MasterclassChat" dir=in action=allow protocol=TCP localport=8080
echo Done. Alumni on the same network can now connect to http://<your-ip>:8080
pause
