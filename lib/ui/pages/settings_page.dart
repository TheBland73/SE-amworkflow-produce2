import 'package:material_ui/material_ui.dart';

import '../../state/app_state.dart';
import '../theme/mac_theme.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key, required this.state});
  final AppState state;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late String _book;
  late int _goal;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _book = widget.state.selectedBook;
    _goal = widget.state.dailyGoal;
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    await widget.state.updateSettings(book: _book, goal: _goal);
    if (!mounted) return;
    setState(() => _saving = false);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('设置已保存，学习计划已更新')));
  }

  Future<void> _reset() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('清空学习记录？'),
        content: const Text('会删除本机的单词进度、复习安排、学习统计和时长，签到记录与账号保留。此操作无法撤销。'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('取消')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: MacColors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('确认清空'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await widget.state.resetProgress();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('学习记录已清空，可以重新出发')));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dirty =
        _book != widget.state.selectedBook || _goal != widget.state.dailyGoal;
    return Scaffold(
      appBar: AppBar(title: const Text('设置')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: softCard(),
            child: Row(
              children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                        colors: [MacColors.blue, MacColors.indigo]),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  alignment: Alignment.center,
                  child: const Icon(Icons.person_rounded,
                      color: Colors.white, size: 30),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.state.user?.nickname ?? '同学',
                          style: theme.textTheme.titleLarge),
                      const SizedBox(height: 3),
                      const Text(
                        '本地账号 · 学习数据保存在此设备',
                        style:
                            TextStyle(color: MacColors.secondary, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const _SectionLabel('学习计划'),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: softCard(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('当前词书', style: theme.textTheme.titleMedium),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _BookChoice(
                        key: const Key('bookCet4'),
                        title: 'CET-4',
                        subtitle: '大学英语四级高频词',
                        selected: _book == 'cet4',
                        color: MacColors.blue,
                        onTap: () => setState(() => _book = 'cet4'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _BookChoice(
                        key: const Key('bookCet6'),
                        title: 'CET-6',
                        subtitle: '大学英语六级高频词',
                        selected: _book == 'cet6',
                        color: MacColors.indigo,
                        onTap: () => setState(() => _book = 'cet6'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Text('每日新词目标', style: theme.textTheme.titleMedium),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [5, 10, 15, 20].map((value) {
                    final selected = _goal == value;
                    return ChoiceChip(
                      key: Key('goal$value'),
                      label: Text('$value 个'),
                      selected: selected,
                      onSelected: (_) => setState(() => _goal = value),
                      selectedColor: MacColors.blue.withValues(alpha: 0.16),
                      backgroundColor: MacColors.bg,
                      side: BorderSide(
                          color:
                              selected ? MacColors.blue : Colors.transparent),
                      labelStyle: TextStyle(
                        color: selected ? MacColors.blue : MacColors.ink,
                        fontWeight: FontWeight.w700,
                      ),
                      showCheckmark: false,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    key: const Key('saveSettings'),
                    onPressed: !dirty || _saving ? null : _save,
                    child: Text(_saving
                        ? '保存中…'
                        : dirty
                            ? '保存设置'
                            : '设置已是最新'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const _SectionLabel('记忆算法'),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: softCard(),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.psychology_alt_rounded, color: MacColors.green),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'SM-2 自适应间隔',
                        style: TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 16),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 12),
                Text(
                  '每次评分后，算法会根据你的熟悉程度（忘记 / 困难 / 记得 / 轻松）更新难度系数与下一次复习日期。首次记得间隔 1 天，第二次 6 天，之后按难度系数递增；忘记会短暂回到 1 天，再重新巩固。',
                  style: TextStyle(color: MacColors.secondary, height: 1.65),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const _SectionLabel('账号与数据'),
          const SizedBox(height: 10),
          Container(
            decoration: softCard(),
            child: Column(
              children: [
                ListTile(
                  leading:
                      const Icon(Icons.logout_rounded, color: MacColors.blue),
                  title: const Text('退出登录'),
                  subtitle: const Text('保留本机学习记录，下次登录继续'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    widget.state.logout();
                    Navigator.of(context).popUntil((route) => route.isFirst);
                  },
                ),
                const Divider(
                    height: 1,
                    indent: 20,
                    endIndent: 20,
                    color: MacColors.line),
                ListTile(
                  leading: const Icon(Icons.restart_alt_rounded,
                      color: MacColors.red),
                  title: const Text('清空学习记录',
                      style: TextStyle(color: MacColors.red)),
                  subtitle: const Text('重新开始安排新词与复习'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: _reset,
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const Center(
            child: Text(
              '贝贝单词 1.0.0  ·  Made for focused vocabulary practice',
              style: TextStyle(color: MacColors.secondary, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(left: 4),
        child: Text(
          text,
          style: const TextStyle(
              color: MacColors.secondary,
              fontWeight: FontWeight.w700,
              fontSize: 13),
        ),
      );
}

class _BookChoice extends StatelessWidget {
  const _BookChoice({
    super.key,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.color,
    required this.onTap,
  });
  final String title;
  final String subtitle;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.11) : MacColors.bg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
              color: selected ? color : Colors.transparent, width: 1.5),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  title,
                  style: TextStyle(
                      color: selected ? color : MacColors.ink,
                      fontWeight: FontWeight.w800),
                ),
                const Spacer(),
                if (selected)
                  Icon(Icons.check_circle_rounded, size: 18, color: color),
              ],
            ),
            const SizedBox(height: 3),
            Text(subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style:
                    const TextStyle(fontSize: 10, color: MacColors.secondary)),
          ],
        ),
      ),
    );
  }
}
