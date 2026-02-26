# Build Instructions

## Requirements

- Windows 10/11
- Visual Studio 2022 (with "Desktop development with C++" workload)
- CMake 3.20 or later (check: `cmake --version`)
- Internet access for first configure (FetchContent downloads deps)

## Steps

### 1. Open a terminal in the project root

```
cd c:/Users/arossello/repos/masterclass
```

### 2. Configure (downloads all dependencies)

```
mkdir build
cd build
cmake .. -G "Visual Studio 17 2022" -A x64
```

This downloads Crow, Asio, and nlohmann/json into `build/_deps/`. Takes ~1-2 minutes on first run, instant on subsequent runs.

### 3. Build

```
cmake --build . --config Debug
```

Or for release:
```
cmake --build . --config Release
```

The executable is at `build/Debug/chat_server.exe` or `build/Release/chat_server.exe`.

### 4. Run

```
cd c:/Users/arossello/repos/masterclass/build/Debug
./chat_server.exe
```

Expected output:
```
Chat server running on http://localhost:8080
```

### 5. Open the chat

Open `http://localhost:8080` in a browser. Enter a nickname and start chatting.

---

## Firewall (for remote access from other machines)

By default Windows Firewall blocks inbound connections on port 8080. Run `scripts/open_firewall.bat` as Administrator once:

```
Right-click scripts/open_firewall.bat → Run as administrator
```

Or manually:
```
netsh advfirewall firewall add rule name="MasterclassChat" dir=in action=allow protocol=TCP localport=8080
```

Alumni on the same network then connect to `http://<your-ip>:8080`.

---

## Troubleshooting

| Problem | Solution |
|---|---|
| `cmake ..` fails with "generator not found" | Install VS 2022 with C++ workload, or change `-G "Visual Studio 17 2022"` to match your VS version (16 = VS 2019) |
| FetchContent fails (network error) | Check internet access; corporate proxies may block GitHub. Pre-download deps and use `SOURCE_DIR` in FetchContent_Declare |
| `ws2_32.lib` not found | Should not happen with MSVC; if it does, verify you are using the VS Developer Command Prompt |
| Browser shows "connection refused" | Make sure `chat_server.exe` is running; check Windows Firewall |
| Alumni can't connect remotely | Run `open_firewall.bat` as admin (see above) |
| Crow header warnings (C4996, etc.) | Normal on MSVC; suppressed via `target_compile_options` in CMakeLists.txt |
