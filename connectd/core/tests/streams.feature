# Apps on two paired devices talking over a stream of their own: one app
# opens a stream to a protocol it names, and the same app on the other
# device, listening for that protocol, takes it.

Feature: Streams between apps

  Scenario: A stream reaches the app listening for it
    Given two paired devices
    And the first's "notes" app is listening for "echo/1"
    When the second's "notes" app opens a stream to "echo/1" on the first and says "hello"
    Then the first's app hears "hello" from the second
    And the second's app hears back "hello"

  Scenario: A stream nobody is listening for is closed
    Given two paired devices
    When the second's "notes" app opens a stream to "echo/1" on the first and says "hello"
    Then the stream is closed without an answer

  Scenario: A stream for another app's protocol is not taken
    Given two paired devices
    And the first's "files" app is listening for "echo/1"
    When the second's "notes" app opens a stream to "echo/1" on the first and says "hello"
    Then the stream is closed without an answer

  Scenario: Opening a stream to a device it has not paired with is reported
    Given two devices that have not paired
    When the second's "notes" app opens a stream to "echo/1" on the first
    Then it reports it has not paired with that device
