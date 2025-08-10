import 'package:flutter/material.dart';
import '../../models/family_member_model.dart';
import '../../repository/memory_repository.dart';
import '../../models/memory_model.dart';
import 'package:flutter_sound/flutter_sound.dart';

class FamilyMemberDetailScreen extends StatelessWidget {
  final FamilyMemberModel member;
  const FamilyMemberDetailScreen({required this.member, super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(member.name)),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.account_circle, size: 48),
                const SizedBox(width: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      member.name,
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    Text(
                      member.relation,
                      style: const TextStyle(fontSize: 14, color: Colors.grey),
                    ),
                  ],
                ),
              ],
            ),
            if (member.bio != null && member.bio!.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(member.bio!),
            ],
            const SizedBox(height: 24),
            Text('Memories', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            Expanded(
              child: StreamBuilder<List<MemoryModel>>(
                stream: MemoryRepository()
                    .getMemories(member.userId)
                    .map(
                      (memories) => memories
                          .where((m) => m.familyMemberId == member.id)
                          .toList(),
                    ),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final memories = snapshot.data ?? [];
                  if (memories.isEmpty) {
                    return const Center(child: Text('No memories attached.'));
                  }
                  return ListView.separated(
                    itemCount: memories.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final memory = memories[index];
                      return _MemoryListItem(memory: memory);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MemoryListItem extends StatefulWidget {
  final MemoryModel memory;
  const _MemoryListItem({required this.memory});

  @override
  State<_MemoryListItem> createState() => _MemoryListItemState();
}

class _MemoryListItemState extends State<_MemoryListItem> {
  FlutterSoundPlayer? _player;
  bool _isPlaying = false;

  @override
  void initState() {
    super.initState();
    _player = FlutterSoundPlayer();
    _player!.openPlayer();
  }

  @override
  void dispose() {
    _player?.closePlayer();
    super.dispose();
  }

  Future<void> _playVoice() async {
    if (widget.memory.voiceUrl == null) return;
    if (_isPlaying) {
      await _player!.stopPlayer();
      setState(() => _isPlaying = false);
    } else {
      await _player!.startPlayer(
        fromURI: widget.memory.voiceUrl,
        whenFinished: () => setState(() => _isPlaying = false),
      );
      setState(() => _isPlaying = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.memory.imageUrl != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.network(
                widget.memory.imageUrl!,
                height: 80,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
          if (widget.memory.voiceUrl != null)
            Row(
              children: [
                IconButton(
                  icon: Icon(_isPlaying ? Icons.stop : Icons.play_arrow),
                  onPressed: _playVoice,
                ),
                const Text('Voice'),
              ],
            ),
          if (widget.memory.text != null && widget.memory.text!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4.0),
              child: Text(
                widget.memory.text!,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          const SizedBox(height: 4),
          Text(
            widget.memory.date != null
                ? '${widget.memory.date!.toLocal()}'.split(' ')[0]
                : '',
            style: const TextStyle(fontSize: 11, color: Colors.grey),
          ),
        ],
      ),
    );
  }
}
