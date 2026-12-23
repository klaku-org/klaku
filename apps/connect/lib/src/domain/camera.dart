/// Why the camera cannot scan a code.
enum CameraProblem {
  /// The person has not let the app use it.
  denied,

  /// The device has none to scan with.
  unsupported,

  /// It did not start.
  failed,
}
