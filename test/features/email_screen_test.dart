import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phoebe/data/db/database.dart';
import 'package:phoebe/data/email/mail_source.dart';
import 'package:phoebe/features/email/email_screen.dart';
import 'package:phoebe/providers.dart';
import 'package:phoebe/ui/theme/theme.dart';

import '../data/email_sync_test.dart' show FakeMail, MemPassword, fixture;

void main() {
  testWidgets('connect with a wrong password, then a right one, and see it work', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final PhoebeDatabase db = PhoebeDatabase(NativeDatabase.memory());
    final FakeMail mail = FakeMail()..problem = const MailProblem('The address or app password was refused.', wrongPassword: true);
    final MemPassword password = MemPassword();
    Future<void> settle() async {
      for (int i = 0; i < 8; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await tester.pumpWidget(ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(() => 1798180000000),
        mailPasswordProvider.overrideWithValue(password),
        mailSourceProvider.overrideWithValue(() => mail),
      ],
      child: MaterialApp(theme: buildPhoebeTheme(), home: const EmailScreen()),
    ));
    await settle();
    await tester.enterText(find.byType(TextField).at(0), 'me@gmail.com');
    await tester.enterText(find.byType(TextField).at(1), 'abcd efgh');
    expect(tester.widget<TextField>(find.byType(TextField).at(1)).obscureText, isTrue);
    await tester.tap(find.text('Connect'));
    await settle();
    expect(find.textContaining('refused'), findsOneWidget);
    expect(password.value, isNull);

    mail
      ..problem = null
      ..box[5] = AlertMail(uid: 5, from: 'alerts@hdfcbank.bank.in', subject: 's', sentAt: 1798000000000, text: fixture('email.hdfc.upi_account.v1'));
    await tester.tap(find.text('Connect'));
    await settle();
    expect(find.text('Read 1 alert.'), findsOneWidget);
    expect(find.text('me@gmail.com'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);

    await tester.tap(find.text('Disconnect'));
    await settle();
    expect(find.text('Connect'), findsOneWidget);
    expect(password.value, isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump(const Duration(milliseconds: 50));
  });
}
