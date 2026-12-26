import 'package:material_ui/material_ui.dart';

import '../../state/app_state.dart';

class StatsPage extends StatelessWidget {
  const StatsPage({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('学习统计')),
      body: const Center(child: Text('详细统计将在下一阶段接入')),
    );
  }
}
