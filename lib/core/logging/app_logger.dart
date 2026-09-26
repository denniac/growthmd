import 'package:logger/logger.dart';

/// Application-wide logger.
///
/// A single instance is shared so that log output is filtered and formatted
/// consistently. Feature code must import this instead of declaring its own
/// `Logger`, which previously produced one global per file.
final Logger logger = Logger(printer: PrettyPrinter(), level: Level.debug);
