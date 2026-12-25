A Go-based Internet Relay Chat (IRC)-style server that uses **gRPC bidirectional streaming over HTTP/2** for persistent, two-way communication with clients.

## Goals
- Provide a persistent gRPC connection for each connected client.
- Support sending commands and receiving server events over a single bidirectional stream.
- Manage connected users and chat channels.
- Route channel and private messages to the appropriate connected clients.
- Keep transport, IRC domain logic, and application startup concerns separate.
- Leave room for multiple server instances and durable message history in later iterations.

## Planned functionality

### Client connections and registration

- Accept client connections through a gRPC service.
- Associate a session with a registered nickname and username.
- Reject invalid registrations and nicknames that are already in use.
- Detect stream termination and clean up the disconnected user's session.
- Support TLS for encrypted client-to-server connections in deployed environments.

### Channels

- Join and leave channels, for example `#general`.
- Track channel membership.
- Notify channel members when users join or leave.
- Prevent delivery of channel messages to users who are not members.

### Messaging

- Send messages to a channel.
- Send a private message to another connected user.
- Fan out a message to the relevant recipients' active streams.
- Return structured errors for invalid commands, missing channels, unknown users, and permission failures.

### Server lifecycle and reliability

- Configure the listening address through flags or configuration.
- Handle graceful shutdown and close active streams.
- Use bounded per-client outbound queues so a slow client cannot cause unbounded memory growth.
- Log connection, registration, membership, and error events without logging message contents by default.

## Architecture

```text
                    gRPC over HTTP/2
       +------------------------------------------+
       |                                          |
+--------------+                           +--------------+
| IRC Client A |<==== bidirectional stream ====>|              |
+--------------+                           |              |
                                           |  gRPC Server |
+--------------+                           |              |
| IRC Client B |<==== bidirectional stream ====>|              |
+--------------+                           +------+-------+
```

Each client maintains a long-lived bidirectional stream. The client sends requests on that stream; the server reads them, applies the relevant operation, and sends responses or events back on the same stream.

The server should not let multiple goroutines write concurrently to the same gRPC stream. A typical implementation uses one receive loop and one send loop per connection, with a channel or queue between the application logic and the send loop.

## Protocol shape

The service can expose one bidirectional RPC:

```protobuf
service IRCService {
  rpc Connect(stream ClientMessage) returns (stream ServerMessage);
}
```

The message types should use `oneof` fields to represent commands and events, rather than encoding every operation as an unstructured string. For example, client messages can include registration, join, part, channel message, and private message requests. Server messages can include registration success, message delivery, user join/part notifications, and structured errors.

The `.proto` file is the source of truth for the wire contract. Generated Go code should be committed or generated as part of the build, according to the project's chosen workflow.

## Requirements

Install the following tools:

- A supported Go toolchain (use the version declared in `go.mod`).
- Protocol Buffers compiler (`protoc`).
- Go Protocol Buffers generator: `protoc-gen-go`.
- Go gRPC generator: `protoc-gen-go-grpc`.

Install the Go generators:

```bash
go install google.golang.org/protobuf/cmd/protoc-gen-go@latest
go install google.golang.org/grpc/cmd/protoc-gen-go-grpc@latest
```

Make sure the directory containing Go-installed binaries is on your `PATH` (commonly `$(go env GOPATH)/bin`).

Install the Protocol Buffers compiler using your operating system's package manager or the official Protocol Buffers installation instructions.

## Setup

### 1. Clone the repository

```bash
git clone <repository-url>
cd <repository-directory>
```

### 2. Initialise the Go module

If the repository does not already contain a `go.mod` file:

```bash
go mod init <module-path>
```

Replace `<module-path>` with the module path you intend to use, such as your repository's Git URL.

### 3. Add the gRPC dependencies

```bash
go get google.golang.org/grpc
go get google.golang.org/protobuf
```

### 4. Generate the Go protocol bindings

The `.proto` file must declare appropriate `go_package` metadata. For example:

```protobuf
option go_package = "example.com/your-module/gen/irc/v1;ircv1";
```

Then generate the Go message and gRPC service code from the repository root (adjust the paths if the proto file is located elsewhere):

```bash
protoc \
  --proto_path=proto \
  --go_out=. \
  --go_opt=module=example.com/your-module \
  --go-grpc_out=. \
  --go-grpc_opt=module=example.com/your-module \
  proto/irc/v1/irc.proto
```

Replace `example.com/your-module` with the module path from `go.mod`. The `module` options make the generated files land under the matching `gen/` directory when the `go_package` option uses that module path.

### 5. Resolve dependencies and build

```bash
go mod tidy
go build ./...
```

### 6. Run the server

Once the server executable and configuration are implemented, the intended invocation is:

```bash
go run ./cmd/irc-server --listen :50051
```

The server listens for gRPC clients on port `50051`. Use TLS certificates and keys for non-local deployments; do not expose an unauthenticated plaintext listener to an untrusted network.

## Example client interaction

A client session is expected to follow this general sequence:

1. Open the `Connect` bidirectional stream.
2. Send a registration request with a nickname and username.
3. Wait for a registration-success response.
4. Send a join request for `#general`.
5. Send channel or private messages.
6. Receive chat messages and membership events from the server.
7. Close the stream when disconnecting.

Example conceptual exchange:

```text
Client -> Server: Register(nickname="alice", username="alice")
Server -> Client: Welcome(nickname="alice")

Client -> Server: Join(channel="#general")
Server -> Client: Joined(channel="#general")

Client -> Server: SendMessage(channel="#general", content="Hello!")
Server -> Client: Message(channel="#general", sender="alice", content="Hello!")
```

This is a conceptual exchange, not a literal text wire protocol: the actual stream carries Protocol Buffers messages.

## Testing

The project includes unit tests for the domain packages and integration tests for the gRPC service.

Run tests with:

```bash
go test ./...
```

Run the race detector during development:

```bash
go test -race ./...
```
## Scope and non-goals

The initial server is an IRC-inspired chat service using a gRPC API. It is **not automatically compatible with existing IRC clients**: traditional IRC clients expect the IRC text protocol over TCP (usually with TLS), not this Protocol Buffers service. Supporting standard IRC clients would require an additional IRC-protocol listener or gateway that translates between IRC commands and the internal server operations.

A browser client also cannot generally use native gRPC directly; it would need gRPC-Web with a compatible proxy or a separate WebSocket gateway.

## Future enhancements

- Channel operators and permissions.
- Channel topics and user lists.
- Message history and persistence.
- Authentication tokens and account registration.
- Heartbeats, keepalives, and reconnect support.
- Multi-server federation or distributed message routing.
- Metrics, tracing, and health-check endpoints.
- An optional traditional IRC TCP gateway.
