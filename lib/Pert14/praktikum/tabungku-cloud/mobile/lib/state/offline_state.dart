import 'package:flutter/foundation.dart';

/// Timestamp of the most recent response served from the offline cache.
final ValueNotifier<DateTime?> statusOffline = ValueNotifier<DateTime?>(null);
