# A ping: a few bytes to a paired device and back, timed. It is how a
# person checks that two devices really reach each other, and whether
# directly or through a relay.

Feature: Pinging a paired device

  Scenario: A paired device answers a ping
    Given two paired devices
    When the second pings the first
    Then the ping came back
    And it came directly

  Scenario: A ping works both ways
    Given two paired devices
    When the first pings the second
    Then the ping came back

  Scenario: Pinging a device it has not paired with is reported
    Given two devices that have not paired
    When the second pings the first
    Then it reports it has not paired with that device

  Scenario: Pinging a device that has gone is reported
    Given two paired devices
    And the first has been closed
    When the second pings the first
    Then it reports the device cannot be reached
