# Logging contracts

`LoggerBase.log` is synchronous and best effort. Subclasses override
`log` and inherit `debug`, `info` and `warning`. The analyzer flags overrides
of these three methods through `@nonVirtual`. A class that uses
`implements LoggerBase` supplies all four methods itself.

`LogRecord` captures UTC time and a shallow immutable snapshot of
scalar context. Unsupported values are ignored without converting them to
text. The caller still controls the content of strings.

`LogAppender` receives records synchronously and may add a severity filter.
An SDK appender handles failures from any asynchronous work it starts.

`StackTrace` describes an explicitly supplied stack, typically from a catch
clause. Caller location and request correlation are separate concerns.

Features receive a write capability. Only the composition root connects
destinations. An inspector should receive its own filtered source. Use typed
feature contracts for cross-module behavior.

A successful return from a logger call does not confirm durable delivery.
Keep synchronous work short, bound queued work and avoid sending failures
back through the same destination. Before persisting a record rebuild it
from approved values. A scalar string can still contain private information.
Apply size, expiry and overload policies before admitting an event to a
journal. Never forward an arbitrary message, context or stack to storage.
Only the resource owner may close a connection after borrowers finish.
