import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../repository/memory_repository.dart';
import '../../models/memory_model.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';
import 'package:path_provider/path_provider.dart';

class MemoryListScreen extends StatefulWidget {
  const MemoryListScreen({super.key});
  @override
  State<MemoryListScreen> createState() => _MemoryListScreenState();
}

class _MemoryListScreenState extends State<MemoryListScreen> {
  String _search = '';
  Future<void> _exportMemories(
    BuildContext context,
    List<MemoryModel> memories,
  ) async {
    final pdf = pw.Document();
    pdf.addPage(
      pw.MultiPage(
        build: (pw.Context ctx) => [
          pw.Text(
            'My Memories',
            style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 16),
          ...memories.map(
            (m) => pw.Column(
              children: [
                pw.Text(m.text ?? '', style: pw.TextStyle(fontSize: 16)),
                if (m.date != null)
                  pw.Text(
                    'Date: ${m.date!.toLocal()}'.split(' ')[0],
                    style: pw.TextStyle(fontSize: 10, color: PdfColors.grey),
                  ),
                pw.Divider(),
              ],
            ),
          ),
        ],
      ),
    );
    final dir = await getApplicationDocumentsDirectory();
    final file = File(
      '${dir.path}/memories_export_${DateTime.now().millisecondsSinceEpoch}.pdf',
    );
    await file.writeAsBytes(await pdf.save());
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Exported to ${file.path}')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    return Scaffold(
      appBar: AppBar(
        title: const Text('All Memories'),
        actions: [
          StreamBuilder<List<MemoryModel>>(
            stream: user != null
                ? MemoryRepository().getMemories(user.uid)
                : const Stream.empty(),
            builder: (context, snapshot) {
              final memories = snapshot.data ?? [];
              return IconButton(
                icon: const Icon(Icons.picture_as_pdf),
                tooltip: 'Export as PDF',
                onPressed: memories.isEmpty
                    ? null
                    : () => _exportMemories(context, memories),
              );
            },
          ),
        ],
      ),
      body: user == null
          ? const Center(child: Text('Sign in to see your memories'))
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: TextField(
                    decoration: InputDecoration(
                      hintText: 'Search memories...',
                      prefixIcon: const Icon(Icons.search),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(18),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      fillColor: Theme.of(context).cardColor,
                    ),
                    onChanged: (val) => setState(() => _search = val),
                  ),
                ),
                Expanded(
                  child: StreamBuilder<List<MemoryModel>>(
                    stream: MemoryRepository().getMemories(user.uid),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      final memories = snapshot.data ?? [];
                      final filtered = _search.isEmpty
                          ? memories
                          : memories
                                .where(
                                  (m) => (m.text ?? '').toLowerCase().contains(
                                    _search.toLowerCase(),
                                  ),
                                )
                                .toList();
                      if (filtered.isEmpty) {
                        return const Center(child: Text('No memories found.'));
                      }
                      return ListView.separated(
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final m = filtered[index];
                          return Container(
                            margin: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              gradient: LinearGradient(
                                colors: [
                                  Theme.of(context).cardColor.withOpacity(0.95),
                                  Theme.of(context).cardColor.withOpacity(0.85),
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              border: Border.all(
                                color: Colors.white.withOpacity(0.08),
                                width: 1,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.10),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: ListTile(
                              title: Text(m.text ?? ''),
                              subtitle: m.date != null
                                  ? Text('${m.date!.toLocal()}'.split(' ')[0])
                                  : null,
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }
}
