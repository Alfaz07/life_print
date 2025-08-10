import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'dart:convert';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  Uint8List? _pickedPhotoBytes;
  String? _pickedPhotoUrl;
  bool _isUploading = false;

  Future<Map<String, dynamic>?> _fetchUserProfile(User user) async {
    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();
    return doc.data();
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

  Future<void> _pickPhoto(User user) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked != null) {
      setState(() => _isUploading = true);
      final bytes = await picked.readAsBytes();
      final url = await uploadToCloudinary(bytes, picked.name);
      if (url != null) {
        await user.updatePhotoURL(url);
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .update({'photoUrl': url});
        setState(() {
          _pickedPhotoBytes = bytes;
          _pickedPhotoUrl = url;
          _isUploading = false;
        });
      } else {
        setState(() => _isUploading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to upload image to Cloudinary.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: user == null
          ? const Center(child: Text('Not signed in'))
          : FutureBuilder<Map<String, dynamic>?>(
              future: _fetchUserProfile(user),
              builder: (context, snapshot) {
                final profile = snapshot.data ?? {};
                final name = profile['name'] ?? user.displayName ?? 'Your Name';
                final email = profile['email'] ?? user.email ?? '';
                final photoUrl =
                    _pickedPhotoUrl ?? profile['photoUrl'] ?? user.photoURL;
                final createdAt =
                    profile['createdAt'] != null &&
                        profile['createdAt'] is Timestamp
                    ? (profile['createdAt'] as Timestamp).toDate()
                    : null;
                return ListView(
                  padding: const EdgeInsets.all(24),
                  children: [
                    // Glassmorphism profile card (enhanced)
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(bottom: 24),
                      padding: const EdgeInsets.all(28),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(28),
                        gradient: LinearGradient(
                          colors: [
                            Theme.of(
                              context,
                            ).colorScheme.primary.withOpacity(0.12),
                            Theme.of(
                              context,
                            ).colorScheme.secondary.withOpacity(0.08),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.16),
                          width: 1.2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.12),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          Stack(
                            alignment: Alignment.center,
                            children: [
                              CircleAvatar(
                                radius: 48,
                                backgroundColor: Theme.of(
                                  context,
                                ).primaryColor.withOpacity(0.15),
                                backgroundImage: _pickedPhotoBytes != null
                                    ? MemoryImage(_pickedPhotoBytes!)
                                    : (photoUrl != null && photoUrl.isNotEmpty)
                                    ? NetworkImage(photoUrl) as ImageProvider
                                    : null,
                                child:
                                    (_pickedPhotoBytes == null &&
                                        (photoUrl == null || photoUrl.isEmpty))
                                    ? const Icon(
                                        Icons.person,
                                        size: 48,
                                        color: Colors.white,
                                      )
                                    : null,
                              ),
                              if (_isUploading)
                                const Positioned.fill(
                                  child: Center(
                                    child: CircularProgressIndicator(),
                                  ),
                                ),
                              Positioned(
                                bottom: 0,
                                right: 0,
                                child: GestureDetector(
                                  onTap: _isUploading
                                      ? null
                                      : () => _pickPhoto(user),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: Theme.of(context).primaryColor,
                                      shape: BoxShape.circle,
                                    ),
                                    padding: const EdgeInsets.all(8),
                                    child: const Icon(
                                      Icons.camera_alt,
                                      color: Colors.white,
                                      size: 22,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          Text(
                            name,
                            style: Theme.of(context).textTheme.headlineMedium
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            email,
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                          if (createdAt != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 8.0),
                              child: Text(
                                'Joined: ${createdAt.toLocal().toString().split(' ')[0]}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Colors.white38,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    // Theme switch (placeholder)
                    ListTile(
                      leading: const Icon(Icons.brightness_6),
                      title: const Text('Theme'),
                      trailing: Switch(
                        value: Theme.of(context).brightness == Brightness.dark,
                        onChanged: (val) {
                          // TODO: Implement theme switching
                        },
                      ),
                    ),
                    const Divider(),
                    ListTile(
                      leading: const Icon(Icons.logout),
                      title: const Text('Sign Out'),
                      onTap: () async {
                        await FirebaseAuth.instance.signOut();
                        if (mounted) Navigator.of(context).pop();
                      },
                    ),
                  ],
                );
              },
            ),
    );
  }
}
