import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'local_progress_store.dart';

final localProgressProvider = Provider<LocalProgressStore>(
  (ref) => LocalProgressStore(),
);
