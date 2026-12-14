import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/intl.dart';

const teal = Color(0xFF41998E);
const mustard = Color(0xFFFFC83D);
const purple = Color(0xFF34205F);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  await Hive.openBox('projects');
  await Hive.openBox('tasks');
  await Hive.openBox('time_entries');
  runApp(const TimeTrackerApp());
}

class TimeTrackerApp extends StatelessWidget {
  const TimeTrackerApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Time Tracking',
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: teal),
          useMaterial3: false,
          scaffoldBackgroundColor: Colors.white,
          appBarTheme: const AppBarTheme(
            backgroundColor: teal,
            foregroundColor: Colors.white,
            elevation: 0,
            centerTitle: true,
          ),
        ),
        home: const HomeScreen(),
      );
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;
  late final Box entries = Hive.box('time_entries');
  late final Box projects = Hive.box('projects');
  late final Box tasks = Hive.box('tasks');

  Future<void> _addEntry() async {
    if (projects.isEmpty || tasks.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Tambahkan project dan task terlebih dahulu melalui menu.'),
      ));
      return;
    }
    final result = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(builder: (_) => const AddTimeEntryScreen()),
    );
    if (result != null) {
      await entries.add(result);
      setState(() {});
    }
  }

  void _openManage(String type) async {
    await Navigator.push<void>(context,
        MaterialPageRoute(builder: (_) => ManagementScreen(type: type)));
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final all = List.generate(entries.length, (i) {
      final entry = Map<String, dynamic>.from(entries.getAt(i) as Map);
      entry['_hiveKey'] = entries.keyAt(i);
      return entry;
    })
      ..sort((a, b) => (b['date'] as String).compareTo(a['date'] as String));
    return Scaffold(
      appBar: AppBar(
        title: const Text('Time Tracking', style: TextStyle(fontSize: 18)),
        leading: Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.menu),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(46),
          child: Row(children: [
            _tabButton('All Entries', 0),
            _tabButton('Grouped by Projects', 1),
          ]),
        ),
      ),
      drawer: Drawer(
        child: Column(children: [
          Container(
            height: 94,
            width: double.infinity,
            color: teal,
            alignment: Alignment.center,
            child: const Text('Menu',
                style: TextStyle(color: Colors.white, fontSize: 18)),
          ),
          ListTile(
            leading: const Icon(Icons.folder, size: 20),
            title: const Text('Projects', style: TextStyle(fontSize: 14)),
            onTap: () {
              Navigator.pop(context);
              _openManage('Project');
            },
          ),
          ListTile(
            leading: const Icon(Icons.assignment, size: 20),
            title: const Text('Tasks', style: TextStyle(fontSize: 14)),
            onTap: () {
              Navigator.pop(context);
              _openManage('Task');
            },
          ),
        ]),
      ),
      body: all.isEmpty
          ? _emptyState()
          : _tab == 0
              ? _entryList(all)
              : _groupedList(all),
      floatingActionButton: FloatingActionButton(
        onPressed: _addEntry,
        backgroundColor: mustard,
        foregroundColor: Colors.white,
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _tabButton(String label, int index) => Expanded(
        child: InkWell(
          onTap: () => setState(() => _tab = index),
          child: Container(
            height: 46,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: _tab == index ? mustard : Colors.transparent,
                  width: 3,
                ),
              ),
            ),
            child: Text(label,
                style: TextStyle(
                    color: _tab == index ? Colors.white : Colors.white70,
                    fontSize: 12)),
          ),
        ),
      );

  Widget _emptyState() => Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.hourglass_empty, size: 46, color: Colors.grey.shade400),
          const SizedBox(height: 10),
          Text('No time entries yet!',
              style: TextStyle(
                  color: Colors.grey.shade700,
                  fontSize: 14,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Text('Tap the + button to add your first entry.',
              style: TextStyle(color: Colors.grey.shade500, fontSize: 12)),
        ]),
      );

  Widget _entryList(List<Map<String, dynamic>> all) => ListView.builder(
        itemCount: all.length,
        itemBuilder: (context, i) => _entryCard(all[i]),
      );

  Widget _groupedList(List<Map<String, dynamic>> all) {
    final groups = <String, List<Map<String, dynamic>>>{};
    for (final entry in all) {
      groups.putIfAbsent(entry['project'] as String, () => []).add(entry);
    }
    return ListView(
      children: groups.entries.map((group) {
        final total = group.value.fold<double>(
            0, (sum, entry) => sum + (entry['hours'] as num).toDouble());
        return ExpansionTile(
          title: Text(group.key,
              style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: Text('${total.toStringAsFixed(1)} hours total'),
          children: group.value.map(_entryCard).toList(),
        );
      }).toList(),
    );
  }

  Widget _entryCard(Map<String, dynamic> entry) => Card(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        elevation: 1,
        child: ListTile(
          title: Text('${entry['project']} · ${entry['task']}'),
          subtitle: Text(
              '${DateFormat('yyyy-MM-dd').format(DateTime.parse(entry['date'] as String))}  •  ${entry['hours']} hours${(entry['note'] as String).isEmpty ? '' : '\n${entry['note']}'}'),
          isThreeLine: (entry['note'] as String).isNotEmpty,
          trailing: IconButton(
            tooltip: 'Delete entry',
            icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
            onPressed: () async {
              await entries.delete(entry['_hiveKey']);
              setState(() {});
            },
          ),
        ),
      );
}

