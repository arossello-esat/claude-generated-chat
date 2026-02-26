add_executable(chat_tests
    test_chat_server.cpp
)

target_include_directories(chat_tests PRIVATE
    ../src/
    ${asio_SOURCE_DIR}/asio/include
)

target_compile_definitions(chat_tests PRIVATE
    ASIO_STANDALONE
    _WIN32_WINNT=0x0601
)

if(MSVC)
    target_compile_options(chat_tests PRIVATE /wd4996 /wd4267 /wd4244)
endif()

target_link_libraries(chat_tests PRIVATE
    Crow::Crow
    nlohmann_json::nlohmann_json
    ws2_32
    mswsock
)

add_test(NAME chat_tests COMMAND chat_tests)
