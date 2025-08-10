import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'dart:typed_data';

class MyEyesOnlyScreen extends StatefulWidget {
  const MyEyesOnlyScreen({super.key});
  @override
  State<MyEyesOnlyScreen> createState() => _MyEyesOnlyScreenState();
}

class _MyEyesOnlyScreenState extends State<MyEyesOnlyScreen>
    with SingleTickerProviderStateMixin {
  String? _passwordHash;
  bool _unlocked = false;
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  String? _error;
  List<Reference> _files = [];
  bool _loadingFiles = false;
  TabController? _tabController;
  final _textController = TextEditingController();
  final List<String> _textNotes = [];
  List<Map<String, String>> _imageData = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadPasswordHash();
  }

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmController.dispose();
    _tabController?.dispose();
    _textController.dispose();
    super.dispose();
  }

  Future<void> _loadPasswordHash() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _passwordHash = prefs.getString('hidden_files_password');
    });
  }

  String _hash(String input) {
    return sha256.convert(utf8.encode(input)).toString();
  }

  Future<void> _setPassword() async {
    if (_passwordController.text.length < 4) {
      setState(() => _error = 'Password must be at least 4 characters.');
      return;
    }
    if (_passwordController.text != _confirmController.text) {
      setState(() => _error = 'Passwords do not match.');
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'hidden_files_password',
      _hash(_passwordController.text),
    );
    setState(() {
      _unlocked = true;
      _error = null;
    });
    _loadFiles();
  }

  Future<void> _unlock() async {
    if (_hash(_passwordController.text) == _passwordHash) {
      setState(() {
        _unlocked = true;
        _error = null;
      });
      _loadFiles();
    } else {
      setState(() => _error = 'Incorrect password.');
    }
  }

  Future<void> _loadFiles() async {
    setState(() => _loadingFiles = true);
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final ref = FirebaseStorage.instance.ref('my_eyes_only/${user.uid}/');
    final result = await ref.listAll();
    setState(() {
      _files = result.items;
      _loadingFiles = false;
    });
  }

  Future<Map<String, String>?> _uploadFileToCloudinary(
    Uint8List bytes,
    String fileName,
  ) async {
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
      return {'url': data['secure_url'], 'public_id': data['public_id']};
    } else {
      return null;
    }
  }

  Future<void> _deleteImageFromCloudinary(String publicId) async {
    const cloudName = 'dikbnjnt0';
    const apiKey = 'rBXG6e7CUOByX1TQ6PrYUWlAF-Y';
    const apiSecret = 'rBXG6e7CUOByX1TQ6PrYUWlAF-Y';
    final basicAuth =
        'Basic ' + base64Encode(utf8.encode('$apiKey:$apiSecret'));
    final url = Uri.parse(
      'https://api.cloudinary.com/v1_1/$cloudName/image/destroy',
    );
    final response = await http.post(
      url,
      headers: {'Authorization': basicAuth},
      body: {'public_id': publicId},
    );
    // ignore: unused_local_variable
    final _ = response.statusCode;
  }

  Future<void> _uploadFile() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked != null) {
      final file = await picked.readAsBytes();
      final data = await _uploadFileToCloudinary(file, picked.name);
      if (data != null) {
        setState(() => _imageData.add(data));
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to upload image to Cloudinary.'),
          ),
        );
      }
    }
  }

  void _deleteImage(int index) async {
    final publicId = _imageData[index]['public_id']!;
    await _deleteImageFromCloudinary(publicId);
    setState(() => _imageData.removeAt(index));
  }

  @override
  Widget build(BuildContext context) {
    if (!_unlocked) {
      return Scaffold(
        appBar: AppBar(title: const Text('My Eyes Only')),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.lock, size: 64, color: Colors.deepPurple),
                const SizedBox(height: 24),
                if (_passwordHash == null) ...[
                  const Text(
                    'Set a password to protect your My Eyes Only section.',
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _passwordController,
                    decoration: const InputDecoration(
                      labelText: 'Create Password',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.all(Radius.circular(18)),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                    ),
                    obscureText: true,
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _confirmController,
                    decoration: const InputDecoration(
                      labelText: 'Confirm Password',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.all(Radius.circular(18)),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                    ),
                    obscureText: true,
                  ),
                  const SizedBox(height: 24),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        _error!,
                        style: const TextStyle(color: Colors.red),
                      ),
                    ),
                  ElevatedButton(
                    onPressed: _setPassword,
                    child: const Text('Set Password'),
                  ),
                ] else ...[
                  const Text('Enter your password to unlock My Eyes Only.'),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _passwordController,
                    decoration: const InputDecoration(
                      labelText: 'Password',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.all(Radius.circular(18)),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                    ),
                    obscureText: true,
                  ),
                  const SizedBox(height: 24),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        _error!,
                        style: const TextStyle(color: Colors.red),
                      ),
                    ),
                  ElevatedButton(
                    onPressed: _unlock,
                    child: const Text('Unlock'),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    }
    // File management UI
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Eyes Only'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_photo_alternate),
            tooltip: 'Upload Image',
            onPressed: _uploadFile,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.text_snippet), text: 'Text'),
            Tab(icon: Icon(Icons.mic), text: 'Voice'),
            Tab(icon: Icon(Icons.image), text: 'Images'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // Text notes
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                TextField(
                  controller: _textController,
                  decoration: const InputDecoration(
                    hintText: 'Write a private note...',
                  ),
                  minLines: 2,
                  maxLines: 5,
                ),
                const SizedBox(height: 8),
                ElevatedButton.icon(
                  onPressed: () {
                    if (_textController.text.trim().isNotEmpty) {
                      setState(() {
                        _textNotes.add(_textController.text.trim());
                        _textController.clear();
                      });
                    }
                  },
                  icon: const Icon(Icons.save),
                  label: const Text('Save Note'),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: _textNotes.isEmpty
                      ? const Center(child: Text('No private notes yet.'))
                      : ListView.separated(
                          itemCount: _textNotes.length,
                          separatorBuilder: (_, __) => const Divider(),
                          itemBuilder: (context, index) => ListTile(
                            leading: const Icon(Icons.text_snippet),
                            title: Text(_textNotes[index]),
                          ),
                        ),
                ),
              ],
            ),
          ),
          // Voice notes (placeholder)
          Center(child: Text('Voice upload coming soon!')),
          // Images
          _loadingFiles
              ? const Center(child: CircularProgressIndicator())
              : _imageData.isEmpty
              ? const Center(child: Text('No private images yet.'))
              : ListView.builder(
                  itemCount: _imageData.length,
                  itemBuilder: (context, index) {
                    return Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Stack(
                          children: [
                            Image.network(
                              _imageData[index]['url']!,
                              fit: BoxFit.cover,
                            ),
                            Positioned(
                              top: 0,
                              right: 0,
                              child: IconButton(
                                icon: const Icon(
                                  Icons.delete,
                                  color: Colors.red,
                                ),
                                onPressed: () => _deleteImage(index),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ],
      ),
    );
  }
}
