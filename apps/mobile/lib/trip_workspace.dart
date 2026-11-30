import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:travel_buddy/api.dart';
import 'package:travel_buddy/models.dart';
import 'package:travel_buddy/theme.dart';

class TripWorkspace extends StatefulWidget {
  const TripWorkspace({
    super.key,
    required this.detail,
    required this.api,
    required this.onBack,
    required this.reload,
    required this.onOpenFile,
  });

  final TripDetail detail;
  final TravelApi api;
  final VoidCallback onBack;
  final Future<void> Function() reload;
  final Future<void> Function(String path, String name) onOpenFile;

  @override
  State<TripWorkspace> createState() => _TripWorkspaceState();
}

class _TripWorkspaceState extends State<TripWorkspace> {
  int _section = 0;
  int _moneyTab = 0;
  String _docFilter = 'all';
  String _docScope = 'group';
  static const _labels = ['Plan', 'Documents', 'Money', 'Photos', 'Checklist', 'Luggage', 'People'];

  TripDetail get detail => widget.detail;

  Future<void> _run(Future<void> Function() work) async {
    try {
      await work();
      await widget.reload();
    } on ApiException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  Future<void> _act(Map<String, dynamic> body) {
    return _run(() => widget.api.postJson('/api/v1/trips/${detail.trip.id}/actions', body));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: paper,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(8, MediaQuery.paddingOf(context).top + 4, 16, 0),
            child: Row(
              children: [
                IconButton(onPressed: widget.onBack, icon: const Icon(Icons.arrow_back, color: ink), tooltip: 'Trips'),
                Expanded(
                  child: Text(detail.trip.destination, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w600, color: ink)),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 42,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _labels.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final selected = index == _section;
                return GestureDetector(
                  onTap: () => setState(() {
                    if (index == 1) _docFilter = 'all';
                    _section = index;
                  }),
                  child: Container(
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: selected ? ink : card,
                      borderRadius: BorderRadius.circular(21),
                      border: Border.all(color: selected ? ink : line),
                    ),
                    child: Text(_labels[index], style: TextStyle(color: selected ? card : ink, fontWeight: FontWeight.w600)),
                  ),
                );
              },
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
        return _papers();
      case 2:
        return _money();
      case 3:
        return const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text('Coming soon. An album for this trip is not ready yet.', textAlign: TextAlign.center, style: TextStyle(color: muted)),
          ),
        );
      case 4:
        return _checks();
      case 5:
        return _luggage();
      case 6:
        return _people();
      default:
        return _plan();
    }
  }

  Widget _plan() {
    final days = <String>[];
    for (final stop in detail.stops) {
      if (!days.contains(stop.day)) days.add(stop.day);
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        Text(formatSpan(detail.trip.startDate, detail.trip.endDate), style: const TextStyle(color: muted)),
        const SizedBox(height: 12),
        FilledButton(onPressed: _addStop, child: const Text('Add a stop')),
        const SizedBox(height: 16),
        if (detail.stops.isEmpty) const Text('Nothing planned yet.'),
        for (final day in days) ...[
          Text(formatDay(day), style: const TextStyle(fontWeight: FontWeight.w600, color: ink)),
          const SizedBox(height: 8),
          for (final stop in detail.stops.where((item) => item.day == day))
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(stop.title),
              subtitle: Text([
                if (stop.startTime != null) stop.startTime!,
                if (stop.location.isNotEmpty) stop.location,
                if (stop.details.isNotEmpty) stop.details,
              ].join(' · ')),
              trailing: IconButton(
                icon: const Icon(Icons.delete_outline, color: stamp),
                onPressed: () => _act({'op': 'deleteStop', 'id': stop.id}),
              ),
            ),
        ],
      ],
    );
  }

  Future<void> _addStop() async {
    final title = TextEditingController();
    final day = TextEditingController(text: detail.stops.isEmpty ? detail.trip.startDate : detail.stops.first.day);
    final time = TextEditingController();
    final location = TextEditingController();
    final details = TextEditingController();
    final going = {for (final person in detail.people) person.userId};
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: card,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setLocal) {
            return Padding(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 16 + MediaQuery.viewInsetsOf(context).bottom),
              child: ListView(
                shrinkWrap: true,
                children: [
                  const Text('Add a stop', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: ink)),
                  const SizedBox(height: 12),
                  TextField(controller: title, decoration: const InputDecoration(labelText: 'Title')),
                  TextField(controller: day, decoration: const InputDecoration(labelText: 'Day (YYYY-MM-DD)')),
                  TextField(controller: time, decoration: const InputDecoration(labelText: 'Time (HH:MM), or leave blank')),
                  TextField(controller: location, decoration: const InputDecoration(labelText: 'Place')),
                  TextField(controller: details, decoration: const InputDecoration(labelText: 'Details')),
                  const SizedBox(height: 8),
                  for (final person in detail.people)
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      value: going.contains(person.userId),
                      title: Text(person.name),
                      onChanged: (value) => setLocal(() {
                        if (value ?? false) {
                          going.add(person.userId);
                        } else {
                          going.remove(person.userId);
                        }
                      }),
                    ),
                  FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text('Save stop'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
    if (saved != true) return;
    await _act({
      'op': 'addStop',
      'day': day.text.trim(),
      'startTime': time.text.trim(),
      'title': title.text.trim(),
      'location': location.text.trim(),
      'details': details.text.trim(),
      'participants': going.toList(),
    });
  }

  Widget _papers() {
    final personal = _docScope == 'personal';
    final categories = detail.documents.map((file) => file.category).where((category) => category.isNotEmpty).toSet().toList()..sort();
    final filters = ['all', 'tickets', ...categories];
    final showTickets = !personal && (_docFilter == 'all' || _docFilter == 'tickets');
    final visibleDocs = detail.documents.where((file) {
      if (_docFilter == 'all') return true;
      if (_docFilter == 'tickets') return file.category.toLowerCase().contains('ticket');
      return file.category == _docFilter;
    }).toList();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 12, 0),
          child: Row(
            children: [
              const Expanded(child: Text('Documents', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w600, color: ink))),
              _PlusButton(
                onPressed: () => _addDocument(
                  personal: personal,
                  category: !personal && _docFilter == 'tickets' ? 'Flight ticket' : _docFilter != 'all' && _docFilter != 'tickets' ? _docFilter : 'Other',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            children: [
              _FilterChip(label: 'Personal', selected: personal, onTap: () => setState(() => _docScope = 'personal')),
              const SizedBox(width: 8),
              _FilterChip(label: 'This trip', selected: !personal, onTap: () => setState(() => _docScope = 'group')),
            ],
          ),
        ),
        if (!personal) ...[
          const SizedBox(height: 8),
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: filters.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final item = filters[index];
                final label = item == 'all' ? 'All' : item == 'tickets' ? 'Tickets' : item;
                return _FilterChip(
                  label: label,
                  selected: _docFilter == item,
                  onTap: () => setState(() => _docFilter = item),
                );
              },
            ),
          ),
        ],
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: [
              if (personal)
                ..._fileTiles(
                  detail.personalDocuments,
                  empty: 'No personal papers yet.',
                  onOpen: (file) => widget.onOpenFile('/api/profile/documents/${file.id}', file.name),
                  onRename: (file) => _renameFile('/api/profile/documents/${file.id}', file, description: true),
                )
              else ...[
                if (showTickets && detail.tickets.isNotEmpty) ...[
                  if (_docFilter == 'all') const Text('Tickets', style: TextStyle(fontWeight: FontWeight.w600, color: stamp)),
                  ..._fileTiles(
                    detail.tickets,
                    empty: '',
                    onOpen: (file) => widget.onOpenFile('/api/trips/${detail.trip.id}/tickets/${file.id}', file.name),
                    onRename: (file) => _renameFile('/api/trips/${detail.trip.id}/tickets/${file.id}', file, description: true, canDelete: false),
                  ),
                ],
                if (visibleDocs.isEmpty && !(showTickets && detail.tickets.isNotEmpty))
                  Text(_docFilter == 'tickets' ? 'No tickets yet.' : 'No shared papers yet.', style: const TextStyle(color: muted)),
                ..._fileTiles(
                  visibleDocs,
                  empty: '',
                  onOpen: (file) => widget.onOpenFile('/api/trips/${detail.trip.id}/documents/${file.id}', file.name),
                  onRename: (file) => _renameFile('/api/trips/${detail.trip.id}/documents/${file.id}', file, description: true),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> _fileTiles(
    List<TripFile> files, {
    required String empty,
    required ValueChanged<TripFile> onOpen,
    required ValueChanged<TripFile> onRename,
  }) {
    if (files.isEmpty) {
      return empty.isEmpty ? [] : [Text(empty, style: const TextStyle(color: muted))];
    }
    return [
      for (final file in files)
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(file.name),
          subtitle: file.description.isEmpty
              ? (file.category.isEmpty ? null : Text(file.category))
              : Text(file.description, maxLines: 2, overflow: TextOverflow.ellipsis),
          onTap: () => onOpen(file),
          trailing: IconButton(icon: const Icon(Icons.edit_outlined), onPressed: () => onRename(file)),
        ),
    ];
  }

  Future<void> _addDocument({required bool personal, String category = 'Other'}) async {
    final choices = personal
        ? ['Passport', 'National ID', 'Driving licence', 'Visa', 'Travel insurance', 'Vaccination record', 'Other']
        : ['Flight ticket', 'Hotel voucher', 'Train ticket', 'Car rental', 'Visa', 'Travel insurance', 'Activity booking', 'Other'];
    if (category.isNotEmpty && !choices.contains(category)) choices.add(category);
    var selected = choices.contains(category) ? category : choices.first;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: const Text('Category'),
          content: DropdownButtonFormField<String>(
            initialValue: selected,
            items: [for (final choice in choices) DropdownMenuItem(value: choice, child: Text(choice))],
            onChanged: (value) {
              if (value == null) return;
              setLocal(() => selected = value);
            },
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
            TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Choose file')),
          ],
        ),
      ),
    );
    if (ok != true) return;
    final picked = await FilePicker.platform.pickFiles(withData: true);
    final file = picked?.files.single;
    if (file == null || file.bytes == null) return;
    final path = personal ? '/api/profile/documents' : '/api/trips/${detail.trip.id}/documents';
    await _run(() => widget.api.upload(path, 'file', file.name, file.bytes!, _contentType(file.name), {'category': selected}));
  }

  Future<void> _renameFile(String path, TripFile file, {required bool description, bool canDelete = true}) async {
    final name = TextEditingController(text: file.name);
    final note = TextEditingController(text: file.description);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: name, decoration: const InputDecoration(labelText: 'Name')),
            if (description) TextField(controller: note, decoration: const InputDecoration(labelText: 'Description'), maxLines: 3),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          if (canDelete)
            TextButton(
              onPressed: () async {
                Navigator.pop(context, false);
                await _run(() => widget.api.delete(path));
              },
              child: const Text('Delete'),
            ),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Save')),
        ],
      ),
    );
    if (ok != true) return;
    await _run(() => widget.api.patchJson(path, {'name': name.text.trim(), 'description': note.text.trim()}));
  }

  Widget _money() {
    final solo = detail.people.length < 2;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 12, 0),
          child: Row(
            children: [
              const Expanded(child: Text('Expenses', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w600, color: ink))),
              if (!solo)
                TextButton(
                  onPressed: _addSettlement,
                  child: const Text('Settle up', style: TextStyle(color: stamp, fontWeight: FontWeight.w600)),
                ),
              _PlusButton(onPressed: _addExpense),
            ],
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            children: [
              for (final (index, label) in const [(0, 'Expenses'), (1, 'Balances'), (2, 'Totals')]) ...[
                _FilterChip(label: label, selected: _moneyTab == index, onTap: () => setState(() => _moneyTab = index)),
                const SizedBox(width: 8),
              ],
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: switch (_moneyTab) {
              1 => _balanceTiles(solo),
              2 => _totalTiles(),
              _ => _expenseTiles(),
            },
          ),
        ),
      ],
    );
  }

  List<Widget> _expenseTiles() {
    if (detail.expenses.isEmpty) {
      return const [Text('No expenses yet.', style: TextStyle(color: muted))];
    }
    return [
      for (final expense in detail.expenses)
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(expense.title),
          subtitle: Text('${expense.paidBy} paid · ${formatChipDay(expense.spentOn)}'),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(formatMoney(expense.amountCents, detail.currency)),
              IconButton(
                icon: const Icon(Icons.delete_outline, color: stamp),
                onPressed: () => _act({'op': 'deleteExpense', 'id': expense.id}),
              ),
            ],
          ),
        ),
    ];
  }

  List<Widget> _balanceTiles(bool solo) {
    return [
      if (detail.debts.isEmpty)
        Text(solo ? 'Nothing to settle.' : 'Everyone is settled.', style: const TextStyle(color: muted))
      else
        for (final debt in detail.debts)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('${debt.fromName} pays ${debt.toName}'),
            subtitle: const Text('Suggested from the balances'),
            trailing: TextButton(
              onPressed: () => _addSettlement(
                fromUser: debt.fromUser,
                toUser: debt.toUser,
                amount: (debt.amountCents / 100).toStringAsFixed(2),
              ),
              child: Text(formatMoney(debt.amountCents, detail.currency)),
            ),
          ),
      const SizedBox(height: 16),
      const Text('Recorded payments', style: TextStyle(fontWeight: FontWeight.w600, color: ink)),
      const SizedBox(height: 8),
      if (detail.settlements.isEmpty)
        const Text('No payments recorded yet.', style: TextStyle(color: muted))
      else
        for (final payment in detail.settlements)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('${payment.fromName} paid ${payment.toName}'),
            trailing: IconButton(
              icon: const Icon(Icons.delete_outline, color: stamp),
              onPressed: () => _act({'op': 'deleteSettlement', 'id': payment.id}),
            ),
          ),
    ];
  }

  List<Widget> _totalTiles() {
    final total = detail.expenses.fold<int>(0, (sum, expense) => sum + expense.amountCents);
    final byCategory = <String, int>{};
    final paidBy = <String, int>{};
    for (final expense in detail.expenses) {
      final category = expense.category.isEmpty ? 'General' : expense.category;
      byCategory[category] = (byCategory[category] ?? 0) + expense.amountCents;
      paidBy[expense.paidBy] = (paidBy[expense.paidBy] ?? 0) + expense.amountCents;
    }
    final categories = byCategory.keys.toList()..sort();
    return [
      Text('Trip total ${formatMoney(total, detail.currency)}', style: const TextStyle(fontWeight: FontWeight.w600, color: ink)),
      const SizedBox(height: 12),
      Wrap(
        spacing: 8,
        children: [
          for (final code in const ['INR', 'USD', 'EUR', 'GBP', 'THB', 'SGD', 'AED', 'AUD'])
            ChoiceChip(
              label: Text(code),
              selected: detail.currency == code,
              onSelected: (_) => _act({'op': 'setCurrency', 'currency': code}),
            ),
        ],
      ),
      const SizedBox(height: 16),
      const Text('Who paid', style: TextStyle(fontWeight: FontWeight.w600, color: ink)),
      for (final entry in paidBy.entries)
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(entry.key),
          trailing: Text(formatMoney(entry.value, detail.currency)),
        ),
      const SizedBox(height: 8),
      const Text('By category', style: TextStyle(fontWeight: FontWeight.w600, color: ink)),
      if (categories.isEmpty)
        const Text('No expenses yet.', style: TextStyle(color: muted))
      else
        for (final category in categories)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(category),
            trailing: Text(formatMoney(byCategory[category] ?? 0, detail.currency)),
          ),
    ];
  }

  Future<void> _addExpense() async {
    final title = TextEditingController();
    final amount = TextEditingController();
    final date = TextEditingController(text: detail.trip.startDate);
    var payer = detail.people.isEmpty ? '' : detail.people.first.userId;
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: card,
      builder: (context) => Padding(
        padding: EdgeInsets.fromLTRB(20, 16, 20, 16 + MediaQuery.viewInsetsOf(context).bottom),
        child: StatefulBuilder(
          builder: (context, setLocal) => ListView(
            shrinkWrap: true,
            children: [
              const Text('Expense', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600)),
              TextField(controller: title, decoration: const InputDecoration(labelText: 'What was it for')),
              TextField(controller: amount, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Amount')),
              TextField(controller: date, decoration: const InputDecoration(labelText: 'Date (YYYY-MM-DD)')),
              DropdownButton<String>(
                value: payer,
                isExpanded: true,
                items: [for (final person in detail.people) DropdownMenuItem(value: person.userId, child: Text('${person.name} paid'))],
                onChanged: (value) => setLocal(() => payer = value ?? payer),
              ),
              const Text('Split equally among everyone on the trip.', style: TextStyle(color: muted)),
              const SizedBox(height: 8),
              FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Save expense')),
            ],
          ),
        ),
      ),
    );
    if (saved != true) return;
    await _act({
      'op': 'addExpense',
      'title': title.text.trim(),
      'amount': amount.text.trim(),
      'category': 'General',
      'spentOn': date.text.trim(),
      'paidBy': payer,
      'splitType': 'equal',
      'values': <String, String>{},
      'participants': detail.people.map((person) => person.userId).toList(),
    });
  }

  Future<void> _addSettlement({String? fromUser, String? toUser, String amount = ''}) async {
    if (detail.people.length < 2) return;
    final amountField = TextEditingController(text: amount);
    var from = fromUser != null && fromUser.isNotEmpty ? fromUser : detail.people.first.userId;
    var to = toUser != null && toUser.isNotEmpty ? toUser : detail.people[1].userId;
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: card,
      builder: (context) => Padding(
        padding: EdgeInsets.fromLTRB(20, 16, 20, 16 + MediaQuery.viewInsetsOf(context).bottom),
        child: StatefulBuilder(
          builder: (context, setLocal) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Align(
                alignment: Alignment.centerLeft,
                child: Text('Record a payment', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: ink)),
              ),
              const SizedBox(height: 8),
              DropdownButton<String>(
                value: from,
                isExpanded: true,
                items: [for (final person in detail.people) DropdownMenuItem(value: person.userId, child: Text('${person.name} paid'))],
                onChanged: (value) => setLocal(() => from = value ?? from),
              ),
              DropdownButton<String>(
                value: to,
                isExpanded: true,
                items: [for (final person in detail.people) DropdownMenuItem(value: person.userId, child: Text('${person.name} got paid'))],
                onChanged: (value) => setLocal(() => to = value ?? to),
              ),
              TextField(controller: amountField, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Amount')),
              FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Save payment')),
            ],
          ),
        ),
      ),
    );
    if (saved != true) return;
    await _act({'op': 'addSettlement', 'fromUser': from, 'toUser': to, 'amount': amountField.text.trim()});
  }

  Widget _checks() {
    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          const TabBar(tabs: [Tab(text: 'Personal'), Tab(text: 'Group')]),
          Expanded(
            child: TabBarView(
              children: [
                _checkList(detail.personalChecks, 'personal'),
                _checkList(detail.groupChecks, 'group'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _checkList(List<CheckSection> sections, String kind) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        FilledButton(onPressed: () => _addCheckSection(kind), child: const Text('Add a section')),
        for (final section in sections) ...[
          const SizedBox(height: 16),
          Text(section.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: ink)),
          if (section.detail.isNotEmpty) Text(section.detail, style: const TextStyle(color: muted)),
          TextButton(onPressed: () => _addCheckItem(section.id), child: const Text('Add an item')),
          for (final item in section.items)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: item.tickedBy.contains(detail.me),
              title: Text(item.label),
              subtitle: item.note.isEmpty ? null : Text(item.note),
              onChanged: (value) => _act({'op': 'setChecklistTick', 'id': item.id, 'checked': value ?? false}),
            ),
        ],
      ],
    );
  }

  Future<void> _addCheckSection(String kind) async {
    final title = TextEditingController();
    final detailText = TextEditingController();
    final ok = await _twoFields('Section', title, 'Name', detailText, 'Description');
    if (ok != true) return;
    await _act({'op': 'addChecklistSection', 'title': title.text.trim(), 'detail': detailText.text.trim(), 'kind': kind});
  }

  Future<void> _addCheckItem(String sectionId) async {
    final label = TextEditingController();
    final note = TextEditingController();
    final ok = await _twoFields('Item', label, 'What needs doing', note, 'Note');
    if (ok != true) return;
    await _act({'op': 'addChecklistItem', 'sectionId': sectionId, 'label': label.text.trim(), 'note': note.text.trim()});
  }

  Widget _luggage() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        FilledButton(onPressed: _addBag, child: const Text('Add a bag')),
        if (detail.luggage.isEmpty) const Padding(padding: EdgeInsets.only(top: 16), child: Text('No bags yet. Only you can see yours.', style: TextStyle(color: muted))),
        for (final bag in detail.luggage) ...[
          const SizedBox(height: 16),
          Text(bag.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
          TextButton(onPressed: () => _addBagItem(bag.id, null), child: const Text('Add an item')),
          for (final item in bag.items) _bagTile(item),
          for (final section in bag.sections) ...[
            Text(section.title, style: const TextStyle(color: muted, fontWeight: FontWeight.w600)),
            TextButton(onPressed: () => _addBagItem(bag.id, section.id), child: const Text('Add to this section')),
            for (final item in section.items) _bagTile(item),
          ],
          TextButton(onPressed: () => _addBagSection(bag.id), child: const Text('Add a section')),
        ],
      ],
    );
  }

  Widget _bagTile(BagItem item) {
    return CheckboxListTile(
      contentPadding: EdgeInsets.zero,
      value: item.packed,
      title: Text(item.label),
      onChanged: (value) => _act({'op': 'setLuggagePacked', 'id': item.id, 'packed': value ?? false}),
    );
  }

  Future<void> _addBag() async {
    final name = TextEditingController();
    final ok = await _oneField('Bag', name, 'Name');
    if (ok != true) return;
    await _act({'op': 'addLuggage', 'name': name.text.trim()});
  }

  Future<void> _addBagSection(String luggageId) async {
    final title = TextEditingController();
    final ok = await _oneField('Section', title, 'Name');
    if (ok != true) return;
    await _act({'op': 'addLuggageSection', 'luggageId': luggageId, 'title': title.text.trim()});
  }

  Future<void> _addBagItem(String luggageId, String? sectionId) async {
    final label = TextEditingController();
    final ok = await _oneField('Item', label, 'What are you packing');
    if (ok != true) return;
    await _act({'op': 'addLuggageItem', 'luggageId': luggageId, 'label': label.text.trim(), 'sectionId': sectionId});
  }

  Widget _people() {
    final owner = detail.trip.role == 'owner';
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      children: [
        if (owner) FilledButton(onPressed: _invite, child: const Text('Invite someone')),
        for (final person in detail.people)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(person.name),
            subtitle: Text('${person.role}${person.homeCity.isEmpty ? '' : ' · ${person.homeCity}'}'),
            trailing: owner && person.userId != detail.me
                ? IconButton(icon: const Icon(Icons.person_remove_outlined, color: stamp), onPressed: () => _act({'op': 'removeMember', 'userId': person.userId}))
                : null,
          ),
        if (owner)
          TextButton(
            onPressed: () async {
              await _act({'op': 'deleteTrip'});
              if (mounted) widget.onBack();
            },
            child: const Text('Delete this trip', style: TextStyle(color: stamp)),
          ),
      ],
    );
  }

  Future<void> _invite() async {
    final query = TextEditingController();
    List<Map<String, dynamic>> found = [];
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: card,
      builder: (context) => Padding(
        padding: EdgeInsets.fromLTRB(20, 16, 20, 16 + MediaQuery.viewInsetsOf(context).bottom),
        child: StatefulBuilder(
          builder: (context, setLocal) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: query,
                decoration: const InputDecoration(labelText: 'Name or city'),
                onSubmitted: (_) async {
                  final payload = await widget.api.getJson('/api/trips/${detail.trip.id}/people?q=${Uri.encodeQueryComponent(query.text.trim())}');
                  setLocal(() => found = (payload['people'] as List? ?? []).cast<Map<String, dynamic>>());
                },
              ),
              for (final person in found)
                ListTile(
                  title: Text(person['name'] as String? ?? ''),
                  subtitle: Text(person['homeCity'] as String? ?? ''),
                  onTap: () async {
                    Navigator.pop(context);
                    await _act({'op': 'addMember', 'userId': person['id']});
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<bool?> _oneField(String title, TextEditingController field, String label) {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: TextField(controller: field, decoration: InputDecoration(labelText: label)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Save')),
        ],
      ),
    );
  }

  Future<bool?> _twoFields(String title, TextEditingController first, String firstLabel, TextEditingController second, String secondLabel) {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: first, decoration: InputDecoration(labelText: firstLabel)),
            TextField(controller: second, decoration: InputDecoration(labelText: secondLabel)),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Save')),
        ],
      ),
    );
  }
}

class _PlusButton extends StatelessWidget {
  const _PlusButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onPressed,
      tooltip: 'Add',
      style: IconButton.styleFrom(backgroundColor: stamp, foregroundColor: card, fixedSize: const Size(44, 44)),
      icon: const Icon(Icons.add),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? stamp : card,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: selected ? stamp : line),
          ),
          child: Text(label, style: TextStyle(color: selected ? card : ink, fontWeight: FontWeight.w600)),
        ),
      ),
    );
  }
}

String _contentType(String name) {
  final lower = name.toLowerCase();
  if (lower.endsWith('.pdf')) return 'application/pdf';
  if (lower.endsWith('.png')) return 'image/png';
  if (lower.endsWith('.webp')) return 'image/webp';
  if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) return 'image/jpeg';
  return 'application/octet-stream';
}
