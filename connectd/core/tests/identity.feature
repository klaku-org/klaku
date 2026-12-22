# A device's key is the one thing Klaku cannot make again. A key that is
# lost takes every pairing with it, because a pairing is other devices
# agreeing to trust this key.

Feature: Which device this is

  Scenario: A service knows which device it is
    When a service is opened somewhere new
    Then it says which device it is

  Scenario: Opening the same state again is the same device
    Given a service was opened somewhere new
    When a service is opened on the same state again
    Then it is the same device as before

  Scenario: A different state folder is a different device
    Given a service was opened somewhere new
    When a service is opened somewhere else
    Then it is a different device

  Scenario: Opening somewhere new makes a key
    When a service is opened somewhere new
    Then a key is kept in its state

  # The key is a secret, and a file readable by everyone on the machine is
  # a secret anyone on the machine can be.
  Scenario: Only its owner can read the key
    When a service is opened somewhere new
    Then only its owner can read the key

  # The one thing that must not happen quietly. Making a new key would let
  # the service open, and every device paired with this one would then be
  # paired with a device that no longer exists, with nothing said at the
  # moment nothing is yet wrong enough to notice.
  Scenario: A key that cannot be read is reported, not replaced
    Given a service was opened somewhere new
    And its key has been damaged
    When a service is opened on the same state again
    Then it refuses to open
    And the damaged key is still there
