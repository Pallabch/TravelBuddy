import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:travel_buddy/api.dart';
import 'package:travel_buddy/models.dart';
import 'package:travel_buddy/theme.dart';
import 'package:travel_buddy/trip_workspace.dart';

class TripScreen extends StatefulWidget {
  const TripScreen({super.key, required this.api, required this.tripId});

  final TravelApi api;
  final String tripId;

  @override
  State<TripScreen> createState() => _TripScreenState();
}

class _TripScreenState extends State<TripScreen> {
  late Future<TripDetail> _detail;

  @override
  void initState() {
    super.initState();
    _detail = _load();
  }

  Future<TripDetail> _load() async {
    final payload = await widget.api.getJson('/api/v1/trips/${widget.tripId}');
    return TripDetail.fromJson(payload);
  }

  Future<void> _openFile(String path, String name) async {
    try {
      final bytes = await widget.api.getBytes(path);
      final dir = await getTemporaryDirectory();
      final safe = name.replaceAll(RegExp(r'[\\/]'), '-');
      final file = File('${dir.path}/$safe');
      await file.writeAsBytes(bytes, flush: true);
      await OpenFilex.open(file.path);
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<TripDetail>(
      future: _detail,
      builder: (context, snapshot) {
        final detail = snapshot.data;
        if (detail == null) {
          return Scaffold(
            backgroundColor: paper,
            appBar: AppBar(
              backgroundColor: paper,
              foregroundColor: ink,
              elevation: 0,
              leading: IconButton(onPressed: () => Navigator.of(context).pop(), icon: const Icon(Icons.arrow_back)),
            ),
            body: Center(child: snapshot.hasError ? Text('${snapshot.error}') : const CircularProgressIndicator(color: stamp)),
          );
        }
        return TripWorkspace(
          detail: detail,
          api: widget.api,
          onBack: () => Navigator.of(context).pop(),
          reload: () async {
            setState(() => _detail = _load());
            await _detail;
          },
          onOpenFile: _openFile,
        );
      },
    );
  }
}

class TripView extends StatelessWidget {
  const TripView({
    super.key,
    required this.detail,
    required this.day,
    required this.onDay,
    required this.onBack,
    required this.onPocket,
  });

  final TripDetail detail;
  final String? day;
  final ValueChanged<String> onDay;
  final VoidCallback onBack;
  final VoidCallback onPocket;

