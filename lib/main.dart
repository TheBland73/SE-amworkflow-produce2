import 'package:material_ui/material_ui.dart';

import 'data/app_database.dart';
import 'state/app_state.dart';
import 'ui/pages/home_page.dart';
import 'ui/pages/login_page.dart';
import 'ui/theme/mac_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final database = AppDatabase();
  await database.openAndSeed();
  final state = AppState(WordRepository(database));
  await state.init();
  runApp(BeibeiApp(state: state));
}

class BeibeiApp extends StatelessWidget {
  const BeibeiApp({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '贝贝单词',
      debugShowCheckedModeBanner: false,
      theme: buildMacTheme(),
      home: AnimatedBuilder(
        animation: state,
        builder: (context, _) {
          return state.user == null
              ? LoginPage(state: state)
              : HomePage(state: state);
        },
      ),
    );
  }
}
