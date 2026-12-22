# The service listening, so another device can reach it. The services here
# are opened without relays, so that running the suite reaches nobody and
# pays for nothing. Whether a device relays when nobody has said is its own
# scenario, at the end.

Feature: Listening for other devices

  Scenario: A service listens as the device it is
    When a service is opened somewhere new
    Then it is listening
    And it is listening as the device it says it is

  Scenario: A service says where it can be reached
    When a service is opened somewhere new
    Then it says at least one address it can be reached at

  Scenario: Opening the same state again listens as the same device
    Given a service was opened somewhere new
    When a service is opened on the same state again
    Then it is listening as the device it says it is
    And it is the same device as before

  Scenario: Two services at once do not collide
    Given a service was opened somewhere new
    When a service is opened somewhere else
    Then the two are listening at different addresses

  # Without a relay a device reaches only what is on its own network, and
  # is found only at an address it gave, which stops being true as soon as
  # it joins a different network. That is right for a test and wrong for a
  # person, so relaying is what happens unless something says otherwise.
  Scenario: A device relays unless it is told not to
    When nobody has said whether to relay
    Then this device relays
