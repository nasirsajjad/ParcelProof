import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:video_player/video_player.dart';

import 'api_client.dart';

const _red = Color(0xFFDC161F);
const _muted = Color(0xFF667085);
const _shipmentStatuses = [
  'Booked',
  'In Transit',
  'Out for Delivery',
  'Delivered',
  'Returned',
  'Cancelled',
];
const _couriers = ['TCS', 'Leopards', 'M&P', 'Pakistan Post', 'Other'];
const _evidenceTypes = [
  'Packing Photo',
  'Packing Video',
  'Shipping Label',
  'Courier Receipt',
  'PDF Document',
];
const _returnStatuses = [
  'Pending Inspection',
  'Valid Return',
  'Dispute Required',
];
const _disputeStatuses = [
  'Draft',
  'Submitted',
  'Under Courier Review',
  'Settled',
  'Rejected',
];

Map<String, dynamic> _map(dynamic value) =>
    value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

List<Map<String, dynamic>> _list(dynamic value) => value is List
    ? value
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList()
    : <Map<String, dynamic>>[];

String _id(dynamic value) =>
    value is Map ? '${value['_id'] ?? ''}' : '${value ?? ''}';
String _display(dynamic value, [String fallback = '—']) =>
    value == null || value.toString().isEmpty ? fallback : value.toString();
String _error(Object error) => error is ApiException
    ? error.message
    : error.toString().replaceFirst('Exception: ', '');

void _message(BuildContext context, String text, {bool error = false}) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(text),
      backgroundColor: error
          ? const Color(0xFFC62828)
          : const Color(0xFF16805D),
    ),
  );
}

class HomeShell extends StatefulWidget {
  const HomeShell({
    required this.api,
    required this.user,
    required this.onLogout,
    required this.onUserUpdated,
    super.key,
  });

  final ApiClient api;
  final Map<String, dynamic> user;
  final Future<void> Function() onLogout;
  final Future<void> Function(Map<String, dynamic>) onUserUpdated;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  static const _titles = [
    'Overview',
    'Parcels',
    'Evidence',
    'Returns',
    'Disputes',
    'Reports',
    'Settings',
    'More',
  ];

  void _navigate(int index) {
    Navigator.of(context).maybePop();
    setState(() => _index = index);
  }

  Widget _page() {
    switch (_index) {
      case 0:
        return DashboardScreen(
          api: widget.api,
          onOpenParcels: () => _navigate(1),
        );
      case 1:
        return ParcelsScreen(api: widget.api);
      case 2:
        return EvidenceScreen(api: widget.api);
      case 3:
        return ReturnsScreen(api: widget.api);
      case 4:
        return DisputesScreen(api: widget.api);
      case 5:
        return ReportsScreen(api: widget.api);
      case 6:
        return SettingsScreen(
          api: widget.api,
          user: widget.user,
          onLogout: widget.onLogout,
          onUserUpdated: widget.onUserUpdated,
        );
      default:
        return MoreScreen(onSelect: _navigate);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomIndex = _index < 3 ? _index : 3;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _titles[_index],
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: CircleAvatar(
              radius: 17,
              backgroundColor: const Color(0xFFFCE8E9),
              child: Text(
                _display(
                  widget.user['fullName'],
                  'P',
                ).substring(0, 1).toUpperCase(),
                style: const TextStyle(
                  color: _red,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
      drawer: Drawer(
        child: SafeArea(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.inventory_2_outlined, color: _red),
                title: const Text(
                  'ParcelProof',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: Text(
                  _display(widget.user['shopName'], 'Seller workspace'),
                ),
              ),
              const Divider(),
              for (final entry in const [
                (0, 'Overview', Icons.dashboard_outlined),
                (1, 'Parcels', Icons.local_shipping_outlined),
                (2, 'Evidence', Icons.verified_user_outlined),
                (3, 'Returns', Icons.assignment_return_outlined),
                (4, 'Disputes', Icons.gavel_outlined),
                (5, 'Reports', Icons.bar_chart_outlined),
                (6, 'Settings', Icons.settings_outlined),
              ])
                ListTile(
                  selected: _index == entry.$1,
                  leading: Icon(entry.$3),
                  title: Text(entry.$2),
                  onTap: () => _navigate(entry.$1),
                ),
              const Spacer(),
              ListTile(
                leading: const Icon(Icons.logout, color: _red),
                title: const Text('Sign out'),
                onTap: () async {
                  Navigator.of(context).pop();
                  await widget.onLogout();
                },
              ),
            ],
          ),
        ),
      ),
      body: SafeArea(child: _page()),
      bottomNavigationBar: NavigationBar(
        selectedIndex: bottomIndex,
        onDestinationSelected: (index) => _navigate(index == 3 ? 7 : index),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.local_shipping_outlined),
            label: 'Parcels',
          ),
          NavigationDestination(
            icon: Icon(Icons.verified_user_outlined),
            label: 'Evidence',
          ),
          NavigationDestination(
            icon: Icon(Icons.grid_view_rounded),
            label: 'More',
          ),
        ],
      ),
    );
  }
}

class MoreScreen extends StatelessWidget {
  const MoreScreen({required this.onSelect, super.key});

  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    const destinations = [
      (
        3,
        'Return inspection',
        'Compare returns with dispatch evidence',
        Icons.assignment_return_outlined,
      ),
      (
        4,
        'Dispute cases',
        'Build and track courier claim dossiers',
        Icons.gavel_outlined,
      ),
      (
        5,
        'Reports & analytics',
        'Review live shipment and evidence metrics',
        Icons.bar_chart_outlined,
      ),
      (
        6,
        'Settings',
        'Seller profile, password, and API connection',
        Icons.settings_outlined,
      ),
    ];
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Business tools',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 12),
        for (final item in destinations)
          Card(
            child: ListTile(
              leading: Icon(item.$4, color: _red),
              title: Text(
                item.$2,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(item.$3),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => onSelect(item.$1),
            ),
          ),
      ],
    );
  }
}

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    required this.api,
    required this.onOpenParcels,
    super.key,
  });

  final ApiClient api;
  final VoidCallback onOpenParcels;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late Future<Map<String, dynamic>> _summary;

  @override
  void initState() {
    super.initState();
    _summary = widget.api.get('/dashboard/summary');
  }

  void _reload() =>
      setState(() => _summary = widget.api.get('/dashboard/summary'));

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _summary,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return _RetryState(
            message: _error(snapshot.error!),
            onRetry: _reload,
          );
        }
        final stats = _map(snapshot.data?['stats']);
        final recent = _list(stats['recentParcels']);
        return RefreshIndicator(
          onRefresh: () async => _reload(),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                'Shipment overview',
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              const Text(
                'Live totals for your seller account.',
                style: TextStyle(color: _muted),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _MetricCard(
                    label: 'All parcels',
                    value: '${stats['totalParcels'] ?? 0}',
                    icon: Icons.inventory_2_outlined,
                  ),
                  _MetricCard(
                    label: 'In transit',
                    value: '${stats['inTransitParcels'] ?? 0}',
                    icon: Icons.local_shipping_outlined,
                  ),
                  _MetricCard(
                    label: 'Delivered',
                    value: '${stats['deliveredParcels'] ?? 0}',
                    icon: Icons.check_circle_outline,
                  ),
                  _MetricCard(
                    label: 'Evidence files',
                    value: '${stats['totalEvidence'] ?? 0}',
                    icon: Icons.verified_user_outlined,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Card(
                child: ListTile(
                  leading: const Icon(
                    Icons.account_balance_wallet_outlined,
                    color: _red,
                  ),
                  title: const Text('Declared inventory value'),
                  subtitle: Text('PKR ${_money(stats['totalDeclaredValue'])}'),
                  trailing: const Icon(Icons.chevron_right),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Recent parcels',
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  TextButton(
                    onPressed: widget.onOpenParcels,
                    child: const Text('View all'),
                  ),
                ],
              ),
              if (recent.isEmpty)
                const _EmptyPanel(
                  title: 'No parcels yet',
                  message: 'Create a shipment record to start protecting your dispatches.',
                )
              else
                for (final parcel in recent)
                  _ParcelTile(parcel: parcel, onTap: widget.onOpenParcels),
            ],
          ),
        );
      },
    );
  }
}

