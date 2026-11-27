import 'package:flutter/material.dart';
import '../models/waste_category.dart';
import '../services/dataset_service.dart';
import 'camera_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.dataset});
  final DatasetService dataset;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String? selected;
  Map<String, int> counts = {};
  bool loading = true;
  bool exporting = false;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final result = <String, int>{};
    for (final category in WasteCategory.all) {
      result[category.name] = await widget.dataset.countFor(category.name);
    }
    if (!mounted) return;
    setState(() {
      counts = result;
      loading = false;
    });
  }

  int get total => counts.values.fold(0, (a, b) => a + b);

  Future<void> _openCamera() async {
    if (selected == null) {
      _message('Choose a category first.');
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CameraScreen(
          category: selected!,
          dataset: widget.dataset,
        ),
      ),
    );
    await _refresh();
  }

  Future<void> _export() async {
    setState(() => exporting = true);
    try {
      final result = await widget.dataset.exportZip();
      if (!mounted) return;
      _message(result == null
          ? 'No photographs to export yet.'
          : 'Export prepared. Choose a location in the Android file dialog.');
    } catch (e) {
      if (mounted) _message('Export failed: $e');
    } finally {
      if (mounted) setState(() => exporting = false);
    }
  }

  void _message(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('WasteNet Collector',
            style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            tooltip: 'Refresh counts',
            onPressed: _refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF17251E),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.photo_camera_outlined, color: Colors.white70),
                      SizedBox(width: 8),
                      Text('DATASET COLLECTION',
                          style: TextStyle(
                              color: Colors.white70,
                              letterSpacing: 1.2,
                              fontSize: 12,
                              fontWeight: FontWeight.w600)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text('$total',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 42,
                          fontWeight: FontWeight.bold)),
                  const Text('Total photographs saved',
                      style: TextStyle(color: Colors.white70)),
                  const SizedBox(height: 18),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: total == 0 ? 0 : 1,
                      minHeight: 6,
                      backgroundColor: Colors.white12,
                      color: const Color(0xFF63D69A),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text('Stored locally on this phone',
                      style: TextStyle(color: Colors.white60, fontSize: 12)),
                ],
              ),
            ),
            const SizedBox(height: 24),
            const Text('Choose a category',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: WasteCategory.all.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.55,
              ),
              itemBuilder: (context, index) {
                final category = WasteCategory.all[index];
                final active = selected == category.name;
                return InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => setState(() => selected = category.name),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      color: active ? category.color : Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: active ? category.color : Colors.black12,
                        width: active ? 2 : 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Icon(category.icon,
                            color: active ? Colors.white : category.color,
                            size: 27),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(category.name,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: active ? Colors.white : Colors.black87,
                                )),
                            Text('${loading ? '—' : counts[category.name] ?? 0}',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: active ? Colors.white : Colors.black54,
                                )),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 22),
            FilledButton.icon(
              onPressed: _openCamera,
              icon: const Icon(Icons.camera_alt),
              label: Text(selected == null
                  ? 'SELECT A CATEGORY'
                  : 'TAKE ${selected!} PHOTO'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(58),
                backgroundColor: const Color(0xFF176B45),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: exporting ? null : _export,
              icon: exporting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.folder_zip_outlined),
              label: Text(exporting ? 'PREPARING EXPORT…' : 'EXPORT DATASET ZIP'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(54),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Tip: use consistent lighting and backgrounds, and vary the object angle and distance to improve dataset diversity.',
              style: TextStyle(color: Colors.black54, fontSize: 12),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
