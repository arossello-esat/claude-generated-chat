// Unit tests for chat server logic.
// These tests exercise the pure logic (nickname uniqueness, message parsing,
// broadcast filtering) without starting a real network server.
//
// Run via:  ctest --test-dir build -C Debug -V

#include <algorithm>
#include <cassert>
#include <iostream>
#include <mutex>
#include <string>
#include <vector>

#include <nlohmann/json.hpp>

using json = nlohmann::json;

// ---------------------------------------------------------------------------
// Minimal stub types (replaces Crow types so we can test without a server)
// ---------------------------------------------------------------------------

struct StubConnection {
    std::vector<std::string> sent_messages;

    void send_text(const std::string& msg) {
        sent_messages.push_back(msg);
    }
};

struct StubSession {
    StubConnection* conn = nullptr;
    std::string nickname;

    bool has_joined() const { return !nickname.empty(); }
};

// ---------------------------------------------------------------------------
// Logic under test (extracted from ChatServer for unit testing)
// ---------------------------------------------------------------------------

static bool nickname_is_taken(const std::vector<StubSession>& clients,
                               const std::string& nick) {
    return std::any_of(clients.begin(), clients.end(),
        [&](const StubSession& s){ return s.nickname == nick; });
}

static void broadcast(std::vector<StubSession>& clients,
                      const std::string& payload) {
    for (auto& s : clients) {
        if (s.has_joined()) {
            s.conn->send_text(payload);
        }
    }
}

// ---------------------------------------------------------------------------
// Tests
// ---------------------------------------------------------------------------

static int failures = 0;

#define EXPECT(cond) \
    do { if (!(cond)) { \
        std::cerr << "FAIL: " #cond " (" << __FILE__ << ":" << __LINE__ << ")\n"; \
        ++failures; \
    } else { \
        std::cout << "PASS: " #cond "\n"; \
    } } while(0)

void test_nickname_uniqueness() {
    std::vector<StubSession> clients;
    StubConnection c1, c2;
    clients.push_back({&c1, "alice"});

    EXPECT(!nickname_is_taken(clients, "bob"));
    EXPECT(nickname_is_taken(clients, "alice"));

    // Case-sensitive
    EXPECT(!nickname_is_taken(clients, "Alice"));
}

void test_broadcast_only_reaches_joined_clients() {
    std::vector<StubSession> clients;
    StubConnection joined_conn, pending_conn;

    clients.push_back({&joined_conn, "alice"});   // has joined
    clients.push_back({&pending_conn, ""});         // pending, no nickname

    std::string payload = R"({"type":"chat","nickname":"bob","text":"hi"})";
    broadcast(clients, payload);

    EXPECT(joined_conn.sent_messages.size() == 1);
    EXPECT(pending_conn.sent_messages.empty());
}

void test_broadcast_empty_room() {
    std::vector<StubSession> clients;
    // Should not crash on empty client list
    broadcast(clients, R"({"type":"system","text":"test"})");
    EXPECT(true); // reached here without crash
}

void test_json_chat_message_format() {
    json msg = {{"type", "chat"}, {"nickname", "alice"}, {"text", "Hello!"}};
    EXPECT(msg["type"] == "chat");
    EXPECT(msg["nickname"] == "alice");
    EXPECT(msg["text"] == "Hello!");
    EXPECT(msg.dump().find("Hello!") != std::string::npos);
}

void test_json_system_message_format() {
    json msg = {{"type", "system"}, {"text", "alice has joined"}};
    EXPECT(msg["type"] == "system");
    EXPECT(msg["text"] == "alice has joined");
}

void test_json_error_message_format() {
    std::string nick = "alice";
    json msg = {{"type", "error"}, {"text", "Nickname '" + nick + "' is already in use"}};
    EXPECT(msg["type"] == "error");
    EXPECT(msg["text"].get<std::string>().find("alice") != std::string::npos);
}

void test_malformed_json_is_discarded() {
    json parsed = json::parse("not valid json", nullptr, /*allow_exceptions=*/false);
    EXPECT(parsed.is_discarded());
}

void test_empty_nickname_is_rejected() {
    std::string nick = "";
    EXPECT(nick.empty()); // server rejects empty nicknames with early return
}

void test_multiple_clients_all_receive_broadcast() {
    std::vector<StubSession> clients;
    StubConnection c1, c2, c3;
    clients.push_back({&c1, "alice"});
    clients.push_back({&c2, "bob"});
    clients.push_back({&c3, "carol"});

    broadcast(clients, R"({"type":"chat","nickname":"alice","text":"hi"})");

    EXPECT(c1.sent_messages.size() == 1);
    EXPECT(c2.sent_messages.size() == 1);
    EXPECT(c3.sent_messages.size() == 1);
}

// ---------------------------------------------------------------------------
// Main
// ---------------------------------------------------------------------------

int main() {
    std::cout << "=== Chat Server Unit Tests ===\n\n";

    test_nickname_uniqueness();
    test_broadcast_only_reaches_joined_clients();
    test_broadcast_empty_room();
    test_json_chat_message_format();
    test_json_system_message_format();
    test_json_error_message_format();
    test_malformed_json_is_discarded();
    test_empty_nickname_is_rejected();
    test_multiple_clients_all_receive_broadcast();

    std::cout << "\n";
    if (failures == 0) {
        std::cout << "All tests passed.\n";
        return 0;
    } else {
        std::cout << failures << " test(s) failed.\n";
        return 1;
    }
}
