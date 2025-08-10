import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../repository/family_repository.dart';
import '../../models/family_member_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';
import 'package:graphview/GraphView.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:typed_data';
import 'dart:convert';
import 'package:http/http.dart' as http;

class FamilyTreeScreen extends StatefulWidget {
  const FamilyTreeScreen({super.key});
  @override
  State<FamilyTreeScreen> createState() => _FamilyTreeScreenState();
}

class _FamilyTreeScreenState extends State<FamilyTreeScreen> {
  String _search = '';
  final Graph graph = Graph();
  final BuchheimWalkerConfiguration builder = BuchheimWalkerConfiguration();
  Map<String, Node> nodeMap = {};
  List<FamilyMemberModel> _members = [];

  @override
  void initState() {
    super.initState();
    builder
      ..siblingSeparation =
          (48) // Increased for more gap between siblings
      ..levelSeparation =
          (64) // Increased for more gap between levels
      ..subtreeSeparation =
          (48) // Increased for more gap between subtrees
      ..orientation = BuchheimWalkerConfiguration.ORIENTATION_TOP_BOTTOM;
  }

  void _buildGraph(List<FamilyMemberModel> members) {
    graph.nodes.clear();
    graph.edges.clear();
    nodeMap.clear();
    for (final m in members) {
      final node = Node(_FamilyGraphNode(member: m, allMembers: members));
      nodeMap[m.id] = node;
      graph.addNode(node);
    }
    for (final m in members) {
      if (m.parentId != null && nodeMap[m.parentId!] != null) {
        graph.addEdge(nodeMap[m.parentId!]!, nodeMap[m.id]!);
      }
      // Add spouse links as extra edges (styled differently)
      if (m.spouseId != null &&
          nodeMap[m.spouseId!] != null &&
          m.id.compareTo(m.spouseId!) < 0) {
        graph.addEdge(
          nodeMap[m.id]!,
          nodeMap[m.spouseId!]!,
          paint: Paint()
            ..color = Colors.pinkAccent
            ..strokeWidth = 2
            ..style = PaintingStyle.stroke,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    return Scaffold(
      appBar: AppBar(title: const Text('Family Tree')),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 12.0),
              child: TextField(
                decoration: const InputDecoration(
                  hintText: 'Search family members...',
                  prefixIcon: Icon(Icons.search),
                  border: OutlineInputBorder(),
                ),
                onChanged: (val) => setState(() => _search = val),
              ),
            ),
            Expanded(
              child: user == null
                  ? const Center(child: Text('Sign in to see your family tree'))
                  : StreamBuilder<List<FamilyMemberModel>>(
                      stream: FamilyRepository().getFamilyMembers(user.uid),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }
                        final members = snapshot.data ?? [];
                        _members = members;
                        final filtered = _search.isEmpty
                            ? members
                            : members
                                  .where(
                                    (m) =>
                                        m.name.toLowerCase().contains(
                                          _search.toLowerCase(),
                                        ) ||
                                        m.relation.toLowerCase().contains(
                                          _search.toLowerCase(),
                                        ),
                                  )
                                  .toList();
                        if (filtered.isEmpty) {
                          return const Center(
                            child: Text('No family members found.'),
                          );
                        }
                        // Build the graph
                        _buildGraph(filtered);
                        // Find top-level ancestors (no parentId)
                        final roots = filtered
                            .where((m) => m.parentId == null)
                            .toList();
                        return Column(
                          children: [
                            // Graphical tree
                            SizedBox(
                              height: 320,
                              child: InteractiveViewer(
                                constrained: false,
                                boundaryMargin: const EdgeInsets.all(100),
                                minScale: 0.01,
                                maxScale: 5.0,
                                child: GraphView(
                                  graph: graph,
                                  algorithm: BuchheimWalkerAlgorithm(
                                    builder,
                                    TreeEdgeRenderer(builder),
                                  ),
                                  paint: Paint()
                                    ..color = Theme.of(context).primaryColor
                                    ..strokeWidth = 2,
                                  builder: (Node node) => node.key! as Widget,
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            // Fallback expandable list
                            Expanded(
                              child: ListView.separated(
                                itemCount: roots.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(height: 12),
                                itemBuilder: (context, index) => _FamilyTreeNode(
                                  member: roots[index],
                                  allMembers: filtered,
                                  onEdit: () => showDialog(
                                    context: context,
                                    builder: (context) =>
                                        _AddFamilyMemberDialog(
                                          userId: user.uid,
                                          member: roots[index],
                                        ),
                                  ),
                                  onDelete: () async {
                                    final confirm = await showDialog<bool>(
                                      context: context,
                                      builder: (context) => AlertDialog(
                                        title: const Text(
                                          'Delete Family Member',
                                        ),
                                        content: const Text(
                                          'Are you sure you want to delete this family member?',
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
                                      await FamilyRepository()
                                          .deleteFamilyMember(roots[index].id);
                                      HapticFeedback.mediumImpact();
                                    }
                                  },
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: user == null
                  ? null
                  : () => showDialog(
                      context: context,
                      builder: (context) =>
                          _AddFamilyMemberDialog(userId: user.uid),
                    ),
              icon: const Icon(Icons.person_add),
              label: const Text('Add Relative'),
              style: ElevatedButton.styleFrom(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FamilyTreeNode extends StatelessWidget {
  final FamilyMemberModel member;
  final List<FamilyMemberModel> allMembers;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  const _FamilyTreeNode({
    required this.member,
    required this.allMembers,
    this.onEdit,
    this.onDelete,
  });

  List<FamilyMemberModel> get children =>
      allMembers.where((m) => m.parentId == member.id).toList();

  @override
  Widget build(BuildContext context) {
    return ExpansionTile(
      leading: Text(member.bio ?? '👤', style: const TextStyle(fontSize: 32)),
      title: Text(
        member.name,
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
      subtitle: Text(member.relation),
      children: [
        ...children.map(
          (child) => Padding(
            padding: const EdgeInsets.only(left: 16.0),
            child: _FamilyTreeNode(
              member: child,
              allMembers: allMembers,
              onEdit: onEdit,
              onDelete: onDelete,
            ),
          ),
        ),
        Row(
          children: [
            if (onEdit != null)
              IconButton(icon: const Icon(Icons.edit), onPressed: onEdit),
            if (onDelete != null)
              IconButton(icon: const Icon(Icons.delete), onPressed: onDelete),
          ],
        ),
      ],
    );
  }
}

class _FamilyGraphNode extends StatelessWidget {
  final FamilyMemberModel member;
  final List<FamilyMemberModel> allMembers;
  const _FamilyGraphNode({required this.member, required this.allMembers});

  @override
  Widget build(BuildContext context) {
    FamilyMemberModel? spouse;
    if (member.spouseId != null) {
      try {
        spouse = allMembers.firstWhere((m) => m.id == member.spouseId);
      } catch (_) {}
    }
    return Container(
      margin: const EdgeInsets.all(12), // Add gap between nodes
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 4)),
        ],
        border: Border.all(
          color: Theme.of(context).primaryColor.withOpacity(0.18),
          width: 1.2,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(member.bio ?? '👤', style: const TextStyle(fontSize: 32)),
          const SizedBox(height: 6),
          Text(member.name, style: Theme.of(context).textTheme.titleMedium),
          Text(member.relation, style: Theme.of(context).textTheme.bodySmall),
          if (spouse != null)
            Padding(
              padding: const EdgeInsets.only(top: 4.0),
              child: Text(
                'Spouse: ${spouse!.name}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
        ],
      ),
    );
  }
}

class _AddFamilyMemberDialog extends StatefulWidget {
  final String userId;
  final FamilyMemberModel? member;
  const _AddFamilyMemberDialog({required this.userId, this.member});

  @override
  State<_AddFamilyMemberDialog> createState() => _AddFamilyMemberDialogState();
}

class _AddFamilyMemberDialogState extends State<_AddFamilyMemberDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _relationController;
  late final TextEditingController _placeOfBirthController;
  String? _selectedParentId;
  String? _selectedSpouseId;
  String _selectedEmoji = '👤';
  bool _isSaving = false;
  List<FamilyMemberModel> _members = [];
  final List<String> _emojis = [
    '👨',
    '👩',
    '🧑',
    '👴',
    '👵',
    '🧓',
    '👦',
    '👧',
    '👶',
    '🧒',
    '👨‍🦳',
    '👩‍🦳',
    '👨‍🦰',
    '👩‍🦰',
    '👨‍🦱',
    '👩‍🦱',
    '👨‍🦲',
    '👩‍🦲',
    '🧔',
    '👱‍♂️',
    '👱‍♀️',
    '🧑‍🦰',
    '🧑‍🦱',
    '🧑‍🦲',
    '🧑‍🦳',
    '👨‍❤️‍👨',
    '👩‍❤️‍👩',
    '👨‍❤️‍👩',
    '👩‍❤️‍👨',
    '👨‍👩‍👧',
    '👨‍👩‍👦',
    '👨‍👩‍👧‍👦',
    '👨‍👩‍👦‍👦',
    '👨‍👩‍👧‍👧',
    '👩‍👩‍👦',
    '👩‍👩‍👧',
    '👨‍👨‍👦',
    '👨‍👨‍👧',
    '👨‍👨‍👧‍👦',
    '👩‍👩‍👧‍👦',
    '👨‍👦',
    '👩‍👦',
    '👨‍👧',
    '👩‍👧',
    '👨‍👧‍👦',
    '👩‍👧‍👦',
    '👨‍👦‍👦',
    '👩‍👦‍👦',
    '👨‍👧‍👧',
    '👩‍👧‍👧',
  ];
  String? _photoUrl;
  Uint8List? _photoBytes; // for web preview
  DateTime? _birthDate;
  DateTime? _deathDate;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.member?.name ?? '');
    _relationController = TextEditingController(
      text: widget.member?.relation ?? '',
    );
    _placeOfBirthController = TextEditingController(
      text: widget.member?.bio ?? '',
    );
    _selectedParentId = widget.member?.parentId;
    _selectedSpouseId = widget.member?.spouseId;
    _selectedEmoji = widget.member?.bio ?? '👤';
    _photoUrl = widget.member?.photoUrl;
    _birthDate = widget.member?.birthDate;
    _deathDate = widget.member?.deathDate;
    _fetchMembers();
  }

  Future<void> _fetchMembers() async {
    final snapshot = await FamilyRepository()
        .getFamilyMembers(widget.userId)
        .first;
    setState(() {
      _members = snapshot.where((m) => m.id != widget.member?.id).toList();
    });
  }

  Future<String?> uploadToCloudinary(Uint8List bytes, String fileName) async {
    const cloudName = 'dikbnjnt0';
    const uploadPreset = 'life print';
    final url = Uri.parse(
      'https://api.cloudinary.com/v1_1/$cloudName/image/upload',
    );
    final request = http.MultipartRequest('POST', url)
      ..fields['upload_preset'] = uploadPreset
      ..files.add(
        http.MultipartFile.fromBytes('file', bytes, filename: fileName),
      );
    final response = await request.send();
    if (response.statusCode == 200) {
      final respStr = await response.stream.bytesToString();
      final data = jsonDecode(respStr);
      return data['secure_url'] as String?;
    } else {
      return null;
    }
  }

  Future<void> _pickPhoto() async {
    if (kIsWeb) {
      final result = await FilePicker.platform.pickFiles(type: FileType.image);
      if (result != null && result.files.single.bytes != null) {
        setState(() => _photoBytes = result.files.single.bytes);
        final url = await uploadToCloudinary(
          result.files.single.bytes!,
          result.files.single.name,
        );
        if (url != null) {
          setState(() => _photoUrl = url);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Failed to upload image to Cloudinary.'),
            ),
          );
        }
      }
      return;
    }
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked != null) {
      final bytes = await picked.readAsBytes();
      final url = await uploadToCloudinary(bytes, picked.name);
      if (url != null) {
        setState(() => _photoUrl = url);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to upload image to Cloudinary.'),
          ),
        );
      }
    }
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    if (widget.member == null) {
      final member = FamilyMemberModel(
        id: '',
        userId: widget.userId,
        name: _nameController.text.trim(),
        relation: _relationController.text.trim(),
        photoUrl: _photoUrl,
        birthDate: _birthDate,
        deathDate: _deathDate,
        bio: _selectedEmoji,
        parentId: _selectedParentId,
        spouseId: _selectedSpouseId,
        createdAt: Timestamp.now(),
      );
      await FamilyRepository().addFamilyMember(member);
    } else {
      await FamilyRepository().updateFamilyMember(widget.member!.id, {
        'name': _nameController.text.trim(),
        'relation': _relationController.text.trim(),
        'bio': _selectedEmoji,
        'parentId': _selectedParentId,
        'spouseId': _selectedSpouseId,
        'photoUrl': _photoUrl,
        'birthDate': _birthDate != null
            ? Timestamp.fromDate(_birthDate!)
            : null,
        'deathDate': _deathDate != null
            ? Timestamp.fromDate(_deathDate!)
            : null,
      });
    }
    setState(() => _isSaving = false);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Text(
        widget.member == null ? 'Add Family Member' : 'Edit Family Member',
        style: Theme.of(context).textTheme.titleLarge,
      ),
      content: SizedBox(
        width: 350, // Constrain width for web
        child: SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.7,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_photoUrl != null || _photoBytes != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12.0),
                    child: Center(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(32),
                        child: _photoBytes != null
                            ? Image.memory(
                                _photoBytes!,
                                width: 64,
                                height: 64,
                                fit: BoxFit.cover,
                              )
                            : Image.network(
                                _photoUrl!,
                                width: 64,
                                height: 64,
                                fit: BoxFit.cover,
                              ),
                      ),
                    ),
                  ),
                Center(
                  child: TextButton.icon(
                    onPressed: _isSaving ? null : _pickPhoto,
                    icon: const Icon(Icons.photo_camera),
                    label: const Text('Upload Photo'),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Name',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _relationController,
                  decoration: const InputDecoration(
                    labelText: 'Relation',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _placeOfBirthController,
                  decoration: const InputDecoration(
                    labelText: 'Place of Birth',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: InputDatePickerFormField(
                        initialDate: _birthDate ?? DateTime(1990, 1, 1),
                        firstDate: DateTime(1800),
                        lastDate: DateTime.now(),
                        fieldLabelText: 'Birthday',
                        onDateSubmitted: (date) =>
                            setState(() => _birthDate = date),
                        onDateSaved: (date) =>
                            setState(() => _birthDate = date),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: InputDatePickerFormField(
                        initialDate: _deathDate ?? DateTime(2000, 1, 1),
                        firstDate: DateTime(1800),
                        lastDate: DateTime.now().add(
                          const Duration(days: 365 * 10),
                        ),
                        fieldLabelText: 'Death Date',
                        onDateSubmitted: (date) =>
                            setState(() => _deathDate = date),
                        onDateSaved: (date) =>
                            setState(() => _deathDate = date),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String?>(
                  value: _selectedParentId,
                  items: [
                    const DropdownMenuItem(
                      value: null,
                      child: Text('No Parent'),
                    ),
                    ..._members.map(
                      (m) => DropdownMenuItem(
                        value: m.id,
                        child: Text('${m.name} (${m.relation})'),
                      ),
                    ),
                  ],
                  onChanged: (val) => setState(() => _selectedParentId = val),
                  decoration: const InputDecoration(
                    labelText: 'Parent',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String?>(
                  value: _selectedSpouseId,
                  items: [
                    const DropdownMenuItem(
                      value: null,
                      child: Text('No Spouse'),
                    ),
                    ..._members.map(
                      (m) => DropdownMenuItem(
                        value: m.id,
                        child: Text('${m.name} (${m.relation})'),
                      ),
                    ),
                  ],
                  onChanged: (val) => setState(() => _selectedSpouseId = val),
                  decoration: const InputDecoration(
                    labelText: 'Spouse',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 48,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: _emojis
                        .map(
                          (emoji) => GestureDetector(
                            onTap: () => setState(() => _selectedEmoji = emoji),
                            child: Container(
                              margin: const EdgeInsets.symmetric(horizontal: 4),
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: _selectedEmoji == emoji
                                    ? Theme.of(
                                        context,
                                      ).primaryColor.withOpacity(0.2)
                                    : null,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: _selectedEmoji == emoji
                                      ? Theme.of(context).primaryColor
                                      : Colors.transparent,
                                  width: 2,
                                ),
                              ),
                              child: Text(
                                emoji,
                                style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: _selectedEmoji == emoji
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                ),
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _isSaving ? null : _save,
          child: _isSaving
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Save'),
        ),
      ],
    );
  }
}
