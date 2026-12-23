# Apps reach the service through a local socket: JSON lines on a control
# connection, and a connection of its own for each stream, whose bytes it
# carries unchanged once it is open.

Feature: The service's socket

  Scenario: A client asks which device this is
    Given a device serving its socket
    When a client asks which device it is
    Then it is told the device's id and name

  Scenario: Two devices pair through their sockets
    Given a device serving its socket
    And another device serving its socket
    When a client of the second pairs with an invitation a client of the first asked for
    Then a client of the first watching the devices sees the second
    And a client of the second watching the devices sees the first online

  Scenario: A client pings a paired device
    Given two paired devices serving their sockets
    When a client of the second pings the first
    Then it is told how long the ping took and that it came directly

  Scenario: Apps on two devices talk over a stream
    Given two paired devices serving their sockets
    And a "notes" client of the first is listening for "echo/1" and echoes
    When a "notes" client of the second opens a stream to "echo/1" on the first and says "hello"
    Then it hears back "hello"

  Scenario: A caller the service does not allow is not answered
    Given a device serving its socket to nobody
    When a client asks which device it is
    Then the connection is closed without an answer

  Scenario: A client forgets a device, and the other device's client hears it
    Given two paired devices serving their sockets
    And a client of the second is watching the devices, which show the first online
    When a client of the first forgets the second
    Then the client of the second hears that the first forgot it
