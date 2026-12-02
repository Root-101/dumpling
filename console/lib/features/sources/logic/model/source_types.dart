/// The kinds of source the service knows. [postgres] and [dumpling] work
/// today; the others show as coming soon
abstract class SourceTypes {
  static const String postgres = 'postgres';

  /// The export of the workspace it is in: nothing to connect to
  static const String dumpling = 'dumpling';
}
