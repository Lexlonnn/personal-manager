import 'package:flutter_riverpod/legacy.dart';

/// Whether the Secure Area has been unlocked in this session.
final secureAreaUnlockedProvider = StateProvider<bool>((ref) => false);

/// Whether PIN is being changed (used in settings flow).
final pinChangeInProgressProvider = StateProvider<bool>((ref) => false);
