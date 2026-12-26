import 'package:material_ui/material_ui.dart';

import 'ui/theme/mac_theme.dart';

void main() {
  runApp(const BeibeiBootstrapApp());
}

class BeibeiBootstrapApp extends StatelessWidget {
  const BeibeiBootstrapApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '贝贝单词',
      debugShowCheckedModeBanner: false,
      theme: buildMacTheme(),
      home: Scaffold(
        body: Center(
          child: Text(
            '贝贝单词',
            style: Theme.of(context).textTheme.displayMedium,
          ),
        ),
      ),
    );
  }
}
