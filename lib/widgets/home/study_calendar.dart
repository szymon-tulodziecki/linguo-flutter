import 'package:material_ui/material_ui.dart';

import '../../app/study_scope.dart';
import '../../data/captured_word.dart';
import '../../data/library_book.dart';
import '../../data/study_activity.dart';
import '../../data/study_plan.dart';
import '../../services/review_scheduler.dart';
import '../../services/study_account.dart';
import '../../services/study_preferences.dart';
import '../../theme/compact_theme.dart';
import '../../utils/day.dart';
import 'activity_calendar.dart';
import 'study_day_details.dart';

class StudyCalendar extends StatefulWidget {
  const StudyCalendar({
    super.key,
    required this.books,
    required this.words,
    required this.loadHistory,
    required this.onPractise,
    this.clock = DateTime.now,
  });

  static const monthsAhead = 3;

  final List<LibraryBook> books;
  final List<CapturedWord>? words;
  final Future<ActivityHistory> Function(DateTime month) loadHistory;
  final ValueChanged<List<CapturedWord>> onPractise;
  final DateTime Function() clock;

  @override
  State<StudyCalendar> createState() => _StudyCalendarState();
}

class _StudyCalendarState extends State<StudyCalendar> {
  late DateTime _today = dayOf(widget.clock());
  late DateTime _month = monthOf(_today);
  DateTime? _selected;
  final _history = <DateTime, ActivityHistory>{};
  final _loaded = <DateTime>{};
  final _failed = <DateTime>{};
  var _seen = const ActivityHistory();
  late final AppLifecycleListener _lifecycle;
  ({DateTime today, DateTime until})? _plannedFor;
  StudyPlan? _plan;
  StudyPreferences? _preferences;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: () => setState(_followToday));
    _loadHistory(_month);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final preferences = StudyScope.of(context).preferences;
    if (preferences == _preferences) return;
    _preferences?.removeListener(_replan);
    _preferences = preferences..addListener(_replan);
    _plannedFor = null;
  }

  @override
  void didUpdateWidget(StudyCalendar old) {
    super.didUpdateWidget(old);
    if (widget.words != old.words) _plannedFor = null;
    _seen = _seen.and(
      ActivityHistory.latest(books: old.books, words: old.words ?? const []),
    );
    _followToday();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _preferences?.removeListener(_replan);
    super.dispose();
  }

  void _replan() => setState(() => _plannedFor = null);

  void _followToday() {
    final today = dayOf(widget.clock());
    if (today == _today) return;
    if (_month == monthOf(_today)) _month = monthOf(today);
    _today = today;
    _selected = null;
    _loaded.clear();
    _failed.clear();
    if (!_month.isAfter(today)) _loadHistory(_month);
  }

  Future<void> _loadHistory(DateTime month) async {
    if (!_loaded.add(month)) return;
    try {
      final history = await widget.loadHistory(month);
      if (mounted) setState(() => _history[month] = history);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loaded.remove(month);
        _failed.add(month);
      });
    }
  }

  void _show(DateTime month) {
    setState(() {
      _month = month;
      _selected = null;
      _failed.remove(month);
    });
    if (!month.isAfter(monthOf(widget.clock()))) _loadHistory(month);
  }

  void _planUntil(DateTime until, DateTime now, StudyPreferences preferences) {
    final words = widget.words;
    final key = (today: dayOf(now), until: until);
    if (words == null || key == _plannedFor) return;
    _plannedFor = key;
    _plan = StudyPlan.forecast(
      preferences.path(words),
      now: now,
      until: until,
      review: ReviewScheduler.expected,
    );
  }

  ActivityHistory get _known =>
      ActivityHistory(since: _history.values.firstOrNull?.since);

  @override
  Widget build(BuildContext context) {
    final preferences = StudyScope.of(context).preferences;
    final now = widget.clock();
    final today = dayOf(now);
    final thisMonth = monthOf(now);
    final shownUntil = daysOfMonth(
      _month.isBefore(thisMonth) ? thisMonth : _month,
    ).last;
    _planUntil(daysAfter(shownUntil, 31), now, preferences);
    final plan = _plan;
    final history = (_history[_month] ?? _known)
        .and(_seen)
        .and(
          ActivityHistory.latest(
            books: widget.books,
            words: widget.words ?? const [],
            freely: StudyScope.of(context).account.practised,
          ),
        );
    final days = history.month(_month, plan);
    final since = history.since ?? today;
    final selected = _selected ?? today;
    final shown = days.where((day) => day.date == selected).firstOrNull;
    final inside = isCompactEink(context);
    final details = _details(
      inside ? shown : null,
      plan,
      now,
      incomplete:
          _failed.contains(_month) &&
          since.isBefore(today) &&
          _month.isBefore(today),
    );
    final calendar = ActivityCalendar(
      days: days,
      today: today,
      selected: inside ? shown?.date : null,
      onSelect: inside ? (day) => setState(() => _selected = day) : null,
      onPrevious: _month.isAfter(monthOf(since))
          ? () => _show(monthsAfter(_month, -1))
          : null,
      onNext: _month.isBefore(monthsAfter(thisMonth, StudyCalendar.monthsAhead))
          ? () => _show(monthsAfter(_month, 1))
          : null,
      details: inside ? details : null,
    );
    if (inside || details == null) return calendar;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [calendar, details],
    );
  }

  Widget? _details(
    ActivityDay? day,
    StudyPlan? plan,
    DateTime now, {
    required bool incomplete,
  }) {
    final today = dayOf(now);
    final known = day != null && !(incomplete && day.date.isBefore(today));
    final planned = day?.planned;
    final details = known && plan != null
        ? StudyDayDetails(
            day: day,
            today: today,
            next: plan.firstAfter(today),
            onPractise: planned != null && day.date == today
                ? () => widget.onPractise(planned.words)
                : null,
          )
        : null;
    if (!incomplete) return details;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        ?details,
        TextButton(
          onPressed: () => _show(_month),
          child: const Text('Could not load past days. Try again'),
        ),
      ],
    );
  }
}
