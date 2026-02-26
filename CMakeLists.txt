cmake_minimum_required(VERSION 3.20)
project(masterclass_chat CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

# --- Dependencies via FetchContent ---
include(FetchContent)

# Asio standalone (header-only, no full Boost needed)
FetchContent_Declare(asio
    GIT_REPOSITORY https://github.com/chriskohlhoff/asio.git
    GIT_TAG        asio-1-30-2
    GIT_SHALLOW    TRUE
)

# Crow HTTP/WebSocket framework (header-only)
FetchContent_Declare(crow
    GIT_REPOSITORY https://github.com/CrowCpp/Crow.git
    GIT_TAG        v1.2.0
    GIT_SHALLOW    TRUE
)

# nlohmann/json (single header)
FetchContent_Declare(nlohmann_json
    GIT_REPOSITORY https://github.com/nlohmann/json.git
    GIT_TAG        v3.11.3
    GIT_SHALLOW    TRUE
)

# Populate asio first so we can tell Crow where to find it
FetchContent_MakeAvailable(asio)

# Point Crow's Findasio.cmake at our FetchContent copy (must be a cache var)
set(ASIO_INCLUDE_DIR ${asio_SOURCE_DIR}/asio/include CACHE PATH "Asio include dir" FORCE)

# Now populate Crow (its CMakeLists.txt calls find_package(asio) which reads ASIO_INCLUDE_DIR)
FetchContent_MakeAvailable(crow nlohmann_json)

# --- Executable ---
add_executable(chat_server
    src/main.cpp
    src/ChatServer.cpp
)

target_include_directories(chat_server PRIVATE
    src/
    ${asio_SOURCE_DIR}/asio/include
)

target_compile_definitions(chat_server PRIVATE
    ASIO_STANDALONE          # Use standalone Asio, not Boost.Asio
    _WIN32_WINNT=0x0601      # Windows 7+ socket APIs
)

# Suppress noisy MSVC warnings from third-party headers
if(MSVC)
    target_compile_options(chat_server PRIVATE
        /wd4996   # deprecated function warnings (common in Asio/Crow on MSVC)
        /wd4267   # size_t conversion warnings
        /wd4244   # narrowing conversion warnings
    )
endif()

target_link_libraries(chat_server PRIVATE
    Crow::Crow
    nlohmann_json::nlohmann_json
    ws2_32     # Winsock 2 (required on Windows)
    mswsock    # Additional Winsock extensions
)

# --- Tests ---
enable_testing()
add_subdirectory(tests)