class ParcelsScreen extends StatefulWidget {
  const ParcelsScreen({required this.api, super.key});

  final ApiClient api;

  @override
  State<ParcelsScreen> createState() => _ParcelsScreenState();
}

class _ParcelsScreenState extends State<ParcelsScreen> {
  List<Map<String, dynamic>> _parcels = [];
  bool _loading = true;
  String? _errorMessage;
  String _search = '';
  String _status = 'All';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _errorMessage = null;
    });
    try {
      final response = await widget.api.get(
        '/parcels',
        query: {
          'limit': 100,
          'search': _search,
          'status': _status,
          'sortBy': 'createdAt',
          'order': 'desc',
        },
      );
      setState(() => _parcels = _list(response['parcels']));
    } catch (error) {
      setState(() => _errorMessage = _error(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _editParcel([Map<String, dynamic>? parcel]) async {
    final data = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => ParcelEditorDialog(parcel: parcel),
    );
    if (data == null) return;
    try {
      if (parcel == null) {
        await widget.api.post('/parcels', data);
      } else {
        await widget.api.put('/parcels/${parcel['_id']}', data);
      }
      await _load();
      if (!mounted) return;
      _message(context, parcel == null ? 'Parcel created.' : 'Parcel updated.');
    } catch (error) {
      if (mounted) _message(context, _error(error), error: true);
    }
  }

  Future<void> _updateStatus(Map<String, dynamic> parcel, String status) async {
    try {
      await widget.api.patch('/parcels/${parcel['_id']}/status', {
        'status': status,
      });
      await _load();
    } catch (error) {
      if (mounted) _message(context, _error(error), error: true);
    }
  }

  Future<void> _showDetails(Map<String, dynamic> parcel) async {
    try {
      final response = await widget.api.get('/parcels/${parcel['_id']}');
      final history = await widget.api.get('/parcels/${parcel['_id']}/history');
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(_display(response['parcel']?['parcelCode'])),
          content: SizedBox(
            width: 440,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final field in [
                    ('Order', 'orderId'),
                    ('Product', 'productName'),
                    ('Customer', 'customerName'),
                    ('Phone', 'customerPhone'),
                    ('Courier', 'courierCompany'),
                    ('Tracking', 'trackingNumber'),
                    ('Status', 'shipmentStatus'),
                    ('Address', 'shippingAddress'),
                  ])
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Text(
                        '${field.$1}: ${_display(response['parcel']?[field.$2])}',
                      ),
                    ),
                  const Divider(height: 24),
                  const Text(
                    'Shipment timeline',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  for (final entry in _list(history['history']))
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      leading: const Icon(Icons.circle, size: 10, color: _red),
                      title: Text('${entry['newStatus']}'),
                      subtitle: Text(
                        '${entry['note'] ?? ''}\n${entry['changedAt'] ?? ''}',
                      ),
                    ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    } catch (error) {
      if (mounted) _message(context, _error(error), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText: 'Search parcels',
                  ),
                  onSubmitted: (value) {
                    _search = value;
                    _load();
                  },
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                onPressed: () => _editParcel(),
                tooltip: 'Add parcel',
                icon: const Icon(Icons.add),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: DropdownButtonFormField<String>(
            initialValue: _status,
            decoration: const InputDecoration(labelText: 'Shipment status'),
            items: ['All', ..._shipmentStatuses]
                .map(
                  (status) =>
                      DropdownMenuItem(value: status, child: Text(status)),
                )
                .toList(),
            onChanged: (value) {
              _status = value ?? 'All';
              _load();
            },
          ),
        ),
        if (_errorMessage != null)
          Padding(
            padding: const EdgeInsets.all(16),
            child: _ErrorPanel(message: _errorMessage!, onRetry: _load),
          ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _parcels.isEmpty
              ? const _EmptyPanel(
                  title: 'No matching parcels',
                  message: 'Add a shipment or update the filters.',
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: _parcels.length,
                    itemBuilder: (context, index) {
                      final parcel = _parcels[index];
                      return Card(
                        child: Column(
                          children: [
                            _ParcelTile(
                              parcel: parcel,
                              onTap: () => _showDetails(parcel),
                            ),
                            const Divider(height: 1),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(12, 4, 8, 6),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'PKR ${_money(parcel['declaredValue'])}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: _muted,
                                    ),
                                  ),
                                  Row(
                                    children: [
                                      TextButton.icon(
                                        onPressed: () => _editParcel(parcel),
                                        icon: const Icon(
                                          Icons.edit_outlined,
                                          size: 16,
                                        ),
                                        label: const Text('Edit'),
                                      ),
                                      PopupMenuButton<String>(
                                        tooltip: 'Change shipment status',
                                        onSelected: (value) =>
                                            _updateStatus(parcel, value),
                                        itemBuilder: (_) => _shipmentStatuses
                                            .map(
                                              (status) => PopupMenuItem(
                                                value: status,
                                                child: Text(status),
                                              ),
                                            )
                                            .toList(),
                                        child: const Padding(
                                          padding: EdgeInsets.all(8),
                                          child: Icon(Icons.more_horiz),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }
}

class ParcelEditorDialog extends StatefulWidget {
  const ParcelEditorDialog({this.parcel, super.key});

  final Map<String, dynamic>? parcel;

  @override
  State<ParcelEditorDialog> createState() => _ParcelEditorDialogState();
}

class _ParcelEditorDialogState extends State<ParcelEditorDialog> {
  final _form = GlobalKey<FormState>();
  late final Map<String, TextEditingController> _fields;
  String _courier = 'TCS';
  String _status = 'Booked';

  static const _fieldSpecs = [
    ('orderId', 'Order ID'),
    ('productName', 'Product name'),
    ('quantity', 'Quantity'),
    ('declaredValue', 'Declared value (PKR)'),
    ('customerName', 'Customer name'),
    ('customerPhone', 'Customer phone'),
    ('shippingAddress', 'Shipping address'),
    ('trackingNumber', 'Tracking number'),
    ('notes', 'Notes'),
  ];

  @override
  void initState() {
    super.initState();
    _fields = {
      for (final spec in _fieldSpecs)
        spec.$1: TextEditingController(
          text: _display(
            widget.parcel?[spec.$1],
            spec.$1 == 'quantity' ? '1' : '',
          ),
        ),
    };
    _courier = _display(widget.parcel?['courierCompany'], 'TCS');
    _status = _display(widget.parcel?['shipmentStatus'], 'Booked');
  }

  @override
  void dispose() {
    for (final field in _fields.values) {
      field.dispose();
    }
    super.dispose();
  }

  void _submit() {
    if (!_form.currentState!.validate()) return;
    final value = <String, dynamic>{
      for (final entry in _fields.entries) entry.key: entry.value.text.trim(),
      'courierCompany': _courier,
    };
    if (widget.parcel == null) value['shipmentStatus'] = _status;
    value['quantity'] = int.parse(value['quantity'] as String);
    value['declaredValue'] = double.parse(value['declaredValue'] as String);
    Navigator.pop(context, value);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.parcel == null ? 'New parcel' : 'Edit parcel'),
      content: SizedBox(
        width: 480,
        child: Form(
          key: _form,
          child: SingleChildScrollView(
            child: Column(
              children: [
                for (final spec in _fieldSpecs)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: TextFormField(
                      controller: _fields[spec.$1],
                      keyboardType:
                          ['quantity', 'declaredValue'].contains(spec.$1)
                          ? TextInputType.number
                          : TextInputType.text,
                      maxLines:
                          spec.$1 == 'shippingAddress' || spec.$1 == 'notes'
                          ? 2
                          : 1,
                      decoration: InputDecoration(labelText: spec.$2),
                      validator: (value) {
                        if (widget.parcel != null &&
                            !['quantity', 'declaredValue'].contains(spec.$1) &&
                            (value == null || value.trim().isEmpty) &&
                            spec.$1 != 'notes') {
                          return 'Required';
                        }
                        if (widget.parcel == null &&
                            [
                              'orderId',
                              'productName',
                              'customerName',
                              'customerPhone',
                              'shippingAddress',
                              'trackingNumber',
                            ].contains(spec.$1) &&
                            (value == null || value.trim().isEmpty)) {
                          return 'Required';
                        }
                        if (['quantity', 'declaredValue'].contains(spec.$1)) {
                          final number = num.tryParse(value ?? '');
                          if (number == null ||
                              number < (spec.$1 == 'quantity' ? 1 : 0)) {
                            return 'Enter a valid number';
                          }
                        }
                        return null;
                      },
                    ),
                  ),
                DropdownButtonFormField<String>(
                  initialValue: _courier,
                  decoration: const InputDecoration(labelText: 'Courier'),
                  items: _couriers
                      .map(
                        (courier) => DropdownMenuItem(
                          value: courier,
                          child: Text(courier),
                        ),
                      )
                      .toList(),
                  onChanged: (value) =>
                      setState(() => _courier = value ?? 'TCS'),
                ),
                if (widget.parcel == null) ...[
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: _status,
                    decoration: const InputDecoration(
                      labelText: 'Initial shipment status',
                    ),
                    items: _shipmentStatuses
                        .map(
                          (status) => DropdownMenuItem(
                            value: status,
                            child: Text(status),
                          ),
                        )
                        .toList(),
                    onChanged: (value) =>
                        setState(() => _status = value ?? 'Booked'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Save parcel')),
      ],
    );
  }
}

class _ParcelTile extends StatelessWidget {
  const _ParcelTile({required this.parcel, required this.onTap});

  final Map<String, dynamic> parcel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: const CircleAvatar(
        backgroundColor: Color(0xFFFCE8E9),
        child: Icon(Icons.inventory_2_outlined, color: _red),
      ),
      title: Text(
        _display(parcel['parcelCode']),
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      subtitle: Text(
        '${_display(parcel['customerName'])} · ${_display(parcel['courierCompany'])}\n${_display(parcel['trackingNumber'])}',
        maxLines: 2,
      ),
      trailing: _StatusPill(status: _display(parcel['shipmentStatus'])),
      isThreeLine: true,
    );
  }
}

class EvidenceScreen extends StatefulWidget {
  const EvidenceScreen({required this.api, super.key});

  final ApiClient api;

  @override
  State<EvidenceScreen> createState() => _EvidenceScreenState();
}

class _EvidenceScreenState extends State<EvidenceScreen> {
  List<Map<String, dynamic>> _evidence = [];
  bool _loading = true;
  String _search = '';
  String _type = 'All';
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _errorMessage = null;
    });
    try {
      final response = await widget.api.get(
        '/evidence',
        query: {'search': _search, 'evidenceType': _type, 'limit': 100},
      );
      setState(() => _evidence = _list(response['evidence']));
    } catch (error) {
      setState(() => _errorMessage = _error(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _upload() async {
    final selected = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['jpg', 'jpeg', 'png', 'webp', 'mp4', 'pdf'],
    );
    if (selected.isEmpty || !mounted) return;
    final file = selected.single;
    int? fileSize;
    try {
      fileSize = await file.length();
    } catch (error) {
      if (mounted) _message(context, _error(error), error: true);
      return;
    }
    if (!mounted) return;
    if (fileSize == null) {
      _message(
        context,
        'Could not determine the selected file size.',
        error: true,
      );
      return;
    }
    final maxSize = file.extension?.toLowerCase() == 'mp4'
        ? 50 * 1024 * 1024
        : 10 * 1024 * 1024;
    if (fileSize > maxSize) {
      _message(
        context,
        'File exceeds the ${file.extension?.toLowerCase() == 'mp4' ? '50 MB video' : '10 MB'} limit.',
        error: true,
      );
      return;
    }
    try {
      final parcelsResponse = await widget.api.get(
        '/parcels',
        query: {'limit': 100},
      );
      final parcels = _list(parcelsResponse['parcels']);
      if (!mounted) return;
      if (parcels.isEmpty) {
        _message(
          context,
          'Register a parcel before uploading evidence.',
          error: true,
        );
        return;
      }
      final choice = await showDialog<({String parcelId, String evidenceType})>(
        context: context,
        builder: (_) => _UploadDialog(parcels: parcels),
      );
      if (choice == null) return;
      await widget.api.uploadEvidence(
        file: file,
        parcelId: choice.parcelId,
        evidenceType: choice.evidenceType,
      );
      await _load();
      if (!mounted) return;
      _message(context, 'Evidence uploaded and SHA-256 fingerprint recorded.');
    } catch (error) {
      if (mounted) _message(context, _error(error), error: true);
    }
  }

  Future<void> _verify(Map<String, dynamic> item) async {
    try {
      final response = await widget.api.get('/evidence/${item['_id']}/verify');
      final verification = _map(response['verification']);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(
            verification['isValid'] == true
                ? 'Integrity verified'
                : 'Integrity check failed',
          ),
          content: SelectableText(
            'File: ${item['originalFilename']}\n'
            'Result: ${verification['isValid'] == true ? 'Matching SHA-256' : 'Hash mismatch or file unavailable'}\n'
            'Expected: ${verification['expectedHash'] ?? item['sha256Hash']}\n'
            'Computed: ${verification['computedHash'] ?? 'Unavailable'}\n\n'
            'Cryptographic verification confirms the uploaded file bytes have not changed; it does not certify the physical parcel contents.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    } catch (error) {
      if (mounted) _message(context, _error(error), error: true);
    }
  }

  Future<void> _preview(Map<String, dynamic> item) async {
    final id = item['_id'];
    final mimeType = '${item['mimeType'] ?? ''}';
    try {
      if (mimeType.startsWith('video/')) {
        await showDialog<void>(
          context: context,
          builder: (_) =>
              _VideoPreviewDialog(api: widget.api, evidenceId: '$id'),
        );
        return;
      }
      final bytes = await widget.api.download(
        '/evidence/$id/download',
        query: {'inline': true},
      );
      if (!mounted) return;
      if (mimeType == 'application/pdf') {
        await Printing.layoutPdf(onLayout: (_) async => bytes);
      } else if (mimeType.startsWith('image/')) {
        await showDialog<void>(
          context: context,
          builder: (context) => Dialog(
            child: InteractiveViewer(
              child: Image.memory(bytes, fit: BoxFit.contain),
            ),
          ),
        );
      } else {
        _message(
          context,
          'Preview is not available for this file type.',
          error: true,
        );
      }
    } catch (error) {
      if (mounted) _message(context, _error(error), error: true);
    }
  }

  Future<void> _download(Map<String, dynamic> item) async {
    try {
      final bytes = await widget.api.download(
        '/evidence/${item['_id']}/download',
        query: {'inline': false},
      );
      final path = await FilePicker.saveFile(
        fileName: _display(item['originalFilename'], 'evidence'),
        bytes: bytes,
      );
      if (mounted && path != null) _message(context, 'Evidence file saved.');
    } catch (error) {
      if (mounted) _message(context, _error(error), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.search),
                        hintText: 'Search filenames',
                      ),
                      onSubmitted: (value) {
                        _search = value;
                        _load();
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: _upload,
                    tooltip: 'Upload evidence',
                    icon: const Icon(Icons.upload_file),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: _type,
                decoration: const InputDecoration(
                  labelText: 'Evidence category',
                ),
                items: ['All', ..._evidenceTypes]
                    .map(
                      (value) =>
                          DropdownMenuItem(value: value, child: Text(value)),
                    )
                    .toList(),
                onChanged: (value) {
                  _type = value ?? 'All';
                  _load();
                },
              ),
            ],
          ),
        ),
        if (_errorMessage != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _ErrorPanel(message: _errorMessage!, onRetry: _load),
          ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _evidence.isEmpty
              ? const _EmptyPanel(
                  title: 'No evidence files',
                  message: 'Upload a packing photo, video, label, or receipt for a parcel.',
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: _evidence.length,
                    itemBuilder: (context, index) {
                      final item = _evidence[index];
                      final parcel = _map(item['parcelId']);
                      return Card(
                        child: ListTile(
                          leading: const CircleAvatar(
                            backgroundColor: Color(0xFFFCE8E9),
                            child: Icon(
                              Icons.insert_drive_file_outlined,
                              color: _red,
                            ),
                          ),
                          title: Text(
                            _display(item['originalFilename']),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            '${_display(item['evidenceType'])} · ${_display(parcel['parcelCode'])}\nSHA-256 ${_display(item['sha256Hash']).substring(0, _display(item['sha256Hash']).length.clamp(0, 16))}',
                            maxLines: 2,
                          ),
                          isThreeLine: true,
                          trailing: PopupMenuButton<String>(
                            onSelected: (value) => value == 'verify'
                                ? _verify(item)
                                : value == 'preview'
                                ? _preview(item)
                                : _download(item),
                            itemBuilder: (_) => const [
                              PopupMenuItem(
                                value: 'preview',
                                child: Text('Preview file'),
                              ),
                              PopupMenuItem(
                                value: 'verify',
                                child: Text('Verify integrity'),
                              ),
                              PopupMenuItem(
                                value: 'download',
                                child: Text('Download file'),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }
}

class _VideoPreviewDialog extends StatefulWidget {
  const _VideoPreviewDialog({required this.api, required this.evidenceId});

  final ApiClient api;
  final String evidenceId;

  @override
  State<_VideoPreviewDialog> createState() => _VideoPreviewDialogState();
}

class _VideoPreviewDialogState extends State<_VideoPreviewDialog> {
  VideoPlayerController? _controller;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    final uri = Uri.parse(
      '${widget.api.baseUrl}/evidence/${widget.evidenceId}/download?inline=true',
    );
    VideoPlayerController? controller;
    try {
      controller = VideoPlayerController.networkUrl(
        uri,
        httpHeaders: {
          if (widget.api.token != null)
            'Authorization': 'Bearer ${widget.api.token}',
        },
      );
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() => _controller = controller);
    } catch (error) {
      await controller?.dispose();
      if (mounted) setState(() => _error = error);
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    return AlertDialog(
      title: const Text('Video evidence'),
      content: SizedBox(
        width: 520,
        child: _error != null
            ? Text(
                _error.toString(),
                style: const TextStyle(color: Color(0xFFC62828)),
              )
            : controller == null
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: CircularProgressIndicator(),
                ),
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AspectRatio(
                    aspectRatio: controller.value.aspectRatio,
                    child: VideoPlayer(controller),
                  ),
                  IconButton(
                    onPressed: () async {
                      if (controller.value.isPlaying) {
                        await controller.pause();
                      } else {
                        await controller.play();
                      }
                      if (mounted) setState(() {});
                    },
                    icon: Icon(
                      controller.value.isPlaying
                          ? Icons.pause_circle
                          : Icons.play_circle,
                    ),
                    iconSize: 36,
                  ),
                ],
              ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
      ],
    );
  }
}

class _UploadDialog extends StatefulWidget {
  const _UploadDialog({required this.parcels});

  final List<Map<String, dynamic>> parcels;

  @override
  State<_UploadDialog> createState() => _UploadDialogState();
}

class _UploadDialogState extends State<_UploadDialog> {
  String? _parcelId;
  String _type = _evidenceTypes.first;

  @override
  void initState() {
    super.initState();
    _parcelId = _id(widget.parcels.first);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Link evidence to parcel'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DropdownButtonFormField<String>(
            initialValue: _parcelId,
            decoration: const InputDecoration(labelText: 'Parcel'),
            items: widget.parcels
                .map(
                  (parcel) => DropdownMenuItem(
                    value: _id(parcel),
                    child: Text(
                      '${parcel['parcelCode']} · ${parcel['orderId']}',
                    ),
                  ),
                )
                .toList(),
            onChanged: (value) => setState(() => _parcelId = value),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _type,
            decoration: const InputDecoration(labelText: 'Evidence type'),
            items: _evidenceTypes
                .map((type) => DropdownMenuItem(value: type, child: Text(type)))
                .toList(),
            onChanged: (value) =>
                setState(() => _type = value ?? _evidenceTypes.first),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _parcelId == null
              ? null
              : () => Navigator.pop(context, (
                  parcelId: _parcelId!,
                  evidenceType: _type,
                )),
          child: const Text('Upload'),
        ),
      ],
    );
  }
}

class ReturnsScreen extends StatefulWidget {
  const ReturnsScreen({required this.api, super.key});

  final ApiClient api;

  @override
  State<ReturnsScreen> createState() => _ReturnsScreenState();
}

class _ReturnsScreenState extends State<ReturnsScreen> {
  List<Map<String, dynamic>> _returns = [];
  List<Map<String, dynamic>> _parcels = [];
  bool _loading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _errorMessage = null;
    });
    try {
      final result = await Future.wait([
        widget.api.get('/returns'),
        widget.api.get('/parcels', query: {'limit': 100}),
      ]);
      setState(() {
        _returns = _list(result[0]['returns']);
        _parcels = _list(result[1]['parcels']);
      });
    } catch (error) {
      setState(() => _errorMessage = _error(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _create() async {
    if (_parcels.isEmpty) {
      _message(
        context,
        'Register a parcel before starting a return audit.',
        error: true,
      );
      return;
    }
    final values = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _NewRecordDialog(
        parcels: _parcels,
        title: 'Start return audit',
        amount: false,
      ),
    );
    if (values == null) return;
    try {
      final response = await widget.api.post('/returns', values);
      await _load();
      final id = _id(response['audit']);
      if (!mounted) return;
      await _editAudit(
        _returns.firstWhere(
          (item) => item['_id'] == id,
          orElse: () => _map(response['audit']),
        ),
      );
    } catch (error) {
      if (mounted) _message(context, _error(error), error: true);
    }
  }

  Future<void> _editAudit(Map<String, dynamic> audit) async {
    final parcelId = _id(audit['parcelId']);
    try {
      final result = await widget.api.get('/parcels/$parcelId/evidence');
      if (!mounted) return;
      final updated = await showDialog<Map<String, dynamic>>(
        context: context,
        builder: (_) => _ReturnEditorDialog(
          audit: audit,
          evidence: _list(result['evidence']),
        ),
      );
      if (updated == null) return;
      if (updated['delete'] == true) {
        await widget.api.delete('/returns/${audit['_id']}');
        await _load();
        return;
      }
      await widget.api.put('/returns/${audit['_id']}', updated);
      await _load();
      if (mounted) _message(context, 'Return inspection saved.');
    } catch (error) {
      if (mounted) _message(context, _error(error), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _RecordList(
      title: 'Return audits',
      description: 'Inspect customer returns against original parcel records.',
      icon: Icons.assignment_return_outlined,
      loading: _loading,
      error: _errorMessage,
      records: _returns,
      codeKey: 'auditCode',
      statusKey: 'status',
      detail: (item) =>
          '${_display(_map(item['parcelId'])['parcelCode'])} · ${item['reason']}',
      emptyTitle: 'No return audits',
      emptyMessage: 'Create a return inspection when a parcel is sent back.',
      onRetry: _load,
      onCreate: _create,
      onTap: _editAudit,
    );
  }
}

class _NewRecordDialog extends StatefulWidget {
  const _NewRecordDialog({
    required this.parcels,
    required this.title,
    required this.amount,
    this.returnAudits = const [],
  });

  final List<Map<String, dynamic>> parcels;
  final String title;
  final bool amount;
  final List<Map<String, dynamic>> returnAudits;

  @override
  State<_NewRecordDialog> createState() => _NewRecordDialogState();
}

class _NewRecordDialogState extends State<_NewRecordDialog> {
  final _form = GlobalKey<FormState>();
  final _reason = TextEditingController();
  final _amount = TextEditingController();
  String? _parcelId;
  String? _returnAuditId;

  @override
  void initState() {
    super.initState();
    _parcelId = _id(widget.parcels.first);
  }

  @override
  void dispose() {
    _reason.dispose();
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: 440,
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: _parcelId,
                decoration: const InputDecoration(labelText: 'Parcel'),
                items: widget.parcels
                    .map(
                      (parcel) => DropdownMenuItem(
                        value: _id(parcel),
                        child: Text(
                          '${parcel['parcelCode']} · ${parcel['orderId']}',
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (value) => setState(() {
                  _parcelId = value;
                  _returnAuditId = null;
                }),
              ),
              const SizedBox(height: 12),
              if (widget.amount && widget.returnAudits.isNotEmpty) ...[
                DropdownButtonFormField<String>(
                  initialValue: _returnAuditId,
                  decoration: const InputDecoration(
                    labelText: 'Related return audit (optional)',
                  ),
                  items: [
                    const DropdownMenuItem<String>(
                      value: null,
                      child: Text('No return audit'),
                    ),
                    ...widget.returnAudits
                        .where((audit) => _id(audit['parcelId']) == _parcelId)
                        .map(
                          (audit) => DropdownMenuItem(
                            value: _id(audit),
                            child: Text(
                              '${audit['auditCode']} · ${audit['status']}',
                            ),
                          ),
                        ),
                  ],
                  onChanged: (value) => setState(() => _returnAuditId = value),
                ),
                const SizedBox(height: 12),
              ],
              if (widget.amount) ...[
                TextFormField(
                  controller: _amount,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Claim amount (PKR)',
                  ),
                  validator: (value) => (num.tryParse(value ?? '') ?? -1) < 0
                      ? 'Enter a non-negative amount'
                      : null,
                ),
                const SizedBox(height: 12),
              ],
              TextFormField(
                controller: _reason,
                minLines: 2,
                maxLines: 4,
                maxLength: 1000,
                decoration: InputDecoration(
                  labelText: widget.amount ? 'Claim reason' : 'Return reason',
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'This field is required.'
                    : null,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            if (!_form.currentState!.validate() || _parcelId == null) return;
            Navigator.pop(context, {
              'parcelId': _parcelId,
              'reason': _reason.text.trim(),
              if (widget.amount) 'claimAmount': double.parse(_amount.text),
              if (widget.amount && _returnAuditId != null)
                'returnAuditId': _returnAuditId,
              if (!widget.amount)
                'returnDate': DateTime.now().toIso8601String(),
            });
          },
          child: const Text('Create'),
        ),
      ],
    );
  }
}

class _ReturnEditorDialog extends StatefulWidget {
  const _ReturnEditorDialog({required this.audit, required this.evidence});

  final Map<String, dynamic> audit;
  final List<Map<String, dynamic>> evidence;

  @override
  State<_ReturnEditorDialog> createState() => _ReturnEditorDialogState();
}

class _ReturnEditorDialogState extends State<_ReturnEditorDialog> {
  late final TextEditingController _reason;
  late final TextEditingController _notes;
  late String _status;
  late Map<String, dynamic> _condition;
  late Set<String> _selectedEvidence;

  static const _checks = {
    'outerBoxIntact': 'Outer box intact',
    'securitySealIntact': 'Security seal intact',
    'accessoriesPresent': 'Accessories present',
    'itemMatchesOriginal': 'Item matches original dispatch',
  };

  @override
  void initState() {
    super.initState();
    _reason = TextEditingController(text: '${widget.audit['reason'] ?? ''}');
    final condition = _map(widget.audit['condition']);
    _condition = {for (final key in _checks.keys) key: condition[key] == true};
    _notes = TextEditingController(text: '${condition['notes'] ?? ''}');
    _status = _display(widget.audit['status'], _returnStatuses.first);
    _selectedEvidence = _list(widget.audit['evidenceIds'])
        .map((item) => _id(item))
        .toSet();
  }

  @override
  void dispose() {
    _reason.dispose();
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_display(widget.audit['auditCode'], 'Return inspection')),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: _reason,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Reported reason'),
              ),
              const SizedBox(height: 16),
              const Text(
                'Condition checklist',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              for (final entry in _checks.entries)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    entry.value,
                    style: const TextStyle(fontSize: 14),
                  ),
                  value: _condition[entry.key] == true,
                  onChanged: (value) =>
                      setState(() => _condition[entry.key] = value == true),
                ),
              TextFormField(
                controller: _notes,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Inspection notes',
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Attach evidence',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              if (widget.evidence.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text('No evidence uploaded for this parcel.'),
                ),
              for (final item in widget.evidence)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    _display(item['originalFilename']),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(_display(item['evidenceType'])),
                  value: _selectedEvidence.contains(_id(item)),
                  onChanged: (value) => setState(() {
                    if (value == true) {
                      _selectedEvidence.add(_id(item));
                    } else {
                      _selectedEvidence.remove(_id(item));
                    }
                  }),
                ),
              DropdownButtonFormField<String>(
                initialValue: _status,
                decoration: const InputDecoration(labelText: 'Audit outcome'),
                items: _returnStatuses
                    .map(
                      (status) =>
                          DropdownMenuItem(value: status, child: Text(status)),
                    )
                    .toList(),
                onChanged: (value) =>
                    setState(() => _status = value ?? _returnStatuses.first),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, {'delete': true}),
          child: const Text('Delete', style: TextStyle(color: _red)),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, {
            'reason': _reason.text.trim(),
            'status': _status,
            'condition': {..._condition, 'notes': _notes.text.trim()},
            'evidenceIds': _selectedEvidence.toList(),
          }),
          child: const Text('Save'),
        ),
      ],
    );
  }
}

class DisputesScreen extends StatefulWidget {
  const DisputesScreen({required this.api, super.key});

  final ApiClient api;

  @override
  State<DisputesScreen> createState() => _DisputesScreenState();
}

class _DisputesScreenState extends State<DisputesScreen> {
  List<Map<String, dynamic>> _disputes = [];
  List<Map<String, dynamic>> _parcels = [];
  List<Map<String, dynamic>> _returnAudits = [];
  bool _loading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _errorMessage = null;
    });
    try {
      final result = await Future.wait([
        widget.api.get('/disputes'),
        widget.api.get('/parcels', query: {'limit': 100}),
        widget.api.get('/returns'),
      ]);
      setState(() {
        _disputes = _list(result[0]['disputes']);
        _parcels = _list(result[1]['parcels']);
        _returnAudits = _list(result[2]['returns']);
      });
    } catch (error) {
      setState(() => _errorMessage = _error(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _create() async {
    if (_parcels.isEmpty) {
      _message(
        context,
        'Register a parcel before creating a dispute.',
        error: true,
      );
      return;
    }
    final values = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => _NewRecordDialog(
        parcels: _parcels,
        returnAudits: _returnAudits,
        title: 'Create claim dossier',
        amount: true,
      ),
    );
    if (values == null) return;
    try {
      final response = await widget.api.post('/disputes', values);
      await _load();
      final id = _id(response['dispute']);
      if (!mounted) return;
      await _editCase(
        _disputes.firstWhere(
          (item) => item['_id'] == id,
          orElse: () => _map(response['dispute']),
        ),
      );
    } catch (error) {
      if (mounted) _message(context, _error(error), error: true);
    }
  }

  Future<void> _editCase(Map<String, dynamic> dispute) async {
    final parcelId = _id(dispute['parcelId']);
    try {
      final result = await widget.api.get('/parcels/$parcelId/evidence');
      if (!mounted) return;
      final updated = await showDialog<Map<String, dynamic>>(
        context: context,
        builder: (_) => _DisputeEditorDialog(
          dispute: dispute,
          evidence: _list(result['evidence']),
        ),
      );
      if (updated == null) return;
      if (updated['delete'] == true) {
        await widget.api.delete('/disputes/${dispute['_id']}');
        await _load();
        return;
      }
      await widget.api.put('/disputes/${dispute['_id']}', updated);
      await _load();
      if (mounted) _message(context, 'Dispute dossier saved.');
    } catch (error) {
      if (mounted) _message(context, _error(error), error: true);
    }
  }

  @override
  Widget build(BuildContext context) => _RecordList(
    title: 'Dispute cases',
    description: 'Assemble parcel evidence and track courier claim outcomes.',
    icon: Icons.gavel_outlined,
    loading: _loading,
    error: _errorMessage,
    records: _disputes,
    codeKey: 'caseCode',
    statusKey: 'status',
    detail: (item) =>
        '${_map(item['parcelId'])['parcelCode'] ?? ''} · PKR ${_money(item['claimAmount'])} · ${item['reason']}',
    emptyTitle: 'No dispute dossiers',
    emptyMessage:
        'Create a case to document a courier claim and its resolution.',
    onRetry: _load,
    onCreate: _create,
    onTap: _editCase,
  );
}

class _DisputeEditorDialog extends StatefulWidget {
  const _DisputeEditorDialog({required this.dispute, required this.evidence});

  final Map<String, dynamic> dispute;
  final List<Map<String, dynamic>> evidence;

  @override
  State<_DisputeEditorDialog> createState() => _DisputeEditorDialogState();
}

class _DisputeEditorDialogState extends State<_DisputeEditorDialog> {
  late final TextEditingController _reason;
  late final TextEditingController _amount;
  late final TextEditingController _note;
  late String _status;
  late Set<String> _selectedEvidence;

  @override
  void initState() {
    super.initState();
    _reason = TextEditingController(text: '${widget.dispute['reason'] ?? ''}');
    _amount = TextEditingController(
      text: '${widget.dispute['claimAmount'] ?? 0}',
    );
    _note = TextEditingController();
    _status = _display(widget.dispute['status'], _disputeStatuses.first);
    _selectedEvidence = _list(widget.dispute['evidenceIds'])
        .map((item) => _id(item))
        .toSet();
  }

  @override
  void dispose() {
    _reason.dispose();
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _printDossier() async {
    final document = pw.Document();
    final parcel = _map(widget.dispute['parcelId']);
    document.addPage(
      pw.MultiPage(
        build: (_) => [
          pw.Text(
            'ParcelProof — Courier Claim Dossier',
            style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 18),
          pw.Text('Case: ${widget.dispute['caseCode']}'),
          pw.Text('Parcel: ${parcel['parcelCode'] ?? ''}'),
          pw.Text('Courier: ${parcel['courierCompany'] ?? ''}'),
          pw.Text('Tracking: ${parcel['trackingNumber'] ?? ''}'),
          pw.Text('Status: $_status'),
          pw.Text('Claim amount: PKR ${_amount.text}'),
          pw.SizedBox(height: 14),
          pw.Text(
            'Claim description',
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
          ),
          pw.Text(_reason.text),
          pw.SizedBox(height: 14),
          pw.Text(
            'Attached evidence',
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
          ),
          ...widget.evidence
              .where((item) => _selectedEvidence.contains(_id(item)))
              .map(
                (item) => pw.Text(
                  '${item['originalFilename']} — SHA-256 ${item['sha256Hash']}',
                ),
              ),
          pw.SizedBox(height: 14),
          pw.Text(
            'Activity history',
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
          ),
          ..._list(widget.dispute['timeline']).map(
            (item) => pw.Text(
              '${item['status']} — ${item['note']} (${item['changedAt']})',
            ),
          ),
        ],
      ),
    );
    await Printing.layoutPdf(onLayout: (_) async => document.save());
  }

  @override
  Widget build(BuildContext context) {
    final parcel = _map(widget.dispute['parcelId']);
    final timeline = _list(widget.dispute['timeline']).reversed.toList();
    return AlertDialog(
      title: Text(_display(widget.dispute['caseCode'], 'Claim dossier')),
      content: SizedBox(
        width: 500,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${_display(parcel['parcelCode'])} · ${_display(parcel['courierCompany'])}',
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _reason,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Claim description',
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _amount,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Claim amount (PKR)',
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Supporting evidence',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              if (widget.evidence.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text('No evidence uploaded for this parcel.'),
                ),
              for (final item in widget.evidence)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    _display(item['originalFilename']),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text('SHA-256 ${_shortHash(item['sha256Hash'])}'),
                  value: _selectedEvidence.contains(_id(item)),
                  onChanged: (value) => setState(() {
                    if (value == true) {
                      _selectedEvidence.add(_id(item));
                    } else {
                      _selectedEvidence.remove(_id(item));
                    }
                  }),
                ),
              const SizedBox(height: 8),
              const Text(
                'Case timeline',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              for (final item in timeline)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  leading: const Icon(Icons.circle, size: 10, color: _red),
                  title: Text('${item['status']}'),
                  subtitle: Text(
                    '${item['note'] ?? ''}\n${item['changedAt'] ?? ''}',
                  ),
                ),
              TextFormField(
                controller: _note,
                decoration: const InputDecoration(
                  labelText: 'Status update note (optional)',
                ),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: _status,
                decoration: const InputDecoration(labelText: 'Case status'),
                items: _disputeStatuses
                    .map(
                      (status) =>
                          DropdownMenuItem(value: status, child: Text(status)),
                    )
                    .toList(),
                onChanged: (value) =>
                    setState(() => _status = value ?? _disputeStatuses.first),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () async {
            Navigator.pop(context);
            await _printDossier();
          },
          child: const Text('Print / PDF'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, {'delete': true}),
          child: const Text('Delete', style: TextStyle(color: _red)),
        ),
        FilledButton(
          onPressed: () {
            final amount = num.tryParse(_amount.text);
            if (_reason.text.trim().isEmpty || amount == null || amount < 0) {
              _message(
                context,
                'Enter a claim description and a valid non-negative amount.',
                error: true,
              );
              return;
            }
            Navigator.pop(context, {
              'reason': _reason.text.trim(),
              'claimAmount': amount,
              'status': _status,
              'evidenceIds': _selectedEvidence.toList(),
              'note': _note.text.trim(),
            });
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({required this.api, super.key});

  final ApiClient api;

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  DateTime _from = DateTime.now().subtract(const Duration(days: 29));
  DateTime _to = DateTime.now();
  String _courier = 'All';
  Map<String, dynamic>? _report;
  bool _loading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _generate();
  }

  Future<void> _generate() async {
    setState(() {
      _loading = true;
      _errorMessage = null;
    });
    try {
      final result = await widget.api.get(
        '/reports/summary',
        query: {
          'from': _from.toIso8601String().substring(0, 10),
          'to': _to.toIso8601String().substring(0, 10),
          'courier': _courier,
        },
      );
      setState(() => _report = _map(result['report']));
    } catch (error) {
      setState(() => _errorMessage = _error(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _pickDate({required bool start}) async {
    final selected = await showDatePicker(
      context: context,
      initialDate: start ? _from : _to,
      firstDate: DateTime(2010),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (selected == null) return;
    setState(() {
      if (start) {
        _from = selected;
      } else {
        _to = selected;
      }
    });
  }

  Future<void> _exportCsv() async {
    try {
      final bytes = await widget.api.download(
        '/reports/parcels.csv',
        query: {
          'from': _from.toIso8601String().substring(0, 10),
          'to': _to.toIso8601String().substring(0, 10),
          'courier': _courier,
        },
      );
      final path = await FilePicker.saveFile(
        fileName: 'parcelproof-parcels.csv',
        bytes: bytes,
      );
      if (mounted && path != null) _message(context, 'CSV report saved.');
    } catch (error) {
      if (mounted) _message(context, _error(error), error: true);
    }
  }

  Future<void> _printPdf() async {
    if (_report == null) return;
    final report = _report!;
    final byCourier = _map(report['byCourier']);
    final byStatus = _map(report['byStatus']);
    final document = pw.Document();
    document.addPage(
      pw.MultiPage(
        build: (_) => [
          pw.Text(
            'ParcelProof ? Shipment & Evidence Report',
            style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 8),
          pw.Text(
            'Period: ${_from.toIso8601String().substring(0, 10)} to ${_to.toIso8601String().substring(0, 10)} ? Courier: $_courier',
          ),
          pw.SizedBox(height: 16),
          pw.Text('Shipments: ${report['totalParcels'] ?? 0}'),
          pw.Text(
            'Delivered: ${report['deliveredParcels'] ?? 0} (${_display(report['deliveryRate'], '0')}%)',
          ),
          pw.Text('Declared value: PKR ${_money(report['declaredValue'])}'),
          pw.Text(
            'Evidence coverage: ${_display(report['evidenceCoverage'], '0')}%',
          ),
          pw.Text(
            'Dispute settlement rate: ${_display(report['disputeSettlementRate'], '0')}%',
          ),
          pw.SizedBox(height: 16),
          pw.Text(
            'Courier performance',
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
          ),
          pw.TableHelper.fromTextArray(
            headers: const [
              'Courier',
              'Shipments',
              'Delivered',
              'Rate',
              'Declared value (PKR)',
            ],
            data: byCourier.entries.map((entry) {
              final item = _map(entry.value);
              return [
                entry.key,
                '${item['parcels'] ?? 0}',
                '${item['delivered'] ?? 0}',
                '${item['deliveryRate'] ?? 0}%',
                _money(item['declaredValue']),
              ];
            }).toList(),
          ),
          pw.SizedBox(height: 16),
          pw.Text(
            'Shipment status',
            style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
          ),
          ...byStatus.entries.map(
            (entry) => pw.Text('${entry.key}: ${entry.value}'),
          ),
        ],
      ),
    );
    await Printing.layoutPdf(onLayout: (_) async => document.save());
  }

  @override
  Widget build(BuildContext context) {
    final report = _report;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Live performance report',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        const Text(
          'Metrics are calculated from stored ParcelProof records.',
          style: TextStyle(color: _muted),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _pickDate(start: true),
                        child: Text(
                          'From ${_from.toIso8601String().substring(0, 10)}',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _pickDate(start: false),
                        child: Text(
                          'To ${_to.toIso8601String().substring(0, 10)}',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: _courier,
                  decoration: const InputDecoration(labelText: 'Courier'),
                  items: ['All', ..._couriers]
                      .map(
                        (value) =>
                            DropdownMenuItem(value: value, child: Text(value)),
                      )
                      .toList(),
                  onChanged: (value) =>
                      setState(() => _courier = value ?? 'All'),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _loading ? null : _generate,
                    child: Text(_loading ? 'Generating...' : 'Generate report'),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_errorMessage != null)
          _ErrorPanel(message: _errorMessage!, onRetry: _generate),
        if (report != null) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _MetricCard(
                label: 'Shipments',
                value: '${report['totalParcels'] ?? 0}',
                icon: Icons.local_shipping_outlined,
              ),
              _MetricCard(
                label: 'Delivery rate',
                value: '${_display(report['deliveryRate'], '0')}%',
                icon: Icons.check_circle_outline,
              ),
              _MetricCard(
                label: 'Evidence coverage',
                value: '${_display(report['evidenceCoverage'], '0')}%',
                icon: Icons.verified_user_outlined,
              ),
              _MetricCard(
                label: 'Settled cases',
                value:
                    '${report['settledDisputes'] ?? 0}/${report['disputeCases'] ?? 0}',
                icon: Icons.gavel_outlined,
              ),
            ],
          ),
          Card(
            child: ListTile(
              title: const Text('Declared value'),
              subtitle: Text('PKR ${_money(report['declaredValue'])}'),
              trailing: Text(
                '${report['returnAudits'] ?? 0} return audits',
                style: const TextStyle(color: _muted),
              ),
            ),
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Courier performance',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  for (final entry in _map(report['byCourier']).entries)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(entry.key),
                      subtitle: Text(
                        '${_map(entry.value)['delivered']}/${_map(entry.value)['parcels']} delivered',
                      ),
                      trailing: Text('${_map(entry.value)['deliveryRate']}%'),
                    ),
                  if (_map(report['byCourier']).isEmpty)
                    const Text('No shipments match the selected filters.'),
                ],
              ),
            ),
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Shipment status',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  for (final entry in _map(report['byStatus']).entries)
                    ListTile(
                      title: Text(entry.key),
                      trailing: Text('${entry.value}'),
                    ),
                ],
              ),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _exportCsv,
                  icon: const Icon(Icons.table_view_outlined),
                  label: const Text('Export CSV'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton.icon(
                  onPressed: _printPdf,
                  icon: const Icon(Icons.picture_as_pdf_outlined),
                  label: const Text('Print PDF'),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    required this.api,
    required this.user,
    required this.onLogout,
    required this.onUserUpdated,
    super.key,
  });

  final ApiClient api;
  final Map<String, dynamic> user;
  final Future<void> Function() onLogout;
  final Future<void> Function(Map<String, dynamic>) onUserUpdated;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _profileKey = GlobalKey<FormState>();
  final _passwordKey = GlobalKey<FormState>();
  late final TextEditingController _fullName;
  late final TextEditingController _shopName;
  late final TextEditingController _phone;
  late final TextEditingController _address;
  late final TextEditingController _apiUrl;
  final _currentPassword = TextEditingController();
  final _newPassword = TextEditingController();
  final _confirmPassword = TextEditingController();
  bool _savingProfile = false;
  bool _savingPassword = false;
  bool _savingUrl = false;

  @override
  void initState() {
    super.initState();
    _fullName = TextEditingController(text: '${widget.user['fullName'] ?? ''}');
    _shopName = TextEditingController(text: '${widget.user['shopName'] ?? ''}');
    _phone = TextEditingController(text: '${widget.user['phone'] ?? ''}');
    _address = TextEditingController(
      text: '${widget.user['shopAddress'] ?? ''}',
    );
    _apiUrl = TextEditingController(text: widget.api.baseUrl);
  }

  @override
  void dispose() {
    _fullName.dispose();
    _shopName.dispose();
    _phone.dispose();
    _address.dispose();
    _apiUrl.dispose();
    _currentPassword.dispose();
    _newPassword.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    if (!_profileKey.currentState!.validate()) return;
    setState(() => _savingProfile = true);
    try {
      final response = await widget.api.put('/auth/profile', {
        'fullName': _fullName.text.trim(),
        'shopName': _shopName.text.trim(),
        'phone': _phone.text.trim(),
        'shopAddress': _address.text.trim(),
      });
      final user = _map(response['user']);
      await widget.onUserUpdated(user);
      if (mounted) _message(context, 'Seller profile updated.');
    } catch (error) {
      if (mounted) _message(context, _error(error), error: true);
    } finally {
      if (mounted) setState(() => _savingProfile = false);
    }
  }

  Future<void> _changePassword() async {
    if (!_passwordKey.currentState!.validate()) return;
    setState(() => _savingPassword = true);
    try {
      await widget.api.put('/auth/change-password', {
        'currentPassword': _currentPassword.text,
        'newPassword': _newPassword.text,
        'confirmNewPassword': _confirmPassword.text,
      });
      _currentPassword.clear();
      _newPassword.clear();
      _confirmPassword.clear();
      if (mounted) _message(context, 'Password changed.');
    } catch (error) {
      if (mounted) _message(context, _error(error), error: true);
    } finally {
      if (mounted) setState(() => _savingPassword = false);
    }
  }

  Future<void> _saveApiUrl() async {
    setState(() => _savingUrl = true);
    try {
      await widget.api.saveBaseUrl(_apiUrl.text);
      final response = await widget.api.get('/health');
      if (!mounted) return;
      _message(
        context,
        'Connected to ${response['service'] ?? 'ParcelProof API'}.',
      );
    } catch (error) {
      if (mounted) _message(context, _error(error), error: true);
    } finally {
      if (mounted) setState(() => _savingUrl = false);
    }
  }

  String? _required(String? value) =>
      value == null || value.trim().isEmpty ? 'This field is required.' : null;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Seller profile',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _profileKey,
              child: Column(
                children: [
                  TextFormField(
                    controller: _fullName,
                    decoration: const InputDecoration(labelText: 'Full name'),
                    validator: _required,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _shopName,
                    decoration: const InputDecoration(labelText: 'Shop name'),
                    validator: _required,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _phone,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(labelText: 'Phone'),
                    validator: _required,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _address,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Warehouse address',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    initialValue: '${widget.user['email'] ?? ''}',
                    readOnly: true,
                    decoration: const InputDecoration(
                      labelText: 'Email (read-only)',
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _savingProfile ? null : _saveProfile,
                      child: Text(
                        _savingProfile ? 'Saving...' : 'Save profile',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          'Change password',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _passwordKey,
              child: Column(
                children: [
                  TextFormField(
                    controller: _currentPassword,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Current password',
                    ),
                    validator: _required,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _newPassword,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'New password',
                    ),
                    validator: (value) => value != null && value.length >= 6
                        ? null
                        : 'Use at least 6 characters.',
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _confirmPassword,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Confirm new password',
                    ),
                    validator: (value) => value == _newPassword.text
                        ? null
                        : 'Passwords do not match.',
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: _savingPassword ? null : _changePassword,
                      child: Text(
                        _savingPassword ? 'Updating...' : 'Change password',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          'API connection',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        const Text(
          'Android emulator default: 10.0.2.2. For a physical device, use your computer’s LAN IP address.',
          style: TextStyle(color: _muted),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                TextField(
                  controller: _apiUrl,
                  keyboardType: TextInputType.url,
                  decoration: const InputDecoration(
                    labelText: 'API base URL',
                    hintText: 'http://192.168.1.20:5000/api',
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: _savingUrl ? null : _saveApiUrl,
                    child: Text(
                      _savingUrl ? 'Connecting...' : 'Save and test connection',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        OutlinedButton.icon(
          onPressed: widget.onLogout,
          icon: const Icon(Icons.logout),
          label: const Text('Sign out'),
          style: OutlinedButton.styleFrom(foregroundColor: _red),
        ),
      ],
    );
  }
}

class _RecordList extends StatelessWidget {
  const _RecordList({
    required this.title,
    required this.description,
    required this.icon,
    required this.loading,
    required this.error,
    required this.records,
    required this.codeKey,
    required this.statusKey,
    required this.detail,
    required this.emptyTitle,
    required this.emptyMessage,
    required this.onRetry,
    required this.onCreate,
    required this.onTap,
  });

  final String title;
  final String description;
  final IconData icon;
  final bool loading;
  final String? error;
  final List<Map<String, dynamic>> records;
  final String codeKey;
  final String statusKey;
  final String Function(Map<String, dynamic>) detail;
  final String emptyTitle;
  final String emptyMessage;
  final Future<void> Function() onRetry;
  final VoidCallback onCreate;
  final Future<void> Function(Map<String, dynamic>) onTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Row(
            children: [
              Icon(icon, color: _red),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      description,
                      style: const TextStyle(color: _muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              IconButton.filled(
                onPressed: onCreate,
                tooltip: 'Create',
                icon: const Icon(Icons.add),
              ),
            ],
          ),
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.all(16),
            child: _ErrorPanel(message: error!, onRetry: onRetry),
          ),
        Expanded(
          child: loading
              ? const Center(child: CircularProgressIndicator())
              : records.isEmpty
              ? _EmptyPanel(title: emptyTitle, message: emptyMessage)
              : RefreshIndicator(
                  onRefresh: onRetry,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: records.length,
                    itemBuilder: (context, index) {
                      final record = records[index];
                      return Card(
                        child: ListTile(
                          onTap: () => onTap(record),
                          leading: CircleAvatar(
                            backgroundColor: const Color(0xFFFCE8E9),
                            child: Icon(icon, color: _red, size: 20),
                          ),
                          title: Text(
                            _display(record[codeKey]),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            detail(record),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: _StatusPill(
                            status: _display(record[statusKey]),
                          ),
                        ),
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: (MediaQuery.sizeOf(context).width - 42) / 2,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: _red, size: 20),
              const SizedBox(height: 12),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(label, style: const TextStyle(color: _muted, fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final success =
        status == 'Delivered' ||
        status == 'Valid Return' ||
        status == 'Settled';
    final warning =
        status == 'In Transit' ||
        status == 'Pending Inspection' ||
        status == 'Under Courier Review';
    final background = success
        ? const Color(0xFFE7F5EE)
        : warning
        ? const Color(0xFFFFF3DE)
        : const Color(0xFFF2F4F7);
    final foreground = success
        ? const Color(0xFF16805D)
        : warning
        ? const Color(0xFFB45309)
        : const Color(0xFF475467);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status,
        style: TextStyle(
          fontSize: 10,
          color: foreground,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _EmptyPanel extends StatelessWidget {
  const _EmptyPanel({required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.inbox_outlined, size: 38, color: _muted),
            const SizedBox(height: 10),
            Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: _muted),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorPanel extends StatelessWidget {
  const _ErrorPanel({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            const Icon(Icons.error_outline, color: Color(0xFFC62828)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(color: Color(0xFFC62828)),
              ),
            ),
            TextButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}

class _RetryState extends StatelessWidget {
  const _RetryState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xFFC62828)),
          ),
          const SizedBox(height: 12),
          FilledButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    ),
  );
}

String _money(dynamic value) {
  final number = num.tryParse('$value') ?? 0;
  final text = number % 1 == 0
      ? number.toInt().toString()
      : number.toStringAsFixed(2);
  final groups = text.split('.');
  final whole = groups.first;
  final formatted = whole.replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => ',',
  );
  return groups.length == 1 ? formatted : '$formatted.${groups.last}';
}

String _shortHash(dynamic value) {
  final hash = _display(value);
  return hash.length > 16 ? hash.substring(0, 16) : hash;
}
