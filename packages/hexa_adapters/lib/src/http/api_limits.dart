/// The ranges the API accepts, for the progress and for the results.
abstract final class ApiLimits {
  /// The most stars a level may carry.
  static const int maxStars = 3;

  /// The biggest score the server stores (a signed 32-bit integer).
  static const int maxPoints = 2147483647;

  /// [points] brought inside the range.
  static int points(int points) => points.clamp(0, maxPoints);

  /// [stars] brought inside the range.
  static int stars(int stars) => stars.clamp(0, maxStars);
}