  @override
  Widget build(BuildContext context) {
    final days = <String>[];
    for (final stop in detail.stops) {
      if (!days.contains(stop.day)) days.add(stop.day);
    }
    final stops = detail.stops.where((stop) => stop.day == day).toList();
    return Scaffold(
      backgroundColor: paper,
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: EdgeInsets.fromLTRB(20, MediaQuery.paddingOf(context).top + 8, 20, 20),
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: IconButton(
                    onPressed: onBack,
                    icon: const Icon(Icons.arrow_back, color: ink),
                    padding: EdgeInsets.zero,
                    alignment: Alignment.centerLeft,
                    tooltip: 'Trips',
                  ),
                ),
                Text(
                  detail.trip.destination,
                  style: const TextStyle(fontSize: 40, height: 1.02, fontWeight: FontWeight.w600, color: ink),
                ),
                const SizedBox(height: 6),
                Text(detail.trip.title, style: const TextStyle(color: muted, fontSize: 16)),
                const SizedBox(height: 4),
                Text(formatSpan(detail.trip.startDate, detail.trip.endDate), style: const TextStyle(color: ink)),
                const SizedBox(height: 16),
                SizedBox(
                  height: 72,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: detail.people.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 14),
                    itemBuilder: (context, index) => _Person(person: detail.people[index]),
                  ),
                ),
                const SizedBox(height: 8),
                if (days.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 28),
                    child: Text('Nothing planned yet. Add stops on the website.'),
                  )
                else ...[
                  SizedBox(
                    height: 42,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: days.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final item = days[index];
                        final selected = item == day;
                        return GestureDetector(
                          onTap: () => onDay(item),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: selected ? ink : card,
                              borderRadius: BorderRadius.circular(21),
                              border: Border.all(color: selected ? ink : line),
                            ),
                            child: Text(
                              formatChipDay(item),
                              style: TextStyle(color: selected ? card : ink, fontWeight: FontWeight.w600),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 22),
                  for (var i = 0; i < stops.length; i++) _StopRow(stop: stops[i], last: i == stops.length - 1),
                ],
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: FilledButton(
                onPressed: onPocket,
                child: const Text('Tickets, papers, money'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Person extends StatelessWidget {
  const _Person({required this.person});

  final Person person;

  @override
  Widget build(BuildContext context) {
    final parts = person.name.trim().split(RegExp(r'\s+')).where((part) => part.isNotEmpty).toList();
    final mark = parts.isEmpty
        ? '?'
        : parts.length == 1
            ? parts.first[0].toUpperCase()
            : '${parts.first[0]}${parts.last[0]}'.toUpperCase();
    final first = parts.isEmpty ? person.name : parts.first;
    return SizedBox(
      width: 64,
      child: Column(
        children: [
          CircleAvatar(radius: 18, backgroundColor: ink, foregroundColor: card, child: Text(mark, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700))),
          const SizedBox(height: 6),
          Text(first, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: ink)),
        ],
      ),
    );
  }
}

class _StopRow extends StatelessWidget {
  const _StopRow({required this.stop, required this.last});

  final Stop stop;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final when = stop.startTime == null || stop.startTime!.isEmpty ? 'Any time' : stop.startTime!;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 64,
          child: Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(when, style: TextStyle(color: when == 'Any time' ? muted : sky, fontSize: 13, fontWeight: FontWeight.w600)),
          ),
        ),
        Expanded(
          child: Container(
            margin: const EdgeInsets.only(left: 4),
            padding: const EdgeInsets.only(left: 16, bottom: 22),
            decoration: last ? null : const BoxDecoration(border: Border(left: BorderSide(color: line, width: 2))),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                const Positioned(
                  left: -21,
                  top: 6,
                  child: SizedBox(
                    width: 10,
                    height: 10,
                    child: DecoratedBox(decoration: BoxDecoration(color: stamp, shape: BoxShape.circle)),
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(stop.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: ink)),
                    if (stop.location.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(stop.location, style: const TextStyle(color: sky)),
                    ],
                    if (stop.details.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(stop.details, style: const TextStyle(color: muted)),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class PocketScreen extends StatefulWidget {
  const PocketScreen({super.key, required this.detail, required this.onOpenFile});

  final TripDetail detail;
  final Future<void> Function(String path, String name) onOpenFile;

  @override
  State<PocketScreen> createState() => _PocketScreenState();
}

class _PocketScreenState extends State<PocketScreen> {
  int _section = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: paper,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(12, MediaQuery.paddingOf(context).top + 8, 20, 0),
            child: Row(
              children: [
                IconButton(onPressed: () => Navigator.of(context).pop(), icon: const Icon(Icons.arrow_back, color: ink), tooltip: 'Back'),
                const Expanded(
                  child: Text('In your pocket', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w600, color: ink)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (index, label) in const [(0, 'Tickets'), (1, 'Papers'), (2, 'Money')])
                  GestureDetector(
                    onTap: () => setState(() => _section = index),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: _section == index ? ink : card,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: _section == index ? ink : line),
                      ),
                      child: Text(label, style: TextStyle(color: _section == index ? card : ink, fontWeight: FontWeight.w600)),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(child: _body()),
        ],
      ),
    );
  }

  Widget _body() {
    switch (_section) {
      case 1:
        return _FileList(
          empty: 'No shared papers yet.',
          files: widget.detail.documents,
          onOpen: (file) => widget.onOpenFile('/api/trips/${widget.detail.trip.id}/documents/${file.id}', file.name),
        );
      case 2:
        return _MoneyList(detail: widget.detail);
      default:
        return _FileList(
          empty: 'No tickets yet.',
          files: widget.detail.tickets,
          onOpen: (file) => widget.onOpenFile('/api/trips/${widget.detail.trip.id}/tickets/${file.id}', file.name),
        );
    }
  }
}

class _FileList extends StatelessWidget {
  const _FileList({required this.empty, required this.files, required this.onOpen});

  final String empty;
  final List<TripFile> files;
  final ValueChanged<TripFile> onOpen;

  @override
  Widget build(BuildContext context) {
    if (files.isEmpty) {
      return Center(child: Text(empty, style: const TextStyle(color: muted)));
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      itemCount: files.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final file = files[index];
        return Material(
          color: card,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => onOpen(file),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const CircleAvatar(
                    radius: 18,
                    backgroundColor: Color(0xFFF6E1D9),
                    child: Icon(Icons.description_outlined, color: stamp, size: 18),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(file.name, style: const TextStyle(fontWeight: FontWeight.w600, color: ink)),
                        if (file.description.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(file.description, style: const TextStyle(color: muted, fontSize: 13)),
                          ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: muted),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _MoneyList extends StatelessWidget {
  const _MoneyList({required this.detail});

  final TripDetail detail;

  @override
  Widget build(BuildContext context) {
    if (detail.expenses.isEmpty) {
      return const Center(child: Text('No expenses yet.', style: TextStyle(color: muted)));
    }
    final total = detail.expenses.fold<int>(0, (sum, expense) => sum + expense.amountCents);
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      itemCount: detail.expenses.length + 1,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        if (index == 0) {
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(color: ink, borderRadius: BorderRadius.circular(18)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Spent', style: TextStyle(color: Color(0xFFC9BEAE), fontSize: 13)),
                const SizedBox(height: 4),
                Text(formatMoney(total, detail.currency), style: const TextStyle(color: card, fontSize: 32, fontWeight: FontWeight.w600)),
              ],
            ),
          );
        }
        final expense = detail.expenses[index - 1];
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(18)),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(expense.title, style: const TextStyle(fontWeight: FontWeight.w600, color: ink)),
                    const SizedBox(height: 2),
                    Text('${expense.paidBy} · ${formatChipDay(expense.spentOn)}', style: const TextStyle(color: muted, fontSize: 13)),
                  ],
                ),
              ),
              Text(formatMoney(expense.amountCents, detail.currency), style: const TextStyle(fontWeight: FontWeight.w600, color: ink)),
            ],
          ),
        );
      },
    );
  }
}
