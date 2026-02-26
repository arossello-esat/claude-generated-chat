# Architecture

## Overview

```
Browser (alumni)
    |  WebSocket ws://host:8080/ws
    v
[ChatServer - C++]
    - Crow HTTP/WebSocket server
    - Single io_context thread (concurrency = 1)
    - std::vector<ClientSession> + std::mutex
    - Prints all chat to stdout
    - Broadcasts messages to all joined clients
    |
    v  HTTP GET /
[web/index.html + web/style.css]
    Served statically by Crow from the web/ directory
```

## Components

| Component | File(s) | Responsibility |
|---|---|---|
| Entry point | `src/main.cpp` | Instantiate ChatServer, call `run(8080)` |
| Server class | `src/ChatServer.hpp/.cpp` | WebSocket lifecycle, broadcast, stdout logging |
| Client state | `src/ClientSession.hpp` | Holds connection pointer + nickname per client |
| Frontend | `web/index.html`, `web/style.css` | Browser UI, WebSocket client logic |
| Build | `CMakeLists.txt` | FetchContent deps, MSVC flags, Windows socket linking |

## Threading Model

Single io_context thread (`app_.concurrency(1)`). All WebSocket callbacks (`on_open`, `on_message`, `on_close`) are called from the same thread. A `std::mutex` is still present on `clients_` for correctness if concurrency is ever increased.

## Connection Lifecycle

1. Browser opens WebSocket to `/ws` → `on_open` adds a `ClientSession` with empty nickname
2. Browser sends `{ "type": "join", "nickname": "..." }` → server validates uniqueness, sets nickname, broadcasts system message
3. Browser sends `{ "type": "chat", "text": "..." }` → server prints to stdout, broadcasts to all joined clients
4. Browser closes connection → `on_close` removes session, broadcasts system message
