import 'dart:typed_data'; // Add this import
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../widgets/widgets.dart';
import 'settings_screen.dart';
import 'create_post_screen.dart';
import 'login_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  XFile? _imageFile;
  Uint8List? _imageBytes; // Added for cross-platform image rendering
  final ImagePicker _picker = ImagePicker();
  
  List<Map<String, dynamic>> _myPosts = [];
  bool _isLoading = true;
  Map<String, dynamic>? _profileData;

  @override
  void initState() {
    super.initState();
    _fetchProfile();
    _fetchMyPosts();
  }

  Future<void> _fetchProfile() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;

    try {
      final data = await Supabase.instance.client
          .from('profiles')
          .select()
          .eq('id', user.id)
          .single();
      
      setState(() {
        _profileData = data;
      });
    } catch (e) {
      // Handle error or use metadata as fallback
    }
  }

  Future<void> _fetchMyPosts() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;

    try {
      final data = await Supabase.instance.client
          .from('posts')
          .select()
          .eq('user_id', user.id)
          .order('created_at', ascending: false);
      
      if (mounted) {
        setState(() {
          _myPosts = List<Map<String, dynamic>>.from(data);
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error fetching posts')));
      }
    }
  }

  Future<void> _pickImage() async {
    final XFile? pickedFile = await _picker.pickImage(source: ImageSource.gallery);

    if (pickedFile != null) {
      final bytes = await pickedFile.readAsBytes();
      setState(() {
        _imageFile = pickedFile;
        _imageBytes = bytes;
        _isLoading = true; // Show loading while uploading
      });

      try {
        final user = Supabase.instance.client.auth.currentUser;
        if (user == null) return;

        // Use .name for extension safe for Web
        final rawExt = pickedFile.name.split('.').last.toLowerCase();
        final fileExt = ['jpg', 'jpeg', 'png', 'webp', 'gif'].contains(rawExt) ? rawExt : 'png';
        final fileName = '${user.id}_${DateTime.now().millisecondsSinceEpoch}.$fileExt';
        final filePath = 'avatars/$fileName';
        final contentType = fileExt == 'jpg' || fileExt == 'jpeg' ? 'image/jpeg' : 'image/$fileExt';

        // Upload to 'avatars' bucket
        await Supabase.instance.client.storage.from('avatars').uploadBinary(
          filePath,
          bytes,
          fileOptions: FileOptions(contentType: contentType, upsert: true),
        );

        final avatarUrl = Supabase.instance.client.storage.from('avatars').getPublicUrl(filePath);

        // Update profile table
        await Supabase.instance.client.from('profiles').update({
          'avatar_url': avatarUrl,
        }).eq('id', user.id);

        if (mounted) {
          setState(() {
            _isLoading = false;
            _profileData?['avatar_url'] = avatarUrl;
          });
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Profile picture updated!')));
        }
      } catch (e) {
        if (mounted) {
          setState(() => _isLoading = false);
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Upload failed: $e'), backgroundColor: Colors.red));
        }
      }
    }
  }

  void _deletePost(int index, int postId) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete Post'),
        content: Text('Are you sure you want to delete this post?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await Supabase.instance.client.from('posts').delete().eq('id', postId);
                setState(() {
                  _myPosts.removeAt(index);
                });
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Post deleted successfully')));
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error deleting post'), backgroundColor: Colors.red));
              }
            },
            child: Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _editPost(Map<String, dynamic> post) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CreatePostScreen(
          isLost: post['is_lost'] ?? true,
          postId: post['id'],
          initialTitle: post['title'],
          initialLocation: post['location'],
          initialDescription: post['description'],
          initialCategory: post['category'],
          initialImageUrl: post['image_url'],
        ),
      ),
    );

    if (result == true) {
      _fetchMyPosts(); // Refresh list if post was updated
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = Supabase.instance.client.auth.currentUser;
    final fullName = _profileData?['full_name'] ?? user?.userMetadata?['full_name'] ?? 'Student';
    final email = user?.email ?? 'student@university.edu';
    final avatarUrl = _profileData?['avatar_url'];

    ImageProvider? bgImage;
    if (_imageBytes != null) {
      bgImage = MemoryImage(_imageBytes!);
    } else if (avatarUrl != null) {
      bgImage = NetworkImage(avatarUrl);
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('Profile', style: GoogleFonts.poppins(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: Icon(Icons.logout, color: Colors.red),
            onPressed: () async {
              await Supabase.instance.client.auth.signOut();
              if (mounted) {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (context) => LoginScreen()),
                  (route) => false,
                );
              }
            },
          ),
          IconButton(
            icon: Icon(Icons.settings_outlined, color: Colors.black),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => SettingsScreen()),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            SizedBox(height: 20),
            Center(
              child: GestureDetector(
                onTap: _pickImage,
                child: Stack(
                  children: [
                    CircleAvatar(
                      radius: 50,
                      backgroundColor: Colors.indigo[100],
                      backgroundImage: bgImage,
                      child: (bgImage == null)
                          ? Text(fullName.isNotEmpty ? fullName[0].toUpperCase() : '?', style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.indigo))
                          : null,
                    ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: Container(
                        padding: EdgeInsets.all(4),
                        decoration: BoxDecoration(color: Colors.indigo, shape: BoxShape.circle),
                        child: Icon(Icons.edit, color: Colors.white, size: 16),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: 16),
            Text(fullName, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            Text(email, style: TextStyle(color: Colors.grey)),
            SizedBox(height: 32),
            Container(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('My Posts', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  SizedBox(height: 16),
                  _isLoading
                    ? Center(child: CircularProgressIndicator())
                    : _myPosts.isEmpty 
                      ? Center(child: Text('No posts yet', style: TextStyle(color: Colors.grey)))
                      : ListView.builder(
                          shrinkWrap: true,
                          physics: NeverScrollableScrollPhysics(),
                          itemCount: _myPosts.length,
                          itemBuilder: (context, index) {
                            final post = _myPosts[index];
                            return PostCard(
                              title: post['title'] ?? 'No Title',
                              location: post['location'] ?? 'Unknown',
                              isLost: post['is_lost'] ?? true,
                              postId: (post['id'] as num?)?.toInt(),
                              ownerId: post['user_id'],
                              imagePath: post['image_url'] ?? '',
                              description: post['description'],
                              category: post['category'],
                              trailing: PopupMenuButton<String>(
                                onSelected: (value) {
                                  if (value == 'edit') {
                                    _editPost(post);
                                  } else if (value == 'delete') {
                                    _deletePost(index, post['id']);
                                  }
                                },
                                itemBuilder: (context) => [
                                  PopupMenuItem(
                                    value: 'edit',
                                    child: Row(
                                      children: [
                                        Icon(Icons.edit, size: 18, color: Colors.grey[700]),
                                        SizedBox(width: 8),
                                        Text('Edit'),
                                      ],
                                    ),
                                  ),
                                  PopupMenuItem(
                                    value: 'delete',
                                    child: Row(
                                      children: [
                                        Icon(Icons.delete, size: 18, color: Colors.red),
                                        SizedBox(width: 8),
                                        Text('Delete', style: TextStyle(color: Colors.red)),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                  SizedBox(height: 24),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
