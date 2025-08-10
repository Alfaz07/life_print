import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../memory/memory_capture_screen.dart';
import '../memory/memory_list_screen.dart';
import '../family_tree/family_tree_screen.dart';
import '../ai_chatbot/chatbot_screen.dart';
import '../../repository/memory_repository.dart';
import '../../models/memory_model.dart';
import 'package:flutter_sound/flutter_sound.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

import '../hidden/my_eyes_only_screen.dart';
import '../settings/settings_screen.dart';
// TODO: Import AI Chatbot screen when implemented
import '../memory/memory_timeline_screen.dart';
import '../memory/memory_search_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final userName = user?.displayName ?? 'User';
    final userPhoto = user?.photoURL;
    return Scaffold(
      body: Stack(
        children: [
          // Gradient background
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF6C63FF), Color(0xFF23243B)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
          ),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Glassmorphism greeting card
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 24),
                    child: Stack(
                      children: [
                        // subtle gradient background
                        Container(
                          height: 150,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(28),
                            gradient: LinearGradient(
                              colors: [
                                Theme.of(
                                  context,
                                ).colorScheme.primary.withOpacity(0.16),
                                Theme.of(
                                  context,
                                ).colorScheme.secondary.withOpacity(0.10),
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(28),
                            border: Border.all(
                              color: Colors.white.withOpacity(0.16),
                              width: 1.2,
                            ),
                          ),
                          child: Row(
                            children: [
                              Hero(
                                tag: 'profile-avatar',
                                child: CircleAvatar(
                                  radius: 36,
                                  backgroundColor: Theme.of(
                                    context,
                                  ).primaryColor.withOpacity(0.15),
                                  backgroundImage:
                                      userPhoto != null && userPhoto.isNotEmpty
                                      ? NetworkImage(userPhoto)
                                      : null,
                                  child:
                                      (userPhoto == null || userPhoto.isEmpty)
                                      ? Icon(
                                          Icons.person,
                                          size: 38,
                                          color: Theme.of(context).primaryColor,
                                        )
                                      : null,
                                ),
                              ),
                              const SizedBox(width: 20),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Welcome,',
                                      style: Theme.of(
                                        context,
                                      ).textTheme.titleMedium,
                                    ),
                                    Text(
                                      userName,
                                      style: Theme.of(context)
                                          .textTheme
                                          .headlineMedium
                                          ?.copyWith(fontSize: 28),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.settings,
                                  color: Colors.white70,
                                ),
                                tooltip: 'Settings',
                                onPressed: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const SettingsScreen(),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Quick Actions
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8.0),
                    child: Wrap(
                      spacing: 18,
                      runSpacing: 14,
                      alignment: WrapAlignment.center,
                      children: [
                        _QuickAction(
                          icon: Icons.mic,
                          label: 'Add Memory',
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const MemoryCaptureScreen(),
                            ),
                          ),
                        ),
                        _QuickAction(
                          icon: Icons.list_alt,
                          label: 'All Memories',
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const MemoryListScreen(),
                            ),
                          ),
                        ),
                        _QuickAction(
                          icon: Icons.timeline,
                          label: 'Timeline',
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const MemoryTimelineScreen(),
                            ),
                          ),
                        ),
                        _QuickAction(
                          icon: Icons.travel_explore,
                          label: 'AI Search',
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const MemorySearchScreen(),
                            ),
                          ),
                        ),
                        _QuickAction(
                          icon: Icons.lock,
                          label: 'My Eyes Only',
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const MyEyesOnlyScreen(),
                            ),
                          ),
                        ),
                        _QuickAction(
                          icon: Icons.family_restroom,
                          label: 'Family Tree',
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const FamilyTreeScreen(),
                            ),
                          ),
                        ),
                        _QuickAction(
                          icon: Icons.chat_bubble,
                          label: 'AI Chatbot',
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const ChatbotScreen(),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),
                  // Recent Memories
                  Text(
                    'Recent Memories',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 140,
                    child: user == null
                        ? const Center(
                            child: Text('Sign in to see your memories'),
                          )
                        : StreamBuilder<List<MemoryModel>>(
                            stream: MemoryRepository().getMemories(user.uid),
                            builder: (context, snapshot) {
                              if (snapshot.connectionState ==
                                  ConnectionState.waiting) {
                                return const Center(
                                  child: CircularProgressIndicator(),
                                );
                              }
                              final memories = snapshot.data ?? [];
                              if (memories.isEmpty) {
                                return const Center(
                                  child: Text('No memories yet.'),
                                );
                              }
                              return ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: memories.length > 3
                                    ? 3
                                    : memories.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(width: 12),
                                itemBuilder: (context, index) => _MemoryCard(
                                  memory: memories[index],
                                  onDelete: () async {
                                    final confirm = await showDialog<bool>(
                                      context: context,
                                      builder: (context) => AlertDialog(
                                        title: const Text('Delete Memory'),
                                        content: const Text(
                                          'Are you sure you want to delete this memory?',
                                        ),
                                        actions: [
                                          TextButton(
                                            onPressed: () =>
                                                Navigator.pop(context, false),
                                            child: const Text('Cancel'),
                                          ),
                                          ElevatedButton(
                                            onPressed: () =>
                                                Navigator.pop(context, true),
                                            child: const Text('Delete'),
                                          ),
                                        ],
                                      ),
                                    );
                                    if (confirm == true) {
                                      await MemoryRepository().deleteMemory(
                                        memories[index].id,
                                      );
                                      HapticFeedback.mediumImpact();
                                    }
                                  },
                                ),
                              );
                            },
                          ),
                  ),
                  const SizedBox(height: 32),
                  // Family Tree Preview
                  Text(
                    'Family Tree',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  _FamilyTreePreview(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black12,
              blurRadius: 8,
              offset: Offset(0, 4),
            ),
          ],
        ),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        child: Column(
          children: [
            Icon(icon, size: 28),
            const SizedBox(height: 6),
            Text(label, style: TextStyle(fontSize: 13)),
          ],
        ),
      ),
    );
  }
}

