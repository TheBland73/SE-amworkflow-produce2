import 'package:material_ui/material_ui.dart';

import '../../state/app_state.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('设置')),
      body: const Center(child: Text('完整设置将在下一阶段接入')),
    );
  }
}
