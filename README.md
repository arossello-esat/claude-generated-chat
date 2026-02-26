# Masterclass Chat Server

A real-time C++ WebSocket chat server. Alumni open a browser, pick a nickname, and chat. All messages are printed to the server terminal.

## Requirements

- Windows 10/11
- Visual Studio 2022 with "Desktop development with C++" workload
- CMake 3.20+ (`cmake --version` to check)
- Internet access for the first build (downloads dependencies automatically)

## Build

Double-click `scripts/build.bat`, or run manually:

```
mkdir build
cd build
cmake .. -G "Visual Studio 17 2022" -A x64
cmake --build . --config Debug
```

## Run

```
cd build/Debug
chat_server.exe
```

Open `http://localhost:8080` in a browser, enter a nickname, and start chatting.

## Allow Remote Connections

To let alumni on the same network connect, run `scripts/open_firewall.bat` as Administrator once. They connect to `http://<your-ip>:8080`.

## Run Tests

```
cd build
ctest -C Debug -V
```

## Project Structure

```
masterclass/
├── CLAUDE.md               # AI context (read by Claude Code)
├── AI/                     # Knowledge store for AI-assisted development
├── src/                    # C++ server source
├── web/                    # Browser frontend (HTML + CSS)
├── tests/                  # Unit tests
├── scripts/                # Helper scripts
└── docs/                   # Additional documentation
```

See `AI/architecture.md` for design details and `AI/build.md` for troubleshooting.