class ManagementScreen extends StatefulWidget {
  const ManagementScreen({super.key, required this.type});
  final String type;

  @override
  State<ManagementScreen> createState() => _ManagementScreenState();
}

class _ManagementScreenState extends State<ManagementScreen> {
  late final Box box = Hive.box(widget.type == 'Project' ? 'projects' : 'tasks');

  Future<void> _showAddDialog() async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Add ${widget.type}'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(
            labelText: '${widget.type} Name',
            hintText: 'Enter ${widget.type.toLowerCase()} name',
          ),
          textCapitalization: TextCapitalization.sentences,
          onSubmitted: (_) => Navigator.pop(context, controller.text.trim()),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(context, controller.text.trim()),
              child: const Text('Add')),
        ],
      ),
    );
    if (name != null && name.isNotEmpty) {
      await box.add(name);
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          backgroundColor: purple,
          title: Text('Manage ${widget.type}s'),
          leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () => Navigator.pop(context)),
        ),
        body: ListView.builder(
          itemCount: box.length,
          itemBuilder: (context, i) => ListTile(
            title: Text(box.getAt(i) as String,
                style: const TextStyle(fontSize: 14)),
            trailing: IconButton(
              icon: const Icon(Icons.delete, color: Colors.brown),
              onPressed: () async {
                await box.deleteAt(i);
                setState(() {});
              },
            ),
          ),
        ),
        floatingActionButton: FloatingActionButton(
          onPressed: _showAddDialog,
          backgroundColor: mustard,
          foregroundColor: Colors.white,
          child: const Icon(Icons.add),
        ),
      );
}

class AddTimeEntryScreen extends StatefulWidget {
  const AddTimeEntryScreen({super.key});

  @override
  State<AddTimeEntryScreen> createState() => _AddTimeEntryScreenState();
}

class _AddTimeEntryScreenState extends State<AddTimeEntryScreen> {
  late final List<String> _projects =
      Hive.box('projects').values.cast<String>().toList();
  late final List<String> _tasks =
      Hive.box('tasks').values.cast<String>().toList();
  String? _project;
  String? _task;
  DateTime _date = DateTime.now();
  final _hours = TextEditingController(text: '1');
  final _note = TextEditingController();

  @override
  void initState() {
    super.initState();
    _project = _projects.isEmpty ? null : _projects.first;
    _task = _tasks.isEmpty ? null : _tasks.first;
  }

  @override
  void dispose() {
    _hours.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _date = picked);
  }

  void _save() {
    final hours = double.tryParse(_hours.text.trim());
    if (_project == null || _task == null || hours == null || hours <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Pilih project, task, dan masukkan durasi yang valid.')));
      return;
    }
    Navigator.pop(context, <String, dynamic>{
      'project': _project!,
      'task': _task!,
      'date': _date.toIso8601String(),
      'hours': hours,
      'note': _note.text.trim(),
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('Add Time Entry'),
          leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () => Navigator.pop(context)),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 20),
          children: [
            _label('Project'),
            DropdownButtonFormField<String>(
              value: _project,
              items: _projects
                  .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                  .toList(),
              onChanged: (value) => setState(() => _project = value),
              decoration: const InputDecoration(border: InputBorder.none),
            ),
            _label('Task'),
            DropdownButtonFormField<String>(
              value: _task,
              items: _tasks
                  .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                  .toList(),
              onChanged: (value) => setState(() => _task = value),
              decoration: const InputDecoration(border: InputBorder.none),
            ),
            _label('Date: ${DateFormat('yyyy-MM-dd').format(_date)}'),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton(
                onPressed: _pickDate,
                style: OutlinedButton.styleFrom(
                  shape: const StadiumBorder(),
                  foregroundColor: Colors.blue,
                ),
                child: const Text('Select Date'),
              ),
            ),
            _label('Total Time (in hours)'),
            TextField(
              controller: _hours,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(border: InputBorder.none),
            ),
            const SizedBox(height: 8),
            _label('Note'),
            TextField(
              controller: _note,
              decoration: const InputDecoration(
                  hintText: 'Add a note',
                  enabledBorder: UnderlineInputBorder(),
                  focusedBorder: UnderlineInputBorder()),
              textCapitalization: TextCapitalization.sentences,
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.only(top: 16),
                child: OutlinedButton(
                  onPressed: _save,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: teal,
                    shape: const StadiumBorder(),
                  ),
                  child: const Text('Save Time Entry'),
                ),
              ),
            ),
          ],
        ),
      );

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text(text,
            style: const TextStyle(fontSize: 12, color: Colors.black87)),
      );
}
