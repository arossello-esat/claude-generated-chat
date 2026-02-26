# WebSocket Protocol

All messages are JSON text frames over WebSocket at `ws://host:8080/ws`.

## Client → Server

### Join (first message after connecting)
```json
{ "type": "join", "nickname": "alice" }
```
- Must be sent before any chat messages
- Nickname must be non-empty and unique among currently connected clients
- If nickname is taken, server responds with an `error` message and the client remains unjoinable

### Chat
```json
{ "type": "chat", "text": "Hello everyone!" }
```
- Ignored if client has not yet joined (no nickname set)
- `text` must be non-empty

## Server → Client

### Chat broadcast
```json
{ "type": "chat", "nickname": "alice", "text": "Hello everyone!" }
```
Sent to all joined clients when any joined client sends a chat message.

### System notification
```json
{ "type": "system", "text": "alice has joined" }
{ "type": "system", "text": "alice has left" }
```
Sent to all joined clients on join/leave events.

### Error
```json
{ "type": "error", "text": "Nickname 'alice' is already in use" }
```
Sent only to the client that triggered the error. Does not disconnect the client.

## Server stdout

Every event is also printed to the server terminal:
```
>> New connection (waiting for nickname)
>> alice joined.
[alice]: Hello everyone!
>> alice left.
```
