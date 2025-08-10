import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_sound/flutter_sound.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:file_picker/file_picker.dart';
import '../../models/memory_model.dart';
import '../../repository/memory_repository.dart';
import '../../repository/family_repository.dart';
import '../../models/family_member_model.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:typed_data';

class MemoryCaptureScreen extends StatefulWidget {
  const MemoryCaptureScreen({super.key});

  @override
  State<MemoryCaptureScreen> createState() => _MemoryCaptureScreenState();
}

class _MemoryCaptureScreenState extends State<MemoryCaptureScreen> {
  final _textController = TextEditingController();
  bool _isSaving = false;
  String? _selectedFamilyMemberId;
  File? _selectedImage;
  // String? _imageUrl; // no longer used
  // String? _voiceUrl; // no longer used
  FlutterSoundRecorder? _recorder;
  bool _isRecording = false;
  String? _recordedFilePath;
  // String? _imagePublicId; // no longer used
  stt.SpeechToText? _speech;
  bool _speechAvailable = false;
  bool _isTranscribing = false;

  @override
  void initState() {
    super.initState();
    if (!kIsWeb) {
      _recorder = FlutterSoundRecorder();
      _recorder!.openRecorder();
    }
    _initSpeech();
  }

  @override
  void dispose() {
    _textController.dispose();
    if (!kIsWeb) {
      _recorder?.closeRecorder();
    }
    super.dispose();
  }

