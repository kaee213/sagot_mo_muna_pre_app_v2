import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sagot_mo_muna_pre/core/theme.dart';
import 'package:sagot_mo_muna_pre/data/models.dart';
import 'package:sagot_mo_muna_pre/ui/common/widgets.dart';

void main() {
  testWidgets('Avatar shows initials', (tester) async {
    const user = AppUser(
      id: 'ced',
      name: 'Ced Gethan',
      username: '@ced',
      avatarColor: 0xFF184830,
      isCurrentUser: true,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(body: Avatar(user: user)),
      ),
    );

    expect(find.text('CG'), findsOneWidget);
  });
}
