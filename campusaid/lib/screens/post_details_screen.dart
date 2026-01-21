import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

class PostDetailsScreen extends StatefulWidget {
  final int? postId;
  final String? ownerId; // Added for call feature
  final String title;
  final String location;
  final bool isLost;
  final String? imageUrl;
  final String? description;
  final String? category;

  PostDetailsScreen({
    this.postId,
    this.ownerId,
    required this.title, 
    required this.location, 
    required this.isLost,
    this.imageUrl,
    this.description,
    this.category,
  });

  @override
  _PostDetailsScreenState createState() => _PostDetailsScreenState();
}

class _PostDetailsScreenState extends State<PostDetailsScreen> {
  final TextEditingController _commentController = TextEditingController();
  List<Map<String, dynamic>> _comments = [];
  bool _isLoading = false;
  String? _ownerPhone; // Added for call feature
  int? _replyToId;
  String? _replyToName;

  @override
  void initState() {
    super.initState();
    _fetchComments();
    _fetchOwnerPhone();
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _fetchComments() async {
    if (widget.postId == null) return;
    
    try {
      final data = await Supabase.instance.client
          .from('comments')
          .select('*, profiles:user_id(full_name, avatar_url)')
          .eq('post_id', widget.postId!)
          .order('created_at', ascending: true);
      
      if (mounted) {
        setState(() {
          _comments = List<Map<String, dynamic>>.from(data);
        });
      }
    } catch (e) {
      debugPrint('Error fetching comments: $e');
    }
  }

  Future<void> _fetchOwnerPhone() async {
    if (widget.ownerId == null) return;
    try {
      final data = await Supabase.instance.client
          .from('profiles')
          .select('phone')
          .eq('id', widget.ownerId!)
          .single();
      
      if (mounted) {
        setState(() {
          _ownerPhone = data['phone'];
        });
      }
    } catch (e) {
      debugPrint('Error fetching owner phone: $e');
    }
  }

  Future<void> _postComment() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Please login to comment')));
      return;
    }

    if (_commentController.text.trim().isEmpty) return;

    setState(() => _isLoading = true);

