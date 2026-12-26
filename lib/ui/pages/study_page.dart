import 'package:material_ui/material_ui.dart';

import '../../state/app_state.dart';

class StudyPage extends StatelessWidget {
  const StudyPage({
    super.key,
    required this.state,
    this.isReview = false,
  });

  final AppState state;
  final bool isReview;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(isReview ? '复习' : '学习')),
      body: const Center(child: Text('学习流程将在下一阶段接入')),
    );
  }
}
