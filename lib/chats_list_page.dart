import 'package:booking/booking.dart';
import 'package:booking/login_page.dart';
import 'package:booking/provider_home.dart';
import 'package:booking/providerpagejob.dart';
import 'package:booking/providerprofile.dart';
import 'package:booking/reques.dart';
import 'package:booking/userhome.dart';
import 'package:booking/userppagejob.dart';
import 'package:booking/userprofile.dart';
import 'package:curved_navigation_bar/curved_navigation_bar.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'chat_page.dart';

class ChatsListPage extends StatefulWidget {
  const ChatsListPage({super.key});

  @override
  State<ChatsListPage> createState() => _ChatsListPageState();
}

class _ChatsListPageState extends State<ChatsListPage>
    with WidgetsBindingObserver {
  final Map<String, DateTime> _lastReadTimes = <String, DateTime>{};
  Stream<List<Map<String, dynamic>>>? _chatsStream;

  String _searchQuery = '';
  bool _isSearching = false;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadLastReadTimes();
    _initializeChatsStream();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _searchController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed) {
      _refreshChatsList();
    }
  }

  void _initializeChatsStream() {
    _chatsStream = _getChatsStream();
  }

  Future<void> _loadLastReadTimes() async {
    final currentUserId = Supabase.instance.client.auth.currentUser?.id;
    if (currentUserId == null) return;

    try {
      final response = await Supabase.instance.client
          .from('chat_read_status')
          .select('partner_id, last_read_at')
          .eq('user_id', currentUserId);

      for (final row in response) {
        final partnerId = row['partner_id'] as String;
        final lastReadAt = DateTime.parse(row['last_read_at']);
        _lastReadTimes[partnerId] = lastReadAt;
      }

      if (mounted) setState(() {});
    } catch (e) {
      print('Error loading last read times: $e');
    }
  }

  Stream<List<Map<String, dynamic>>> _getChatsStream() {
    final currentUserId = Supabase.instance.client.auth.currentUser?.id;
    if (currentUserId == null) return Stream.value([]);

    return Supabase.instance.client
        .from('messages')
        .stream(primaryKey: ['id'])
        .order('created_at', ascending: false)
        .limit(1000)
        .map((rows) {
          final allMessages = List<Map<String, dynamic>>.from(rows);
          final chronologicalMessages = allMessages.reversed.toList();

          final chatPartners = <String>{};
          final lastMessages = <String, Map<String, dynamic>>{};
          final unreadCounts = <String, int>{};

          for (final msg in chronologicalMessages) {
            final senderId = msg['sender_id'] as String;
            final recipientId = msg['recipient_id'] as String;
            final messageTime = DateTime.parse(msg['created_at']);

            if (senderId == currentUserId) {
              chatPartners.add(recipientId);
              final existingLast = lastMessages[recipientId];
              if (existingLast == null ||
                  messageTime.isAfter(
                    DateTime.parse(existingLast['created_at']),
                  )) {
                lastMessages[recipientId] = msg;
              }
            } else if (recipientId == currentUserId) {
              chatPartners.add(senderId);
              final existingLast = lastMessages[senderId];
              if (existingLast == null ||
                  messageTime.isAfter(
                    DateTime.parse(existingLast['created_at']),
                  )) {
                lastMessages[senderId] = msg;
              }
            }
          }

          for (final msg in chronologicalMessages) {
            final senderId = msg['sender_id'] as String;
            final recipientId = msg['recipient_id'] as String;
            final messageTime = DateTime.parse(msg['created_at']);

            if (recipientId == currentUserId) {
              final lastReadTime = _lastReadTimes[senderId];
              if (lastReadTime == null || messageTime.isAfter(lastReadTime)) {
                unreadCounts[senderId] = (unreadCounts[senderId] ?? 0) + 1;
              }
            }
          }

          final chats = <Map<String, dynamic>>[];
          for (final partnerId in chatPartners) {
            chats.add({
              'partner_id': partnerId,
              'last_message': lastMessages[partnerId],
              'unread_count': unreadCounts[partnerId] ?? 0,
            });
          }

          chats.sort((a, b) {
            final aTime = DateTime.parse(a['last_message']['created_at']);
            final bTime = DateTime.parse(b['last_message']['created_at']);
            if (aTime.isAtSameMomentAs(bTime)) {
              return (a['partner_id'] as String).compareTo(
                b['partner_id'] as String,
              );
            }
            return bTime.compareTo(aTime);
          });

          return chats;
        });
  }

  Future<void> _markChatAsRead(String partnerId) async {
    final currentUserId = Supabase.instance.client.auth.currentUser?.id;
    if (currentUserId == null) return;

    final now = DateTime.now();
    setState(() {
      _lastReadTimes[partnerId] = now;
    });

    try {
      await Supabase.instance.client.from('chat_read_status').upsert({
        'user_id': currentUserId,
        'partner_id': partnerId,
        'last_read_at': now.toIso8601String(),
      });
    } catch (e) {
      print('Error saving read status: $e');
    }
  }

  void _refreshChatsList() {
    setState(() {
      _initializeChatsStream();
    });
  }

  Future<String?> _getUserName(String userId) async {
    try {
      final res = await Supabase.instance.client
          .from('users')
          .select('name')
          .eq('id', userId)
          .maybeSingle();
      return res?['name'] as String?;
    } catch (_) {
      return null;
    }
  }

  String _getInitials(String? name) {
    if (name == null || name.trim().isEmpty) return '?';
    final parts = name.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return name[0].toUpperCase();
  }

  Color _getAvatarColor(String initials) {
    final colors = [
      const Color(0xFFE57373),
      const Color(0xFF81C784),
      const Color(0xFF64B5F6),
      const Color(0xFFFFB74D),
      const Color(0xFFBA68C8),
      const Color(0xFF4DB6AC),
      const Color(0xFFFF8A65),
      const Color(0xFF7986CB),
    ];
    return colors[initials.hashCode % colors.length];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF1B0935),
        elevation: 0,
        automaticallyImplyLeading: false,
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Logo
            Padding(
              padding: const EdgeInsets.only(top: 40.0),
              child: Image.asset(
                'images/logo.jpg',
                width: 50,
                fit: BoxFit.contain,
              ),
            ),

            // Center title
            RichText(
              text: const TextSpan(
                style: TextStyle(fontSize: 36, fontWeight: FontWeight.bold),
                children: [
                  TextSpan(
                    text: 'FUDU',
                    style: TextStyle(color: Colors.white),
                  ),
                  TextSpan(
                    text: 'DEEYE',
                    style: TextStyle(color: Color(0xFF00B8B0)),
                  ),
                ],
              ),
            ),

            // Logout
            IconButton(
              onPressed: () async {
                Supabase.instance.client.auth.signOut();
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (context) => const LoginPage()),
                );
              },
              icon: const Icon(Icons.logout, color: Color(0xFF00B8B0)),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          // 🔍 Search bar (outside AppBar)
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search by name...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          setState(() {
                            _searchQuery = '';
                            _searchController.clear();
                          });
                        },
                      )
                    : null,
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: (value) {
                setState(() {
                  _searchQuery = value.trim().toLowerCase();
                });
              },
            ),
          ),

          // 📨 Chats list
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                _refreshChatsList();
                await Future.delayed(const Duration(milliseconds: 500));
              },
              child: StreamBuilder<List<Map<String, dynamic>>>(
                stream: _chatsStream,
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final chats = snapshot.data!;
                  if (chats.isEmpty) {
                    return const Center(
                      child: Text(
                        'No chats yet',
                        style: TextStyle(fontSize: 16, color: Colors.grey),
                      ),
                    );
                  }

                  return ListView.builder(
                    itemCount: chats.length,
                    itemBuilder: (context, index) {
                      final chat = chats[index];
                      final partnerId = chat['partner_id'] as String;
                      final lastMessage =
                          chat['last_message'] as Map<String, dynamic>;
                      final unreadCount = chat['unread_count'] as int;

                      return FutureBuilder<Map<String, dynamic>?>(
                        future: Supabase.instance.client
                            .from('users')
                            .select('name, profile_image')
                            .eq('id', partnerId)
                            .maybeSingle(),
                        builder: (context, userSnapshot) {
                          final userData = userSnapshot.data;
                          final userName = userData?['name'] ?? 'Unknown User';
                          final profileImage =
                              userData?['profile_image'] as String?;

                          if (_searchQuery.isNotEmpty &&
                              !userName.toLowerCase().contains(_searchQuery)) {
                            return const SizedBox.shrink();
                          }

                          return FutureBuilder<String?>(
                            future: profileImage != null
                                ? Supabase.instance.client.storage
                                      .from('avatars')
                                      .createSignedUrl(
                                        profileImage,
                                        60 * 60 * 24,
                                      ) // valid 24h
                                : Future.value(null),
                            builder: (context, imageSnapshot) {
                              final avatarUrl = imageSnapshot.data;

                              return Card(
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 4,
                                ),
                                elevation: 2,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: ListTile(
                                  leading: CircleAvatar(
                                    radius: 25,
                                    backgroundImage: (avatarUrl != null)
                                        ? NetworkImage(avatarUrl)
                                        : null,
                                    backgroundColor: (avatarUrl == null)
                                        ? Colors.grey[400]
                                        : Colors.transparent,
                                    child: (avatarUrl == null)
                                        ? const Icon(
                                            Icons.person,
                                            color: Colors.white,
                                            size: 28,
                                          )
                                        : null,
                                  ),
                                  title: Text(
                                    userName,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                  subtitle: Text(
                                    lastMessage['content'] ?? 'No messages yet',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: unreadCount > 0
                                          ? Colors.black87
                                          : Colors.grey[600],
                                      fontWeight: unreadCount > 0
                                          ? FontWeight.w500
                                          : FontWeight.normal,
                                    ),
                                  ),
                                  trailing: unreadCount > 0
                                      ? Container(
                                          padding: const EdgeInsets.all(6),
                                          decoration: const BoxDecoration(
                                            color: Colors.green,
                                            shape: BoxShape.circle,
                                          ),
                                          child: Text(
                                            unreadCount.toString(),
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        )
                                      : null,
                                  onTap: () async {
                                    await _markChatAsRead(partnerId);
                                    if (!mounted) return;
                                    await Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => ChatPage(
                                          jobId: lastMessage['job_id'],
                                          jobTitle: 'Chat',
                                          otherUserId: partnerId,
                                        ),
                                      ),
                                    );
                                    _refreshChatsList();
                                  },
                                ),
                              );
                            },
                          );
                        },
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: CurvedNavigationBar(
        index: 3,
        height: 75,
        color: const Color(0xFF00163A),
        backgroundColor: Colors.transparent,
        buttonBackgroundColor: const Color(0xFF00163A),
        animationCurve: Curves.easeInOut,
        animationDuration: const Duration(milliseconds: 10),
        items: const [
          Icon(Icons.home, size: 30, color: Colors.white),
          Icon(Icons.event_note, size: 30, color: Colors.white),
          Icon(Icons.chat, size: 30, color: Colors.white),
          Icon(Icons.person, size: 30, color: Colors.white),
          Icon(Icons.person, size: 30, color: Colors.white),
        ],
        onTap: (index) async {
          final userId = Supabase.instance.client.auth.currentUser?.id;

          if (userId == null) return;

          // get role from DB
          final response = await Supabase.instance.client
              .from('users')
              .select('role')
              .eq('id', userId)
              .maybeSingle();

          final role = response?['role'] as String?;
          if (index == 0) {
            if (role == 'user') {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const HomeScreen()),
              );
            } else {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const providerhome()),
              );
            }
          } else if (index == 1) {
            if (role == 'user') {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const Booking()),
              );
            } else {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (_) => const ProviderAvailableJobsPage(),
                ),
              );
            }
          } else if (index == 2) {
            if (role == 'user') {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const UserJobsPage()),
              );
            } else {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ProviderJobsPage()),
              );
            }
          } else if (index == 3) {
            Navigator.pop(context);
          } else if (index == 4) {
            if (role == 'user') {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ProfilePage()),
              );
            } else {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ProviderProfile()),
              );
            }
          }
        },
      ),
    );
  }
}
