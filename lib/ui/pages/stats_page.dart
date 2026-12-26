import 'package:material_ui/material_ui.dart';

import '../../state/app_state.dart';
import '../theme/mac_theme.dart';

class StatsPage extends StatelessWidget {
  const StatsPage({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('学习数据')),
      body: AnimatedBuilder(
        animation: state,
        builder: (context, _) {
          final s = state.stats;
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            children: [
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(28),
                  gradient: const LinearGradient(
                    colors: [Color(0xFF17213B), Color(0xFF293D76)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.auto_awesome_rounded,
                            color: Color(0xFFBFD9FF), size: 18),
                        SizedBox(width: 8),
                        Text(
                          '专注花掉的每一分钟都算数',
                          style: TextStyle(
                              color: Color(0xFFBFD9FF),
                              fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Text(
                      s.formattedDuration,
                      key: const Key('statDuration'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const Text('累计背词时长',
                        style: TextStyle(color: Color(0xFFC9D5EB))),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.32,
                children: [
                  _StatCard(
                    key: const Key('statLearned'),
                    icon: Icons.auto_stories_rounded,
                    color: MacColors.blue,
                    value: '${s.learnedWords}',
                    label: '已背单词（去重）',
                    hint: '开始学习过的不同单词数',
                  ),
                  _StatCard(
                    key: const Key('statReviewed'),
                    icon: Icons.replay_circle_filled_rounded,
                    color: MacColors.green,
                    value: '${s.reviewCount}',
                    label: '累计复习单词',
                    hint: '完成复习并评分的次数',
                  ),
                  _StatCard(
                    key: const Key('statTotal'),
                    icon: Icons.bolt_rounded,
                    color: MacColors.orange,
                    value: '${s.totalReviews}',
                    label: '累计背词次数',
                    hint: '新学与复习的评分总次数',
                  ),
                  _StatCard(
                    key: const Key('statStreak'),
                    icon: Icons.local_fire_department_rounded,
                    color: MacColors.red,
                    value: '${state.streak} 天',
                    label: '连续签到',
                    hint: state.signedToday ? '今天已签到' : '今天还没签到',
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: MacColors.surface,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.info_outline_rounded,
                        color: MacColors.blue, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '当前词书：${state.bookTitle}。待复习 ${state.dueCount} 个，尚可新学 ${state.newAvailable} 个。统计来自本机学习记录，卸载应用或清除数据后会重置。',
                        style: const TextStyle(
                            color: MacColors.secondary,
                            height: 1.6,
                            fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    super.key,
    required this.icon,
    required this.color,
    required this.value,
    required this.label,
    required this.hint,
  });
  final IconData icon;
  final Color color;
  final String value;
  final String label;
  final String hint;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: softCard(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const Spacer(),
              Flexible(
                child: Text(
                  hint,
                  textAlign: TextAlign.right,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: MacColors.secondary, fontSize: 10, height: 1.3),
                ),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  style: const TextStyle(
                      fontSize: 29, fontWeight: FontWeight.w800),
                ),
              ),
              Text(label,
                  style: const TextStyle(
                      color: MacColors.secondary, fontSize: 13)),
            ],
          ),
        ],
      ),
    );
  }
}
