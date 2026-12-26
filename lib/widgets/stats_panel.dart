import 'package:material_ui/material_ui.dart';
import 'package:sqflite/sqflite.dart';

import '../services/stats_service.dart';
import 'macos_card.dart';

/// 统计面板：通过 [StatsService] 读取统计口径并渲染四项核心指标。
///
/// 本组件不直接依赖任何 DAO 或 SQL，只消费服务层返回的 [StatsSnapshot]。
class StatsPanel extends StatefulWidget {
  const StatsPanel({
    super.key,
    this.database,
    this.clock,
  });

  /// 可注入的数据库；为空时由服务层使用应用本地数据库。
  final Database? database;

  /// 可注入的时钟；保留给服务层查询扩展与测试注入。
  final DateTime Function()? clock;

  @override
  State<StatsPanel> createState() => _StatsPanelState();
}

class _StatsPanelState extends State<StatsPanel> {
  bool _loading = true;
  String? _error;
  StatsSnapshot _snapshot = const StatsSnapshot.zero();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant StatsPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.database != widget.database) {
      _load();
    }
  }

  Future<void> _load() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final StatsSnapshot snapshot = await StatsService.getSummary(
        widget.database,
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _snapshot = snapshot;
        _loading = false;
        _error = null;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loading = false;
        _error = '统计加载失败：$error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return MacosCard(
      key: const Key('stats_panel'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            '学习统计',
            key: const Key('stats_title'),
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          if (_loading)
            Text(
              '统计加载中…',
              key: const Key('stats_loading'),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            )
          else if (_error != null)
            Text(
              _error!,
              key: const Key('stats_error'),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            )
          else ...<Widget>[
            _StatRow(
              label: '已背单词数',
              value: '${_snapshot.learnedWordCount}',
              valueKey: const Key('stats_learned_count'),
            ),
            _StatRow(
              label: '已复习单词数',
              value: '${_snapshot.reviewedWordCount}',
              valueKey: const Key('stats_reviewed_count'),
            ),
            _StatRow(
              label: '累计背单词数',
              value: '${_snapshot.totalStudyWordCount}',
              valueKey: const Key('stats_total_study_count'),
            ),
            _StatRow(
              label: '累计背单词时长',
              value: '${_snapshot.totalStudyDurationSec} 秒',
              valueKey: const Key('stats_total_duration'),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatRow extends StatelessWidget {
  const _StatRow({
    required this.label,
    required this.value,
    required this.valueKey,
  });

  final String label;
  final String value;
  final Key valueKey;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            value,
            key: valueKey,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
