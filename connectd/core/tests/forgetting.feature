# Forgetting a paired device. Nothing is kept of it, so it is a stranger
# again: its connections are refused as not paired, which it takes as being
# forgotten and forgets this device in turn, at once if it is online and
# when it next dials if not. Pairing again takes a new invitation, as with
# any device.

Feature: Forgetting a device

  Scenario: A device forgets another
    Given two paired devices
    When the first forgets the second
    Then the first knows no devices

  Scenario: A device online when it is forgotten forgets in turn
    Given two paired devices
    And the first sees the second online
    When the first forgets the second
    Then the second knows no devices
    And the second hears that the first forgot it

  Scenario: A device offline when it is forgotten forgets once it is back
    Given two paired devices
    And the first sees the second online
    And the second has been closed
    When the first forgets the second
    And the second is opened again
    Then the second knows no devices

  Scenario: Forgetting a device it has not paired with is reported
    Given two devices that have not paired
    When the first forgets the second
    Then it reports it has not paired with that device

  Scenario: A forgotten device can pair again
    Given two paired devices
    And the first sees the second online
    And the first has forgotten the second
    And the second knows no devices
    When the second pairs with a new invitation from the first
    Then the first sees the second online
    And the second sees the first online

  # The device that answers a pairing writes it down before the other has,
  # so dialling back too soon would be refused as a stranger, which reads as
  # being forgotten.
  Scenario: A new pairing is not taken for being forgotten
    Given two paired devices
    Then the first sees the second online
    And the second sees the first online
    And each still knows the other
