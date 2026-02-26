# Design Decisions

## Crow over Boost.Beast or uWebSockets

**Decision:** Use Crow (CrowCpp) as the HTTP/WebSocket framework.

**Rationale:**
- Simplest API — a working WebSocket server is ~100 lines of C++, readable in a lecture
- Serves the HTML frontend itself (no separate nginx/apache needed)
- FetchContent-friendly: downloads as a header-only library
- Good MSVC/Windows support
- Boost.Beast requires far more boilerplate and the full Boost download (~500 MB)
- uWebSockets has poor Windows/MSVC support

## Asio Standalone over Full Boost

**Decision:** Use standalone Asio (chriskohlhoff/asio) rather than Boost.Asio.

**Rationale:**
- Crow can be configured with `ASIO_STANDALONE` to avoid any Boost dependency
- Standalone Asio is header-only and small (~3 MB download)
- Students do not need to install Boost

## Single-Threaded io_context

**Decision:** Run Crow with `concurrency(1)`.

**Rationale:**
- Eliminates all race conditions on the client list
- Makes the code easier to explain: no concurrent callbacks
- Classroom scale (tens of users) does not need multi-threading
- A `std::mutex` is still included so increasing concurrency later requires no structural change

## JSON over Plain Text Protocol

**Decision:** Use JSON text frames (nlohmann/json) instead of delimited plain text.

**Rationale:**
- Self-documenting: each field has a name, not a positional index
- Supports multiple message types (join, chat, system, error) cleanly
- `JSON.parse()` / `JSON.stringify()` on the browser side is trivial
- nlohmann/json is a single-header download via FetchContent

## Nickname Uniqueness Enforced Server-Side

**Decision:** Server rejects duplicate nicknames with an `error` message; client does not disconnect.

**Rationale:**
- Server is authoritative — client cannot be trusted
- Non-disconnecting error lets the user try a different nickname without refreshing

## Pending Clients (no nickname yet) Excluded from Broadcast

**Decision:** Clients that have connected but not yet sent `join` are stored but not sent messages.

**Rationale:**
- Avoids sending messages to half-initialized connections
- `has_joined()` check in broadcast is a single boolean test

## Frontend Served by Crow

**Decision:** Crow serves `web/index.html` via a static file route at `/`.

**Rationale:**
- No separate web server needed — run the `.exe` and open a browser
- Alternative: embed the HTML as a C++ raw string literal for a single self-contained binary (future option if portability matters more than editability)
