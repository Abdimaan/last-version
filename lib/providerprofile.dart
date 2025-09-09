import 'dart:io';
import 'package:booking/chats_list_page.dart';
import 'package:booking/provider_home.dart';
import 'package:booking/providerpagejob.dart';
import 'package:booking/reques.dart';
import 'package:curved_navigation_bar/curved_navigation_bar.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ProviderProfile extends StatefulWidget {
  const ProviderProfile({super.key});

  @override
  State<ProviderProfile> createState() => _ProviderProfileState();
}

class _ProviderProfileState extends State<ProviderProfile> {
  final supabase = Supabase.instance.client;
  Map<String, dynamic>? profileData;
  bool _loading = true;
  String? _avatarUrl;

  @override
  void initState() {
    super.initState();
    fetchProfile();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    fetchProfile(); // Refresh signed URL when page becomes active
  }

  Future<void> fetchProfile() async {
    final user = supabase.auth.currentUser;
    if (user == null) return;

    final response = await supabase
        .from('users')
        .select()
        .eq('id', user.id)
        .maybeSingle();

    profileData = response ?? {};

    if (profileData?['profile_image'] != null) {
      try {
        final signedUrl = await supabase.storage
            .from('avatars')
            .createSignedUrl(profileData!['profile_image'], 60 * 60 * 24);

        setState(() {
          _avatarUrl = signedUrl;
        });
      } catch (e) {
        print("Error generating signed URL: $e");
        setState(() {
          _avatarUrl = null;
        });
      }
    }

    setState(() {
      _loading = false;
    });
  }

  Future<void> pickImage() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 70,
    );
    if (picked != null) {
      await uploadImage(File(picked.path));
    }
  }

  Future<void> uploadImage(File file) async {
    final user = supabase.auth.currentUser;
    if (user == null) return;

    final fileName = "${user.id}.jpg";

    try {
      // Upload or replace avatar in storage
      await supabase.storage
          .from('avatars')
          .upload(fileName, file, fileOptions: const FileOptions(upsert: true));

      // Update only the profile_image field
      await supabase.from('users').upsert({
        'id': user.id,
        'userid': user.id,
        'profile_image': fileName,
        'name': profileData?['name'] ?? '',
        'address': profileData?['address'] ?? '',
        'role': profileData?['role'] ?? 'provider',
        'updated_at': DateTime.now().toIso8601String(),
      }, onConflict: 'id');

      // Generate signed URL immediately for display
      final signedUrl = await supabase.storage
          .from('avatars')
          .createSignedUrl(fileName, 60 * 60 * 24);

      setState(() {
        _avatarUrl = signedUrl;
        profileData?['profile_image'] = fileName;
      });
    } catch (e) {
      print("Error uploading avatar: $e");
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Failed to upload avatar')));
    }
  }

  Widget profileTile(String title, String? value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: Colors.black54,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          value ?? "-",
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w400),
        ),
        const Divider(),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          // Top section
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 90),
            decoration: const BoxDecoration(
              color: Color(0xFF1A1235),
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(30),
                bottomRight: Radius.circular(30),
              ),
            ),
            child: Column(
              children: [
                GestureDetector(
                  onTap: pickImage,
                  child: CircleAvatar(
                    radius: 60,
                    backgroundImage: _avatarUrl != null
                        ? NetworkImage(_avatarUrl!)
                        : null,
                    child: _avatarUrl == null
                        ? const Icon(
                            Icons.person,
                            size: 50,
                            color: Colors.white,
                          )
                        : null,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  profileData?['name'] ?? "No Name",
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                Text(
                  profileData?['role'] ?? "Provider",
                  style: const TextStyle(
                    color: Colors.white70,
                    letterSpacing: 2,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Details section
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                profileTile("Name", profileData?['name']),
                profileTile("Email", supabase.auth.currentUser?.email ?? ""),
                profileTile("Address", profileData?['address']),
                profileTile("Role", profileData?['role'] ?? "Provider"),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: CurvedNavigationBar(
        index: 3,
        height: 60,
        color: const Color(0xFF00163A),
        backgroundColor: Colors.transparent,
        buttonBackgroundColor: const Color(0xFF00163A),
        animationCurve: Curves.easeInOut,
        animationDuration: const Duration(milliseconds: 300),
        items: const [
          Icon(Icons.home, size: 30, color: Colors.white),
          Icon(Icons.event_note, size: 30, color: Colors.white),
          Icon(Icons.chat, size: 30, color: Colors.white),
          Icon(Icons.person, size: 30, color: Colors.white),
        ],
        onTap: (index) {
          final navigator = Navigator.of(context);
          switch (index) {
            case 0:
              navigator.pushReplacement(
                MaterialPageRoute(builder: (_) => const providerhome()),
              );
              break;
            case 1:
              navigator.pushReplacement(
                MaterialPageRoute(
                  builder: (_) => const ProviderAvailableJobsPage(),
                ),
              );
              break;
            case 2:
              navigator.pushReplacement(
                MaterialPageRoute(builder: (_) => const ProviderJobsPage()),
              );
              break;
            case 3:
              navigator.pushReplacement(
                MaterialPageRoute(builder: (_) => const ChatsListPage()),
              );
              break;
            case 4:
              // Already on ProfilePage → refresh
              Navigator.pop(context);
              break;
          }
        },
      ),
    );
  }
}
