import 'package:flutter_riverpod/legacy.dart';

import 'app_store.dart';

final appStoreProvider = ChangeNotifierProvider<AppStore>((ref) {
  return AppStore();
});