class _MemoryCard extends StatefulWidget {
  final MemoryModel memory;
  final VoidCallback? onDelete;
  const _MemoryCard({required this.memory, this.onDelete});

  @override
  State<_MemoryCard> createState() => _MemoryCardState();
}

class _MemoryCardState extends State<_MemoryCard> {
  FlutterSoundPlayer? _player;
  bool _isPlaying = false;

  @override
  void initState() {
    super.initState();
    if (!kIsWeb) {
      _player = FlutterSoundPlayer();
      _player!.openPlayer();
    }
  }

  @override
  void dispose() {
    if (!kIsWeb) {
      _player?.closePlayer();
    }
    super.dispose();
  }

  Future<void> _playVoice() async {
    if (kIsWeb || widget.memory.voiceUrl == null) return;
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
      width: 180,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          colors: [
            Theme.of(context).cardColor.withOpacity(0.9),
            Theme.of(context).cardColor.withOpacity(0.7),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: Colors.white.withOpacity(0.08), width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.14),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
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
                  kIsWeb
                      ? Row(
                          children: const [
                            Icon(Icons.block, color: Colors.red),
                            SizedBox(width: 4),
                            Text('Voice (not on web)'),
                          ],
                        )
                      : Row(
                          children: [
                            IconButton(
                              icon: Icon(
                                _isPlaying ? Icons.stop : Icons.play_arrow,
                              ),
                              onPressed: _playVoice,
                            ),
                            const Text('Voice'),
                          ],
                        ),
                if (widget.memory.text != null &&
                    widget.memory.text!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4.0),
                    child: Text(
                      widget.memory.text!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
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
          ),
          Positioned(
            right: 0,
            top: 0,
            child: PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'delete' && widget.onDelete != null)
                  widget.onDelete!();
              },
              itemBuilder: (context) => [
                const PopupMenuItem(value: 'delete', child: Text('Delete')),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FamilyTreePreview extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 4)),
        ],
      ),
      child: Center(child: Text('Family Tree Preview')),
    );
  }
}
