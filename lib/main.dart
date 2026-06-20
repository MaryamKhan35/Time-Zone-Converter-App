import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'package:flutter_native_timezone_updated_gradle/flutter_native_timezone.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  tzdata.initializeTimeZones();
  // Set local location (best effort)
  try {
    final String localTz = await FlutterNativeTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(localTz));
  } catch (_) {
    tz.setLocalLocation(tz.getLocation('UTC'));
  }
  runApp(const TimeZoneApp());
}

class TimeZoneApp extends StatelessWidget {
  const TimeZoneApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Time Zone Converter',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.white12,
        brightness: Brightness.light,
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.white12,
        brightness: Brightness.dark,
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  // ...existing code...

  tz.TZDateTime _plannedInstantInZone(String zone) {
    final tz.Location loc = tz.getLocation(zone);
    final tz.Location srcLoc = tz.getLocation(_sourceZone);
    final dt = tz.TZDateTime(
      srcLoc,
      _meetingDate.year,
      _meetingDate.month,
      _meetingDate.day,
      _meetingTime.hour,
      _meetingTime.minute,
    );
    return tz.TZDateTime.from(dt, loc);
  }

  String _formatTz(tz.TZDateTime dt) {
    return DateFormat('hh:mm a, EEE').format(dt);
  }

  String _shortOffset(tz.TZDateTime dt) {
    final o = dt.timeZoneOffset;
    final sign = o.isNegative ? '-' : '+';
    final h = o.inHours.abs().toString().padLeft(2, '0');
    final m = (o.inMinutes.abs() % 60).toString().padLeft(2, '0');
    return 'UTC$sign$h:$m';
  }

  TimeOfDay _meetingTime = TimeOfDay.now();
  DateTime _now = DateTime.now();
  String _sourceZone = 'Asia/Karachi';
  DateTime _meetingDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() {
        _now = DateTime.now();
      });
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _addZone(String zone) {
    if (!_selectedZones.contains(zone)) {
      setState(() {
        _selectedZones.add(zone);
      });
    }
  }

  void _removeZone(String zone) {
    setState(() {
      _selectedZones.remove(zone);
    });
  }

  final TextEditingController _searchCtrl = TextEditingController();
  final List<String> _allZones =
      tz.timeZoneDatabase.locations.keys.toList()..sort();
  final List<String> _selectedZones = [
    'Asia/Karachi',
    'Europe/London',
    'America/New_York',
    'Asia/Dubai',
  ];

  Timer? _ticker;

  @override
  Widget build(BuildContext context) {
    final tz.TZDateTime nowLocal = tz.TZDateTime.from(_now, tz.local);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Time Zone Converter'),
        centerTitle: true,
        backgroundColor: Colors.black.withOpacity(0.3),
        elevation: 0,
      ),
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset('assets/theme2.jpg', fit: BoxFit.cover),
          ),
          Positioned.fill(
            child: Container(color: Colors.black.withOpacity(0.3)),
          ),
          SafeArea(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final isWide = constraints.maxWidth > 900;
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Left: zones & live times
                        Expanded(
                          flex: 2,
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.transparent,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildSearchBar(),
                                const SizedBox(height: 12),
                                SizedBox(
                                  height: 400,
                                  child:
                                      _selectedZones.isEmpty
                                          ? const _EmptyHint()
                                          : ListView.separated(
                                            itemCount: _selectedZones.length,
                                            separatorBuilder:
                                                (_, __) =>
                                                    const SizedBox(height: 10),
                                            itemBuilder: (context, i) {
                                              final zone = _selectedZones[i];
                                              final tz.TZDateTime znow = tz
                                                  .TZDateTime.from(
                                                _now,
                                                tz.getLocation(zone),
                                              );
                                              return _ZoneCard(
                                                zoneName: zone,
                                                now: znow,
                                                onRemove:
                                                    () => _removeZone(zone),
                                              );
                                            },
                                          ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        // Right: Meeting planner
                        if (isWide) SizedBox(width: 16),
                        if (isWide)
                          Expanded(
                            flex: 1,
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.transparent,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              padding: const EdgeInsets.all(16.0),
                              child: _buildPlanner(nowLocal),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar:
          MediaQuery.of(context).size.width <= 900
              ? Padding(
                padding: const EdgeInsets.all(12.0),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: _buildPlanner(tz.TZDateTime.from(_now, tz.local)),
                ),
              )
              : null,
    );
  }

  // --- Place all helper methods and widgets inside the class ---
  Widget _buildSearchBar() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _searchCtrl,
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search),
            hintText: 'Search time zone (e.g., Asia/Karachi)',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          ),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 56,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children:
                _quickChips
                    .map(
                      (z) => Padding(
                        padding: const EdgeInsets.only(right: 8.0),
                        child: ActionChip(
                          label: Text(z.split('/').last.replaceAll('_', ' ')),
                          onPressed: () => _addZone(z),
                        ),
                      ),
                    )
                    .toList(),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 160,
          child: Card(
            color: Colors.transparent,
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: _SearchResults(
                query: _searchCtrl.text,
                zones: _allZones,
                onPick: _addZone,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPlanner(tz.TZDateTime nowLocal) {
    return Card(
      color: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.event_available),
                const SizedBox(width: 8),
                Text(
                  'Meeting Planner',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const Spacer(),
              ],
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _sourceZone,
              decoration: const InputDecoration(labelText: 'Source Zone'),
              isExpanded: true,
              items: _buildZoneItems(),
              onChanged: (v) => setState(() => _sourceZone = v ?? _sourceZone),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _meetingDate,
                        firstDate: DateTime(2000),
                        lastDate: DateTime(2100),
                      );
                      if (picked != null) setState(() => _meetingDate = picked);
                    },
                    icon: const Icon(Icons.calendar_today_outlined),
                    label: Text(
                      DateFormat('EEE, dd MMM yyyy').format(_meetingDate),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await showTimePicker(
                        context: context,
                        initialTime: _meetingTime,
                      );
                      if (picked != null) setState(() => _meetingTime = picked);
                    },
                    icon: const Icon(Icons.access_time),
                    label: Text(_meetingTime.format(context)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (_selectedZones.isEmpty)
              const Text('Add zones to see conversions.')
            else
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Divider(),
                  const SizedBox(height: 8),
                  Text(
                    'Converted Times',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  ..._selectedZones.map((z) {
                    final tz.TZDateTime dt = _plannedInstantInZone(z);
                    return ListTile(
                      dense: true,
                      leading: const Icon(Icons.schedule),
                      title: Text(z),
                      subtitle: Text(_formatTz(dt)),
                      trailing: Text(_shortOffset(dt)),
                    );
                  }),
                ],
              ),
          ],
        ),
      ),
    );
  }

  List<DropdownMenuItem<String>> _buildZoneItems() {
    return _allZones
        .map((z) => DropdownMenuItem<String>(value: z, child: Text(z)))
        .toList();
  }

  List<String> get _quickChips => const [
    'Asia/Karachi',
    'Asia/Dubai',
    'Asia/Kolkata',
    'Europe/London',
    'Europe/Paris',
    'America/New_York',
    'America/Los_Angeles',
    'Australia/Sydney',
    'Africa/Cairo',
  ];
}

