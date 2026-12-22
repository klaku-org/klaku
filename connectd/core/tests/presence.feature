# Whether each paired device is online: whether a connection to it is open
# right now. Each device keeps one open to every device it is paired with,
# so a device that goes away is seen to have gone, and one that comes back
# is seen as soon as either dials.

Feature: Seeing which devices are online

  Scenario: Paired devices see each other online
    Given two paired devices
    Then the first sees the second online
    And the second sees the first online

  Scenario: A device that closes is seen to have gone
    Given two paired devices
    And the first sees the second online
    When the second is closed
    Then the first sees the second offline

  Scenario: A device that opens again is seen again
    Given two paired devices
    And the first sees the second online
    When the second is closed and opened again
    Then the first sees the second online
    And the second sees the first online

  # Each device binds a new port when it opens, so once both have opened
  # again neither is where the other remembers it. With hosted relays the
  # name servers say where each now is; without them nothing does, which is
  # the open decision on finding a device again in `connectd/todo.md`.
  @todo
  Scenario: Both devices opening again still see each other
    Given two paired devices
    When both devices are closed and opened again
    Then the first sees the second online
    And the second sees the first online
