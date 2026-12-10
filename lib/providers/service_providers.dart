import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/services/book_registration_service.dart';
import 'database_provider.dart';

final bookRegistrationServiceProvider = FutureProvider<BookRegistrationService>(
  (ref) async {
    final db = await ref.watch(databaseProvider.future);

    return BookRegistrationService(db);
  },
);