class _SearchResults extends StatelessWidget {
  final String query;
  final List<String> zones;
  final void Function(String) onPick;

  const _SearchResults({
    required this.query,
    required this.zones,
    required this.onPick,
  });

  @override
  Widget build(BuildContext context) {
    final q = query.trim().toLowerCase();
    final List<String> filtered =
        q.isEmpty
            ? zones
                .take(30)
                .toList() // show a small slice by default
            : zones.where((z) => z.toLowerCase().contains(q)).take(50).toList();

    return ListView.builder(
      itemCount: filtered.length,
      itemBuilder: (_, i) {
        final z = filtered[i];
        return ListTile(
          dense: true,
          title: Text(z),
          trailing: IconButton(
            tooltip: 'Add',
            icon: const Icon(Icons.add_circle_outline),
            onPressed: () => onPick(z),
          ),
        );
      },
    );
  }
}

class _ZoneCard extends StatelessWidget {
  final String zoneName;
  final tz.TZDateTime now;
  final VoidCallback onRemove;

  const _ZoneCard({
    required this.zoneName,
    required this.now,
    required this.onRemove,
  });

  String _format(tz.TZDateTime dt) =>
      DateFormat('hh:mm a · EEE, dd MMM').format(dt);

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      color: Colors.transparent,
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Row(
          children: [
            const Icon(Icons.public, size: 28),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    zoneName,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 6),
                  Text(_format(now)),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  _abbr(now),
                  style: const TextStyle(
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _offset(now),
                  style: const TextStyle(
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 6),
                IconButton(
                  tooltip: 'Remove',
                  onPressed: onRemove,
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _abbr(tz.TZDateTime dt) => dt.timeZoneName; // e.g., PKT, BST

  String _offset(tz.TZDateTime dt) {
    final o = dt.timeZoneOffset;
    final sign = o.isNegative ? '-' : '+';
    final h = o.inHours.abs().toString().padLeft(2, '0');
    final m = (o.inMinutes.abs() % 60).toString().padLeft(2, '0');
    return 'UTC$sign$h:$m';
  }
}

class _EmptyHint extends StatelessWidget {
  const _EmptyHint();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.public_off, size: 48, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              'No time zones selected.\nUse search or quick chips to add.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey[600]),
            ),
          ],
        ),
      ),
    );
  }
}