  Future<void> _initSpeech() async {
    _speech = stt.SpeechToText();
    final available = await _speech!.initialize();
    setState(() => _speechAvailable = available);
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

  // Cloudinary deletion not used currently; consider server-side signed deletion

  Future<void> _pickImage() async {
    if (kIsWeb) {
      final result = await FilePicker.platform.pickFiles(type: FileType.image);
      if (result != null && result.files.single.bytes != null) {
        final data = await _uploadFileToCloudinary(
          result.files.single.bytes!,
          result.files.single.name,
        );
        if (data == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Failed to upload image to Cloudinary.'),
            ),
          );
        }
      } else {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('No image selected.')));
      }
      return;
    }
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked != null) {
      final bytes = await picked.readAsBytes();
      final data = await _uploadFileToCloudinary(bytes, picked.name);
      if (data == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to upload image to Cloudinary.'),
          ),
        );
      }
    }
  }

  Future<void> _saveMemory() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    setState(() => _isSaving = true);
    String? imageUrl;
    String? voiceUrl;
    if (_selectedImage != null) {
      final data = await _uploadFileToCloudinary(
        _selectedImage!.readAsBytesSync(),
        _selectedImage!.path.split('/').last,
      );
      imageUrl = data?['url'];
    }
    if (_recordedFilePath != null) {
      voiceUrl = await _uploadFileToStorage(
        File(_recordedFilePath!),
        'memories/${user.uid}/${DateTime.now().millisecondsSinceEpoch}_audio.aac',
      );
    }
    final memory = MemoryModel(
      id: '',
      userId: user.uid,
      text: _textController.text.trim(),
      familyMemberId: _selectedFamilyMemberId,
      imageUrl: imageUrl,
      voiceUrl: voiceUrl,
      date: DateTime.now(),
      createdAt: Timestamp.now(),
    );
    await MemoryRepository().addMemory(memory);
    HapticFeedback.mediumImpact();
    setState(() => _isSaving = false);
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Memory saved!')));
      Navigator.pop(context);
    }
  }

  Future<String?> _uploadFileToStorage(File file, String path) async {
    if (kIsWeb) return null;
    final ref = FirebaseStorage.instance.ref().child(path);
    await ref.putFile(file);
    return await ref.getDownloadURL();
  }

  Future<void> _startRecording() async {
    if (kIsWeb) return;
    final status = await Permission.microphone.request();
    if (!status.isGranted) return;
    final tempDir = Directory.systemTemp;
    final filePath =
        '${tempDir.path}/${DateTime.now().millisecondsSinceEpoch}.aac';
    await _recorder!.startRecorder(toFile: filePath, codec: Codec.aacADTS);
    setState(() {
      _isRecording = true;
      _recordedFilePath = filePath;
    });
  }

  Future<void> _stopRecording() async {
    if (kIsWeb) return;
    await _recorder!.stopRecorder();
    setState(() {
      _isRecording = false;
    });
  }

  Future<void> _startTranscription() async {
    if (_speech == null || !_speechAvailable) return;
    setState(() => _isTranscribing = true);
    await _speech!.listen(
      onResult: (result) {
        setState(() {
          _textController.text = result.recognizedWords;
        });
      },
      listenFor: const Duration(minutes: 2),
      pauseFor: const Duration(seconds: 5),
      partialResults: true,
      localeId: 'en_US',
      cancelOnError: true,
    );
  }

  Future<void> _stopTranscription() async {
    if (_speech == null) return;
    await _speech!.stop();
    setState(() => _isTranscribing = false);
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    return Scaffold(
      appBar: AppBar(title: const Text('Capture Memory')),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (user != null)
              StreamBuilder<List<FamilyMemberModel>>(
                stream: FamilyRepository().getFamilyMembers(user.uid),
                builder: (context, snapshot) {
                  final members = snapshot.data ?? [];
                  return DropdownButtonFormField<String>(
                    value: _selectedFamilyMemberId,
                    items: [
                      const DropdownMenuItem<String>(
                        value: null,
                        child: Text('No family member (just me)'),
                      ),
                      ...members.map(
                        (m) =>
                            DropdownMenuItem(value: m.id, child: Text(m.name)),
                      ),
                    ],
                    onChanged: (val) =>
                        setState(() => _selectedFamilyMemberId = val),
                    decoration: const InputDecoration(
                      labelText: 'Attach to Family Member',
                    ),
                  );
                },
              ),
            const SizedBox(height: 16),
            DefaultTabController(
              length: 2,
              child: Column(
                children: [
                  TabBar(
                    labelColor: Theme.of(context).primaryColor,
                    unselectedLabelColor: Theme.of(context).hintColor,
                    indicator: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      color: Theme.of(context).primaryColor.withOpacity(0.12),
                    ),
                    tabs: const [
                      Tab(text: 'Write'),
                      Tab(text: 'Voice'),
                    ],
                  ),
                  SizedBox(
                    height: 220,
                    child: TabBarView(
                      children: [
                        // Write Tab
                        Column(
                          children: [
                            TextField(
                              controller: _textController,
                              maxLines: 4,
                              decoration: const InputDecoration(
                                hintText: 'Write your memory...',
                              ),
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                ElevatedButton.icon(
                                  onPressed: !_speechAvailable
                                      ? null
                                      : (_isTranscribing
                                            ? _stopTranscription
                                            : _startTranscription),
                                  icon: Icon(
                                    _isTranscribing ? Icons.stop : Icons.mic,
                                  ),
                                  label: Text(
                                    _isTranscribing
                                        ? 'Stop Listening'
                                        : 'Speak to Text',
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            if (_selectedImage != null && !kIsWeb)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8.0),
                                child: Image.file(_selectedImage!, height: 100),
                              ),
                            Row(
                              children: [
                                if (!kIsWeb)
                                  ElevatedButton.icon(
                                    onPressed: _pickImage,
                                    icon: const Icon(Icons.image),
                                    label: const Text('Add Photo'),
                                  ),
                                if (kIsWeb)
                                  const Text(
                                    'Photo upload not supported on web',
                                  ),
                              ],
                            ),
                          ],
                        ),
                        // Voice Tab
                        Column(
                          children: [
                            if (_recordedFilePath != null && !kIsWeb)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8.0),
                                child: Row(
                                  children: [
                                    const Icon(Icons.audiotrack),
                                    const SizedBox(width: 8),
                                    Text('Voice note attached'),
                                  ],
                                ),
                              ),
                            if (!kIsWeb)
                              ElevatedButton.icon(
                                onPressed: _isRecording
                                    ? _stopRecording
                                    : _startRecording,
                                icon: Icon(
                                  _isRecording ? Icons.stop : Icons.mic,
                                ),
                                label: Text(
                                  _isRecording
                                      ? 'Stop Recording'
                                      : 'Record Voice',
                                ),
                              ),
                            if (kIsWeb)
                              const Text(
                                'Voice recording not supported on web',
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Spacer(),
            ElevatedButton(
              onPressed: _isSaving ? null : _saveMemory,
              child: _isSaving
                  ? const CircularProgressIndicator()
                  : const Text('Save to Vault'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
