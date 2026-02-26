#include "ChatServer.hpp"

#include <algorithm>
#include <filesystem>
#include <fstream>
#include <iostream>
#include <nlohmann/json.hpp>

using json = nlohmann::json;

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

static std::string read_file(const std::string& path) {
    std::ifstream f(path, std::ios::in | std::ios::binary);
    if (!f) return "";
    return std::string(std::istreambuf_iterator<char>(f),
                       std::istreambuf_iterator<char>());
}

// ---------------------------------------------------------------------------
// Public
// ---------------------------------------------------------------------------

void ChatServer::run(uint16_t port) {
    // Serve the frontend HTML at "/"
    CROW_ROUTE(app_, "/")
    ([]{
        std::string html = read_file("../web/index.html");
        if (html.empty()) {
            // Fallback: tell the user where to put the file
            return crow::response(404, "Could not find web/index.html. "
                                       "Run the server from the build/ directory.");
        }
        crow::response resp(html);
        resp.add_header("Content-Type", "text/html; charset=utf-8");
        return resp;
    });

    // Serve CSS
    CROW_ROUTE(app_, "/style.css")
    ([]{
        std::string css = read_file("../web/style.css");
        crow::response resp(css);
        resp.add_header("Content-Type", "text/css; charset=utf-8");
        return resp;
    });

    // WebSocket endpoint
    CROW_WEBSOCKET_ROUTE(app_, "/ws")
        .onopen([this](crow::websocket::connection& conn) {
            on_open(conn);
        })
        .onclose([this](crow::websocket::connection& conn,
                        const std::string& reason) {
            on_close(conn, reason);
        })
        .onmessage([this](crow::websocket::connection& conn,
                          const std::string& data, bool is_binary) {
            on_message(conn, data, is_binary);
        });

    std::cout << "Chat server running on http://localhost:" << port << std::endl;
    app_.port(port).concurrency(1).run();
}

// ---------------------------------------------------------------------------
// Private — WebSocket callbacks
// ---------------------------------------------------------------------------

void ChatServer::on_open(crow::websocket::connection& conn) {
    std::lock_guard<std::mutex> lock(mutex_);
    clients_.push_back({&conn, ""});
    std::cout << ">> New connection (waiting for nickname)" << std::endl;
}

void ChatServer::on_close(crow::websocket::connection& conn,
                           const std::string& /*reason*/) {
    std::string nickname;
    {
        std::lock_guard<std::mutex> lock(mutex_);
        auto it = std::find_if(clients_.begin(), clients_.end(),
            [&](const ClientSession& s){ return s.conn == &conn; });
        if (it != clients_.end()) {
            nickname = it->nickname;
            clients_.erase(it);
        }
    }

    if (!nickname.empty()) {
        std::cout << ">> " << nickname << " left." << std::endl;
        json msg = {{"type", "system"}, {"text", nickname + " has left"}};
        broadcast(msg.dump());
    } else {
        std::cout << ">> Anonymous connection closed." << std::endl;
    }
}

void ChatServer::on_message(crow::websocket::connection& conn,
                             const std::string& data, bool /*is_binary*/) {
    // Parse — discard malformed messages silently
    json parsed = json::parse(data, nullptr, /*allow_exceptions=*/false);
    if (parsed.is_discarded()) return;

    const std::string type = parsed.value("type", "");

    // --- Join ---
    if (type == "join") {
        const std::string nick = parsed.value("nickname", "");
        if (nick.empty()) return;

        {
            std::lock_guard<std::mutex> lock(mutex_);

            // Check uniqueness
            bool taken = std::any_of(clients_.begin(), clients_.end(),
                [&](const ClientSession& s){ return s.nickname == nick; });

            if (taken) {
                json err = {{"type", "error"},
                            {"text", "Nickname '" + nick + "' is already in use"}};
                conn.send_text(err.dump());
                return;
            }

            // Assign nickname
            ClientSession* session = find_session(&conn);
            if (session) session->nickname = nick;
        }

        std::cout << ">> " << nick << " joined." << std::endl;
        json msg = {{"type", "system"}, {"text", nick + " has joined"}};
        broadcast(msg.dump());
    }

    // --- Chat ---
    else if (type == "chat") {
        const std::string text = parsed.value("text", "");
        if (text.empty()) return;

        std::string nick;
        {
            std::lock_guard<std::mutex> lock(mutex_);
            ClientSession* session = find_session(&conn);
            if (!session || !session->has_joined()) return;
            nick = session->nickname;
        }

        std::cout << "[" << nick << "]: " << text << std::endl;
        json msg = {{"type", "chat"}, {"nickname", nick}, {"text", text}};
        broadcast(msg.dump());
    }
}

// ---------------------------------------------------------------------------
// Private — utilities
// ---------------------------------------------------------------------------

void ChatServer::broadcast(const std::string& payload) {
    std::lock_guard<std::mutex> lock(mutex_);
    for (auto& session : clients_) {
        if (session.has_joined()) {
            session.conn->send_text(payload);
        }
    }
}

ClientSession* ChatServer::find_session(crow::websocket::connection* conn) {
    // Caller must already hold mutex_
    auto it = std::find_if(clients_.begin(), clients_.end(),
        [conn](const ClientSession& s){ return s.conn == conn; });
    return (it != clients_.end()) ? &(*it) : nullptr;
}
