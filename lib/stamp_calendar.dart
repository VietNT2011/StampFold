import 'package:material_ui/material_ui.dart';

import 'stamp_archive.dart';
import 'stamp_books.dart';
import 'stamp_gallery.dart';
import 'stamp_label.dart';
import 'stamp_palette.dart';

class StampCalendarScreen extends StatefulWidget {
  const StampCalendarScreen({super.key});

  @override
  State<StampCalendarScreen> createState() => _StampCalendarScreenState();
}

class _StampCalendarScreenState extends State<StampCalendarScreen> {
  late DateTime _selected = DateUtils.dateOnly(DateTime.now());
  late DateTime _month = DateTime(_selected.year, _selected.month);
  late Future<StampArchive> _opening = StampArchive.open();

  void _pickDay(DateTime day) => setState(() {
    _selected = day;
    _month = DateTime(day.year, day.month);
  });

  void _moveMonth(int offset) {
    final month = DateTime(_month.year, _month.month + offset);
    _pickDay(month);
  }

  Future<void> _openStamp(StampArchive archive, ArchivedStamp stamp) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ArchivedStampScreen(archive: archive, stamp: stamp),
      ),
    );
    if (mounted && changed == true) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final today = DateUtils.dateOnly(DateTime.now());
    return Scaffold(
      appBar: AppBar(
        title: Text(
          StampLabel.calendar.of(context),
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        ),
        backgroundColor: stampPaper,
        actions: [
          TextButton(
            onPressed: _selected == today ? null : () => _pickDay(today),
            child: Text(StampLabel.today.of(context)),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: FutureBuilder<StampArchive>(
        future: _opening,
        builder: (context, snapshot) {
          final archive = snapshot.data;
          if (archive == null) {
            return Center(
              child: snapshot.hasError
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(StampLabel.calendarError.of(context)),
                        TextButton(
                          onPressed: () =>
                              setState(() => _opening = StampArchive.open()),
                          child: Text(StampLabel.tryAgain.of(context)),
                        ),
                      ],
                    )
                  : const CircularProgressIndicator(),
            );
          }
          final days = archive.stampsByDay();
          final stamps = days[_selected] ?? const [];
          return SafeArea(
            top: false,
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 650),
                child: CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 8, 12, 20),
                        child: _MonthGrid(
                          month: _month,
                          selected: _selected,
                          today: today,
                          days: days,
                          onSelect: _pickDay,
                          onMoveMonth: _moveMonth,
                        ),
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Text(
                          MaterialLocalizations.of(context)
                              .formatFullDate(_selected),
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                    ),
                    if (stamps.isEmpty)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
                          child: Text(StampLabel.emptyDay.of(context)),
                        ),
                      )
                    else
                      StampGridSliver(
                        archive: archive,
                        stamps: stamps,
                        onOpen: (stamp) => _openStamp(archive, stamp),
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({
    required this.month,
    required this.selected,
    required this.today,
    required this.days,
    required this.onSelect,
    required this.onMoveMonth,
  });

  final DateTime month;
  final DateTime selected;
  final DateTime today;
  final Map<DateTime, List<ArchivedStamp>> days;
  final ValueChanged<DateTime> onSelect;
  final ValueChanged<int> onMoveMonth;

  @override
  Widget build(BuildContext context) {
    final labels = MaterialLocalizations.of(context);
    final firstWeekday = labels.firstDayOfWeekIndex;
    final offset = DateUtils.firstDayOffset(month.year, month.month, labels);
    final length = DateUtils.getDaysInMonth(month.year, month.month);
    final cellHeight = MediaQuery.textScalerOf(context).scale(14) + 26;
    return Material(
      color: const Color(0xFFF6EDDA),
      shape: RoundedRectangleBorder(
        side: const BorderSide(color: stampRule),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(7, 4, 7, 9),
        child: Column(
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: labels.previousMonthTooltip,
                  onPressed: () => onMoveMonth(-1),
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                Expanded(
                  child: Text(
                    labels.formatMonthYear(month),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  tooltip: labels.nextMonthTooltip,
                  onPressed: () => onMoveMonth(1),
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
            Row(
              children: [
                for (var index = 0; index < DateTime.daysPerWeek; index++)
                  Expanded(
                    child: Center(
                      child: Text(
                        labels.narrowWeekdays[(index + firstWeekday) %
                            DateTime.daysPerWeek],
                        style: const TextStyle(fontSize: 11, color: stampGreen),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 5),
            for (
              var week = 0;
              week < (length + offset + 6) ~/ DateTime.daysPerWeek;
              week++
            )
              SizedBox(
                height: cellHeight.clamp(44, 100).toDouble(),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (
                      var column = 0;
                      column < DateTime.daysPerWeek;
                      column++
                    )
                      Expanded(
                        child: _dayCell(
                          context,
                          week * DateTime.daysPerWeek + column - offset + 1,
                          length,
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

  Widget _dayCell(BuildContext context, int dayNumber, int length) {
    if (dayNumber < 1 || dayNumber > length) return const SizedBox.shrink();
    final date = DateTime(month.year, month.month, dayNumber);
    final count = days[date]?.length ?? 0;
    final isSelected = date == selected;
    final foreground = isSelected ? stampPaper : stampInk;
    final labels = MaterialLocalizations.of(context);
    return Semantics(
      selected: isSelected,
      button: true,
      label: '${labels.formatFullDate(date)}, ${stampCount(context, count)}',
      child: Padding(
        padding: const EdgeInsets.all(1.5),
        child: Ink(
          decoration: BoxDecoration(
            color: isSelected ? stampGreen : null,
            border: date == today && !isSelected
                ? Border.all(color: stampGreen)
                : null,
            borderRadius: BorderRadius.circular(10),
          ),
          child: InkWell(
            onTap: () => onSelect(date),
            borderRadius: BorderRadius.circular(10),
            child: ExcludeSemantics(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        labels.formatDecimal(dayNumber),
                        style: TextStyle(
                          color: foreground,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  SizedBox(
                    height: 5,
                    child: count == 0
                        ? null
                        : DecoratedBox(
                            decoration: BoxDecoration(
                              color: isSelected ? stampPeach : stampGreen,
                              shape: BoxShape.circle,
                            ),
                            child: const SizedBox.square(dimension: 5),
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