    try {
      await Supabase.instance.client.from('comments').insert({
        'post_id': widget.postId,
        'user_id': user.id,
        'content': _commentController.text.trim(),
        'parent_id': _replyToId,
      });

      _commentController.clear();
      setState(() {
        _replyToId = null;
        _replyToName = null;
      });
      await _fetchComments();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;
    
    // Group comments into parent-replies
    final parentComments = _comments.where((c) => c['parent_id'] == null).toList();

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 300,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                color: isDark ? Colors.grey[900] : Colors.grey[200],
                child: (widget.imageUrl != null && widget.imageUrl!.isNotEmpty)
                  ? Image.network(
                      widget.imageUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Center(
                        child: Icon(Icons.broken_image, size: 80, color: Colors.grey[400]),
                      ),
                    )
                  : Center(child: Icon(Icons.image, size: 80, color: Colors.grey[400])),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: widget.isLost ? Colors.red : Colors.green,
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: Text(
                          widget.isLost ? 'LOST' : 'FOUND',
                          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                        ),
                      ),
                      if (widget.category != null) ...[
                        SizedBox(width: 8),
                        Container(
                          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(
                            color: Colors.blue.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(30),
                          ),
                          child: Text(
                            widget.category!,
                            style: TextStyle(color: Colors.blue, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                      Spacer(),
                      Text('Recent', style: TextStyle(color: Colors.grey)),
                    ],
                  ),
                  SizedBox(height: 16),
                  Text(widget.title, style: GoogleFonts.poppins(fontSize: 26, fontWeight: FontWeight.bold)),
                  SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(Icons.location_on, color: Theme.of(context).primaryColor, size: 20),
                      SizedBox(width: 8),
                      Text(widget.location, style: TextStyle(fontSize: 16, color: Colors.grey[600])),
                    ],
                  ),
                  SizedBox(height: 24),
                  Text('Description', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  SizedBox(height: 8),
                  Text(
                    widget.description ?? 'No detailed description provided.',
                    style: TextStyle(color: isDark ? Colors.grey[300] : Colors.grey[700], height: 1.5),
                  ),
                  SizedBox(height: 32),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                             ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Chat coming soon!')));
                          },
                          icon: Icon(Icons.chat_bubble_outline),
                          label: Text('Chat'),
                          style: OutlinedButton.styleFrom(
                            padding: EdgeInsets.symmetric(vertical: 16),
                            side: BorderSide(color: Theme.of(context).primaryColor),
                          ),
                        ),
                      ),
                      SizedBox(width: 16),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () async {
                            if (_ownerPhone != null && _ownerPhone!.isNotEmpty) {
                              final Uri url = Uri.parse('tel:$_ownerPhone');
                              if (await canLaunchUrl(url)) {
                                await launchUrl(url);
                              } else {
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text('Could not launch phone dialer')),
                                  );
                                }
                              }
                            } else {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Phone number not available')),
                              );
                            }
                          },
                          icon: Icon(Icons.call),
                          label: Text('Call'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Theme.of(context).primaryColor,
                            foregroundColor: Colors.white,
                            padding: EdgeInsets.symmetric(vertical: 16),
                          ),
                        ),
                      ),
                    ],
                  ),
                  
                  SizedBox(height: 40),
                  Text('Comments', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  SizedBox(height: 16),
                  
                  if (parentComments.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      child: Center(child: Text('No comments yet', style: TextStyle(color: Colors.grey))),
                    )
                  else
                    ...parentComments.map((comment) {
                      final replies = _comments.where((c) => c['parent_id'] == comment['id']).toList();
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildCommentItem(comment),
                          if (replies.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(left: 40),
                              child: Column(
                                children: replies.map((r) => _buildCommentItem(r)).toList(),
                              ),
                            ),
                        ],
                      );
                    }).toList(),

                  SizedBox(height: 24),
                  if (_replyToName != null)
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      margin: EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(
                        color: Theme.of(context).primaryColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          Text('Replying to $_replyToName', style: TextStyle(fontSize: 12, color: Theme.of(context).primaryColor)),
                          Spacer(),
                          IconButton(
                            icon: Icon(Icons.close, size: 16, color: Theme.of(context).primaryColor),
                            onPressed: () => setState(() {
                              _replyToId = null;
                              _replyToName = null;
                            }),
                          )
                        ],
                      ),
                    ),
                  Padding(
                    padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
                    child: TextField(
                      controller: _commentController,
                      decoration: InputDecoration(
                        hintText: _replyToId != null ? 'Write a reply...' : 'Add a comment...',
                        suffixIcon: _isLoading 
                          ? Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator(strokeWidth: 2))
                          : IconButton(
                              icon: Icon(Icons.send, color: Theme.of(context).primaryColor), 
                              onPressed: _postComment,
                            ),
                      ),
                    ),
                  ),
                  SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCommentItem(Map<String, dynamic> comment) {
    final profile = comment['profiles'] as Map<String, dynamic>?;
    final name = profile?['full_name'] ?? 'Someone';
    final avatar = profile?['avatar_url'];
    final time = _getTimeAgo(DateTime.parse(comment['created_at']));

    return Padding(
      padding: EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: Colors.grey[200],
            backgroundImage: avatar != null ? NetworkImage(avatar) : null,
            child: avatar == null ? Icon(Icons.person, size: 20, color: Colors.grey) : null,
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(name, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    Text(time, style: TextStyle(fontSize: 11, color: Colors.grey)),
                  ],
                ),
                SizedBox(height: 4),
                Text(comment['content'] ?? '', style: TextStyle(fontSize: 14)),
                SizedBox(height: 4),
                if (comment['parent_id'] == null)
                  GestureDetector(
                    onTap: () {
                      setState(() {
                        _replyToId = comment['id'];
                        _replyToName = name;
                      });
                    },
                    child: Text('Reply', style: TextStyle(fontSize: 12, color: Theme.of(context).primaryColor, fontWeight: FontWeight.bold)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _getTimeAgo(DateTime dateTime) {
    final duration = DateTime.now().difference(dateTime);
    if (duration.inDays > 0) return '${duration.inDays}d ago';
    if (duration.inHours > 0) return '${duration.inHours}h ago';
    if (duration.inMinutes > 0) return '${duration.inMinutes}m ago';
    return 'Just now';
  }
}
