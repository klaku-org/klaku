# Two devices agreeing to trust each other. One makes an invitation and
# hands it over by whatever means people already have (a message, a QR
# code, reading it aloud) and the other pairs with it. An invitation pairs
# one device, once, within its time; a device's id alone pairs nobody.
#
# The services here are opened without relays and pair over the machine
# the suite is running on.

Feature: Pairing two devices

  Scenario: A device can make an invitation
    Given a device
    When it makes an invitation
    Then the invitation says how to reach it

  Scenario: Pairing with an invitation pairs both devices
    Given a device
    And another device
    When the second pairs with the first's invitation
    Then the first lists the second as a device it knows
    And the second lists the first as a device it knows

  Scenario: A paired device is shown by name
    Given a device called "laptop"
    And another device called "desktop"
    When the second pairs with the first's invitation
    Then the second lists a device called "laptop"
    And the first lists a device called "desktop"

  Scenario: A pairing outlives both devices being closed
    Given a device
    And another device
    And the second has paired with the first's invitation
    When both devices are closed and opened again
    Then the first lists the second as a device it knows
    And the second lists the first as a device it knows

  Scenario: Pairing again with a device already known changes nothing
    Given a device
    And another device
    And the second has paired with the first's invitation
    When the second pairs with a new invitation from the first
    Then the second lists the first once

  Scenario: Pairing with an invitation nobody is listening for is reported
    Given a device
    And an invitation from a device that has gone
    When it pairs with that invitation
    Then it reports the device cannot be reached
    And it knows no devices

  Scenario: Something that is not an invitation is refused
    Given a device
    When it pairs with "hello"
    Then it reports that is not an invitation
    And it knows no devices

  Scenario: A device that has paired with nobody knows nobody
    Given a device
    Then it knows no devices

  # Whoever saw a ticket go by, in a chat or over a shoulder, could use it
  # once it has done its job.
  Scenario: An invitation pairs only once
    Given a device
    And another device
    And the second has paired with the first's invitation
    And a third device
    When the third pairs with that same invitation
    Then it reports the pairing was refused
    And the third knows no devices
    And the first does not list the third

  Scenario: A used invitation is refused while another is open
    Given a device
    And another device
    And the second has paired with the first's invitation
    And the first has made another invitation
    And a third device
    When the third pairs with the invitation the second used
    Then it reports the pairing was refused
    And the first does not list the third

  Scenario: An invitation past its time is refused
    Given a device
    And another device
    And the first made an invitation good for one second
    When the second pairs with it two seconds later
    Then it reports the pairing was refused
    And the second knows no devices
