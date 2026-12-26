import 'package:material_ui/material_ui.dart';

import '../../state/app_state.dart';
import '../theme/mac_theme.dart';
import 'settings_page.dart';
import 'stats_page.dart';
import 'study_page.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key, required this.state});
  final AppState state;

  Future<void> _signIn(BuildContext context) async {
    final result = await state.signIn();
    if (!context.mounted) return;
    final text = result.alreadySigned
        ? '今天已经签到啦，已连续 ${result.streak} 天'
        : '签到成功！已连续 ${result.streak} 天';
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  void _openStudy(BuildContext context, {required bool review}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StudyPage(state: state, isReview: review),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final now = state.now;
    final date = '${now.month} 月 ${now.day} 日';
    final daily = state.dailyWord;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(22, 18, 22, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Hi，${state.user?.nickname ?? '同学'}',
                                style: theme.textTheme.headlineMedium,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '$date · 今天也慢慢来',
                                style:
                                    const TextStyle(color: MacColors.secondary),
                              ),
                            ],
                          ),
                        ),
                        _RoundIcon(
                          tooltip: '学习统计',
                          icon: Icons.insights_rounded,
                          color: MacColors.indigo,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                                builder: (_) => StatsPage(state: state)),
                          ),
                        ),
                        const SizedBox(width: 8),
                        _RoundIcon(
                          tooltip: '设置',
                          icon: Icons.tune_rounded,
                          color: MacColors.ink,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                                builder: (_) => SettingsPage(state: state)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: softCard(),
                      child: Row(
                        children: [
                          Container(
                            width: 54,
                            height: 54,
                            decoration: BoxDecoration(
                              color: MacColors.orange.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: const Icon(
                              Icons.local_fire_department_rounded,
                              color: MacColors.orange,
                              size: 30,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  state.streak == 0
                                      ? '从今天开始坚持'
                                      : '已连续签到 ${state.streak} 天',
                                  style: theme.textTheme.titleMedium,
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  state.signedToday
                                      ? '今日已签到，明天继续见。'
                                      : '每天一点点，词汇量悄悄长大。',
                                  style: const TextStyle(
                                      color: MacColors.secondary, fontSize: 13),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          FilledButton.tonal(
                            key: const Key('signInButton'),
                            onPressed: state.signedToday
                                ? null
                                : () => _signIn(context),
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(78, 44),
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 16),
                              foregroundColor: MacColors.orange,
                              backgroundColor:
                                  MacColors.orange.withValues(alpha: 0.14),
                            ),
                            child: Text(state.signedToday ? '已签到' : '签到'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(28),
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFF17213B), Color(0xFF233B6E)],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color:
                                const Color(0xFF17213B).withValues(alpha: 0.24),
                            blurRadius: 28,
                            offset: const Offset(0, 14),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: const Text(
                                  '每日一词  ·  WORD OF THE DAY',
                                  style: TextStyle(
                                    color: Color(0xFFBFD9FF),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.6,
                                  ),
                                ),
                              ),
                              const Spacer(),
                              Text(
                                state.bookTitle,
                                style: const TextStyle(
                                    color: Color(0xFFBFD9FF), fontSize: 12),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          Text(
                            daily?.word ?? '—',
                            key: const Key('dailyWord'),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 42,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.6,
                            ),
                          ),
                          if (daily != null && daily.phonetic.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              daily.phonetic,
                              style: const TextStyle(
                                  color: Color(0xFFAFC7F5), fontSize: 15),
                            ),
                          ],
                          const SizedBox(height: 14),
                          Text(
                            daily?.definition ?? '词书正在准备中',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                              height: 1.5,
                            ),
                          ),
                          if (daily != null && daily.example.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Text(
                              daily.example,
                              style: const TextStyle(
                                color: Color(0xFFC9D5EB),
                                fontSize: 13,
                                height: 1.55,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _Metric(
                            label: '已学单词',
                            value: '${state.stats.learnedWords}',
                            icon: Icons.auto_stories_rounded,
                            color: MacColors.blue,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _Metric(
                            label: '复习次数',
                            value: '${state.stats.reviewCount}',
                            icon: Icons.replay_rounded,
                            color: MacColors.green,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _Metric(
                            label: '累计时长',
                            value: _shortDuration(state.stats.totalDurationMs),
                            icon: Icons.schedule_rounded,
                            color: MacColors.orange,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 6, 22, 20),
              child: Row(
                children: [
                  Expanded(
                    child: _ActionTile(
                      key: const Key('learnButton'),
                      title: '学习',
                      subtitle:
                          '新词 ${state.dailyGoal} 个 · 剩余 ${state.newAvailable}',
                      icon: Icons.menu_book_rounded,
                      colors: const [Color(0xFF0A84FF), Color(0xFF5E5CE6)],
                      onTap: () => _openStudy(context, review: false),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: _ActionTile(
                      key: const Key('reviewButton'),
                      title: '复习',
                      subtitle: state.dueCount > 0
                          ? '今天有 ${state.dueCount} 个待复习'
                          : '今天已清空',
                      icon: Icons.refresh_rounded,
                      colors: const [Color(0xFF28B86A), Color(0xFF0E9F8A)],
                      badge: state.dueCount > 0 ? '${state.dueCount}' : null,
                      onTap: () => _openStudy(context, review: true),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _shortDuration(int ms) {
    final minutes = ms ~/ 60000;
    if (minutes >= 60) return '${(minutes / 60).toStringAsFixed(1)}h';
    if (minutes > 0) return '${minutes}m';
    return '${ms ~/ 1000}s';
  }
}

class _RoundIcon extends StatelessWidget {
  const _RoundIcon({
    required this.tooltip,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String tooltip;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: MacColors.surface,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: SizedBox(
            width: 46,
            height: 46,
            child: Icon(icon, color: color, size: 22),
          ),
        ),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: MacColors.surface,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style:
                      const TextStyle(color: MacColors.secondary, fontSize: 12),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.colors,
    required this.onTap,
    this.badge,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final List<Color> colors;
  final VoidCallback onTap;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Ink(
        height: 96,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: colors,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: colors.first.withValues(alpha: 0.28),
              blurRadius: 22,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(24),
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: Icon(icon, color: Colors.white, size: 27),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 23,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: Color(0xE6FFFFFF), fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (badge != null)
                Positioned(
                  right: 12,
                  top: 10,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.all(Radius.circular(20)),
                    ),
                    child: Text(
                      badge!,
                      style: TextStyle(
                          color: colors.first,
                          fontWeight: FontWeight.w800,
                          fontSize: 11),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
