import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../widgets/widgets.dart';

class FeedScreen extends StatefulWidget {
  @override
  _FeedScreenState createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  
  List<Map<String, dynamic>> _posts = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _fetchPosts();
    _searchController.addListener(_onSearchChanged);
  }

  Future<void> _fetchPosts() async {
    try {
      final response = await Supabase.instance.client
          .from('posts')
          .select('*, profiles(full_name, avatar_url)')
          .order('created_at', ascending: false);
          
      if (mounted) {
        setState(() {
          _posts = List<Map<String, dynamic>>.from(response);
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error fetching posts: $e'), backgroundColor: Colors.red));
      }
    }
  }

  List<Map<String, dynamic>> get _filteredPosts {
    if (_searchController.text.isEmpty) return _posts;
    final query = _searchController.text.toLowerCase();
    return _posts.where((post) {
      final title = post['title'].toString().toLowerCase();
      final location = post['location'].toString().toLowerCase();
      return title.contains(query) || location.contains(query);
    }).toList();
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Campus Feed', style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        automaticallyImplyLeading: false,
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(110),
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Search (e.g. bag, id card...)',
                    prefixIcon: Icon(Icons.search),
                    filled: true,
                    contentPadding: EdgeInsets.symmetric(vertical: 0, horizontal: 20),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              TabBar(
                controller: _tabController,
                labelColor: Theme.of(context).primaryColor,
                unselectedLabelColor: Colors.grey,
                indicatorColor: Theme.of(context).primaryColor,
                tabs: [
                  Tab(text: 'Lost Items'),
                  Tab(text: 'Found Items'),
                ],
              ),
            ],
          ),
        ),
      ),
      body: _isLoading 
        ? Center(child: CircularProgressIndicator())
        : TabBarView(
            controller: _tabController,
            children: [
              _buildPostList(true),
              _buildPostList(false),
            ],
          ),
    );
  }

  Widget _buildPostList(bool isLost) {
    final posts = _filteredPosts.where((p) => p['is_lost'] == isLost).toList();
    
    if (posts.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_off, size: 64, color: Colors.grey[300]),
            SizedBox(height: 16),
            Text('No items found', style: TextStyle(color: Colors.grey)),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _fetchPosts,
      child: ListView.builder(
        padding: EdgeInsets.all(16),
        itemCount: posts.length,
        itemBuilder: (context, index) {
          final post = posts[index];
          return Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: PostCard(
              title: post['title'] ?? 'No Title',
              location: post['location'] ?? 'Unknown Location',
              isLost: post['is_lost'] ?? true,
              postId: (post['id'] as num?)?.toInt(),
              ownerId: post['user_id'],
              imagePath: post['image_url'] ?? '', 
              description: post['description'],
              category: post['category'],
            ),
          );
        },
      ),
    );
  }
}
