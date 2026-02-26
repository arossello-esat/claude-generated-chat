# Dependencies

All dependencies are fetched automatically at CMake configure time via `FetchContent`. No manual installs or vcpkg required.

## Crow (CrowCpp)

| | |
|---|---|
| **Purpose** | HTTP server + WebSocket server framework |
| **Version** | `v1.2.0` |
| **Repo** | https://github.com/CrowCpp/Crow |
| **FetchContent tag** | `GIT_TAG v1.2.0` |
| **Type** | Header-only (mostly) |
| **CMake target** | `Crow::Crow` |

## Asio Standalone

| | |
|---|---|
| **Purpose** | Async I/O backend (Crow's dependency, replaces Boost.Asio) |
| **Version** | `asio-1-30-2` |
| **Repo** | https://github.com/chriskohlhoff/asio |
| **FetchContent tag** | `GIT_TAG asio-1-30-2` |
| **Type** | Header-only |
| **Include path** | `${asio_SOURCE_DIR}/asio/include` |
| **Required define** | `ASIO_STANDALONE` (tells Crow/Asio not to use Boost) |

## nlohmann/json

| | |
|---|---|
| **Purpose** | JSON parsing and serialization |
| **Version** | `v3.11.3` |
| **Repo** | https://github.com/nlohmann/json |
| **FetchContent tag** | `GIT_TAG v3.11.3` |
| **Type** | Single header |
| **CMake target** | `nlohmann_json::nlohmann_json` |

## Windows System Libraries (linked manually)

| Library | Purpose |
|---|---|
| `ws2_32` | Winsock 2 — required by Asio on Windows |
| `mswsock` | Additional Winsock extensions |

## Compile Definitions (MSVC / Windows)

| Definition | Purpose |
|---|---|
| `ASIO_STANDALONE` | Use standalone Asio, not Boost.Asio |
| `_WIN32_WINNT=0x0601` | Target Windows 7+ (required by Asio for socket APIs) |
