import 'package:material_ui/material_ui.dart';

import '../../domain/day_key.dart';
import '../../domain/models.dart';
import '../../state/app_state.dart';
import '../theme/mac_theme.dart';

class StudyPage extends StatefulWidget {
  const StudyPage({super.key, required this.state, required this.isReview});
  final AppState state;
  final bool isReview;

  @override
  State<StudyPage> createState() => _StudyPageState();
}

class _StudyPageState extends State<StudyPage> {
  final _watch = Stopwatch();
  List<Word>? _queue;
  int _index = 0;
  bool _revealed = false;
  bool _rating = false;
  int _totalMs = 0;
  int _rated = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final q = await widget.state.studyQueue(review: widget.isReview);
    if (!mounted) return;
    setState(() {
      _queue = q;
      _index = 0;
      _revealed = false;
      _rated = 0;
      _totalMs = 0;
    });
    _watch
      ..reset()
      ..start();
  }

  @override
  void dispose() {
    _watch.stop();
    super.dispose();
  }

  Future<void> _rate(int quality) async {
    if (_rating || !_revealed) return;
    final word = _queue![_index];
    final elapsed = _watch.elapsedMilliseconds;
    _watch.stop();
    setState(() => _rating = true);
    final result = await widget.state.recordReview(
      word,
      quality,
      elapsed,
      isReview: widget.isReview,
    );
    if (!mounted) return;
    _totalMs += elapsed;
    _rated++;
    if (_index + 1 >= _queue!.length) {
      setState(() {
        _rating = false;
        _index++;
      });
      return;
    }
    setState(() {
      _index++;
      _revealed = false;
      _rating = false;
    });
    _watch
      ..reset()
      ..start();
    final days = result.intervalDays;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(milliseconds: 900),
          content:
              Text('已记住「${word.word}」 · ${days == 1 ? '明天' : '$days 天后'}再见'),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.isReview ? '复习巩固' : '学习新词';
    final q = _queue;
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          if (q != null && q.isNotEmpty && _index < q.length)
            Padding(
              padding: const EdgeInsets.only(right: 20),
              child: Center(
                child: Text(
                  '${_index + 1} / ${q.length}',
                  style: const TextStyle(
                    color: MacColors.secondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
        ],
      ),
      body: q == null
          ? const Center(child: CircularProgressIndicator())
          : q.isEmpty
              ? _EmptySession(isReview: widget.isReview)
              : _index >= q.length
                  ? _FinishedSession(
                      isReview: widget.isReview,
                      rated: _rated,
                      totalMs: _totalMs,
                      onAgain: _load,
                    )
                  : SafeArea(
                      top: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                        child: Column(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: LinearProgressIndicator(
                                value: (_index + 1) / q.length,
                                minHeight: 6,
                                backgroundColor: MacColors.line,
                                color: widget.isReview
                                    ? MacColors.green
                                    : MacColors.blue,
                              ),
                            ),
                            const SizedBox(height: 18),
                            Expanded(
                              child: SingleChildScrollView(
                                child: Column(
                                  children: [
                                    _WordCard(
                                      word: q[_index],
                                      revealed: _revealed,
                                      isReview: widget.isReview,
                                      onReveal: () =>
                                          setState(() => _revealed = true),
                                    ),
                                    if (_revealed) ...[
                                      const SizedBox(height: 18),
                                      Container(
                                        width: double.infinity,
                                        padding: const EdgeInsets.all(18),
                                        decoration: BoxDecoration(
                                          color: MacColors.surface,
                                          borderRadius:
                                              BorderRadius.circular(20),
                                        ),
                                        child: Text(
                                          '回想一下刚才的答案，再诚实地选择熟悉程度。间隔会按 SM-2 自动调整。',
                                          style: const TextStyle(
                                              color: MacColors.secondary,
                                              height: 1.6),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            if (!_revealed)
                              SizedBox(
                                width: double.infinity,
                                child: FilledButton.icon(
                                  key: const Key('revealButton'),
                                  onPressed: () =>
                                      setState(() => _revealed = true),
                                  icon: const Icon(Icons.visibility_rounded),
                                  label: const Text('显示释义'),
                                ),
                              )
                            else
                              Row(
                                children: [
                                  Expanded(
                                    child: _GradeButton(
                                      key: const Key('gradeAgain'),
                                      label: '忘记',
                                      hint: '1',
                                      color: MacColors.red,
                                      onTap: _rating ? null : () => _rate(1),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: _GradeButton(
                                      key: const Key('gradeHard'),
                                      label: '困难',
                                      hint: '3',
                                      color: MacColors.orange,
                                      onTap: _rating ? null : () => _rate(3),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: _GradeButton(
                                      key: const Key('gradeGood'),
                                      label: '记得',
                                      hint: '4',
                                      color: MacColors.blue,
                                      onTap: _rating ? null : () => _rate(4),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: _GradeButton(
                                      key: const Key('gradeEasy'),
                                      label: '轻松',
                                      hint: '5',
                                      color: MacColors.green,
                                      onTap: _rating ? null : () => _rate(5),
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                    ),
    );
  }
}

class _WordCard extends StatelessWidget {
  const _WordCard({
    required this.word,
    required this.revealed,
    required this.isReview,
    required this.onReveal,
  });
  final Word word;
  final bool revealed;
  final bool isReview;
  final VoidCallback onReveal;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: revealed ? null : onReveal,
      borderRadius: BorderRadius.circular(28),
      child: Ink(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
        decoration: BoxDecoration(
          color: MacColors.surface,
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: MacColors.ink.withValues(alpha: 0.06),
              blurRadius: 26,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: (isReview ? MacColors.green : MacColors.blue)
                        .withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    isReview ? '到期复习' : '新词',
                    style: TextStyle(
                      color: isReview ? MacColors.green : MacColors.blue,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
                const Spacer(),
                Text(
                  word.bookCode == 'cet6' ? 'CET-6' : 'CET-4',
                  style: const TextStyle(
                      color: MacColors.secondary, fontWeight: FontWeight.w600),
                ),
              ],
            ),
            const SizedBox(height: 30),
            Text(
              word.word,
              textAlign: TextAlign.center,
              style: theme.textTheme.displayLarge?.copyWith(fontSize: 46),
            ),
            const SizedBox(height: 6),
            Text(
              word.phonetic,
              style: const TextStyle(color: MacColors.secondary, fontSize: 17),
            ),
            const SizedBox(height: 26),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 260),
              child: revealed
                  ? Column(
                      key: const ValueKey('answer'),
                      children: [
                        Container(
                          width: 42,
                          height: 3,
                          decoration: BoxDecoration(
                            color: MacColors.blue,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          word.definition,
                          key: const Key('wordDefinition'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          word.example,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: MacColors.secondary,
                            fontSize: 15,
                            height: 1.6,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ],
                    )
                  : const Column(
                      key: ValueKey('prompt'),
                      children: [
                        Icon(Icons.touch_app_rounded,
                            color: MacColors.secondary, size: 20),
                        SizedBox(height: 6),
                        Text(
                          '先在心里想一想，再点按卡片或下方按钮查看释义',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              color: MacColors.secondary, fontSize: 13),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GradeButton extends StatelessWidget {
  const _GradeButton({
    super.key,
    required this.label,
    required this.hint,
    required this.color,
    required this.onTap,
  });
  final String label;
  final String hint;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 2),
          child: Column(
            children: [
              Text(
                label,
                style: TextStyle(
                    color: color, fontWeight: FontWeight.w800, fontSize: 15),
              ),
              const SizedBox(height: 2),
              Text(hint,
                  style: TextStyle(
                      color: color.withValues(alpha: 0.7), fontSize: 11)),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptySession extends StatelessWidget {
  const _EmptySession({required this.isReview});
  final bool isReview;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                color: (isReview ? MacColors.green : MacColors.blue)
                    .withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(
                isReview ? Icons.done_all_rounded : Icons.emoji_events_rounded,
                color: isReview ? MacColors.green : MacColors.orange,
                size: 44,
              ),
            ),
            const SizedBox(height: 22),
            Text(
              isReview ? '今天的复习已清空' : '这本词书的新词已经学完',
              style: Theme.of(context).textTheme.headlineMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            Text(
              isReview ? '休息一下，下一批到期单词会自动出现在这里。' : '可以在设置里切换词书或调整每日新词目标。',
              textAlign: TextAlign.center,
              style: const TextStyle(color: MacColors.secondary, height: 1.6),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('回到首页'),
            ),
          ],
        ),
      ),
    );
  }
}

class _FinishedSession extends StatelessWidget {
  const _FinishedSession({
    required this.isReview,
    required this.rated,
    required this.totalMs,
    required this.onAgain,
  });
  final bool isReview;
  final int rated;
  final int totalMs;
  final VoidCallback onAgain;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: isReview
                      ? const [Color(0xFF28B86A), Color(0xFF0E9F8A)]
                      : const [Color(0xFF0A84FF), Color(0xFF5E5CE6)],
                ),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check_rounded,
                  color: Colors.white, size: 52),
            ),
            const SizedBox(height: 24),
            Text('太棒了，这一组完成！',
                style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 10),
            Text(
              '${isReview ? '复习' : '学习'} $rated 个单词 · 专注 ${formatClock(totalMs)}',
              style: const TextStyle(color: MacColors.secondary, fontSize: 16),
            ),
            const SizedBox(height: 8),
            const Text(
              '每一次认真回想，都在把记忆的间隔拉长。',
              textAlign: TextAlign.center,
              style: TextStyle(color: MacColors.secondary),
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: 220,
              child: FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('完成并回到首页'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
