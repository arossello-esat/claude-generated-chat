# Implementation TODO

## Done
- [x] Project directory structure created (src/, web/, AI/, scripts/, tests/, docs/)
- [x] CLAUDE.md created
- [x] AI/ knowledge files created (architecture.md, protocol.md, design-decisions.md, dependencies.md, build.md)
- [x] CMakeLists.txt with FetchContent (Crow, Asio standalone, nlohmann/json)
- [x] src/ClientSession.hpp
- [x] src/ChatServer.hpp
- [x] src/ChatServer.cpp
- [x] src/main.cpp
- [x] web/index.html
- [x] web/style.css
- [x] scripts/open_firewall.bat
- [x] scripts/build.bat
- [x] tests/CMakeLists.txt
- [x] tests/test_chat_server.cpp
- [x] .gitignore
- [x] README.md

## In Progress
- (nothing)

## Done (continued)
- [x] First build verification — cmake configure + build Debug: OK
- [x] Unit tests — 19/19 PASS (0.07s)

## Notes
- CMakeLists.txt: asio must be MakeAvailable before crow, then ASIO_INCLUDE_DIR set as cache var (already done)
- Crow routing.h emits C4566 warnings (Unicode chars, MSVC codepage 1252) — harmless, suppression not needed

## Pending
- [ ] End-to-end test (two browser tabs, send messages, check server stdout)
- [ ] Firewall rule applied and remote access tested
