#pragma once
#include <crow.h>
#include <mutex>
#include <string>
#include <vector>
#include "ClientSession.hpp"

class ChatServer {
public:
    void run(uint16_t port);

private:
    void on_open(crow::websocket::connection& conn);
    void on_close(crow::websocket::connection& conn, const std::string& reason);
    void on_message(crow::websocket::connection& conn,
                    const std::string& data, bool is_binary);

    // Sends a JSON string to all joined clients.
    void broadcast(const std::string& json);

    // Returns pointer to session for conn, or nullptr. Caller must hold mutex_.
    ClientSession* find_session(crow::websocket::connection* conn);

    crow::SimpleApp app_;
    std::mutex mutex_;
    std::vector<ClientSession> clients_;
};
