#pragma once
#include <string>
#include <crow.h>

struct ClientSession {
    crow::websocket::connection* conn = nullptr;
    std::string nickname;

    bool has_joined() const { return !nickname.empty(); }
};
