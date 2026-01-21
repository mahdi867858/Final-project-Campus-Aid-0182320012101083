import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:async';
import '../widgets/widgets.dart';
import 'create_post_screen.dart';
import 'feed_screen.dart';
import 'profile_screen.dart';
import 'login_screen.dart';
import 'terms_screen.dart';
import 'settings_screen.dart';
import 'post_details_screen.dart';

class HomeScreen extends StatefulWidget {
  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  Widget _getPage(int index) {
    switch (index) {
      case 0:
        return HomeContent(onProfileTap: () => _onItemTapped(2));
      case 1:
        return FeedScreen();
      case 2:
        return ProfileScreen();
      default:
        return HomeContent(onProfileTap: () => _onItemTapped(2));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _getPage(_selectedIndex),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _onItemTapped,
        backgroundColor: Theme.of(context).cardColor,
        indicatorColor: Theme.of(context).primaryColor.withOpacity(0.1),
        destinations: [
          NavigationDestination(
            icon: Icon(Icons.home_outlined, size: 28),
            selectedIcon: Icon(Icons.home, size: 28),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.list_alt_outlined, size: 28),
            selectedIcon: Icon(Icons.list_alt, size: 28),
            label: 'Feed',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline, size: 28),
            selectedIcon: Icon(Icons.person, size: 28),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}



class HomeContent extends StatefulWidget {
  final VoidCallback onProfileTap;
  const HomeContent({super.key, required this.onProfileTap});

  @override
  State<HomeContent> createState() => _HomeContentState();
}

class _HomeContentState extends State<HomeContent> {
  List<Map<String, dynamic>> _recentPosts = [];
  List<Map<String, dynamic>> _notifications = [];
  List<Map<String, dynamic>> _searchResults = [];
  Map<String, dynamic>? _profileDataType;
  bool _isLoadingFn = true;
  bool _isNotifLoading = false;
  bool _isSearching = false;
  bool _isSearchLoading = false;
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _fetchData();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onSearchChanged() {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      if (_searchController.text.isNotEmpty) {
        _performSearch(_searchController.text);
      } else {
        setState(() {
          _isSearching = false;
          _searchResults = [];
        });
      }
    });
  }

  Future<void> _performSearch(String query) async {
    setState(() {
      _isSearching = true;
      _isSearchLoading = true;
    });

    try {
      final data = await Supabase.instance.client
          .from('posts')
          .select()
          .or('title.ilike.%$query%,description.ilike.%$query%,location.ilike.%$query%')
          .order('created_at', ascending: false)
          .limit(20);

      if (mounted) {
        setState(() {
          _searchResults = List<Map<String, dynamic>>.from(data);
          _isSearchLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSearchLoading = false);
      }
    }
  }

  Future<void> _fetchData() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;

    try {
      // Fetch Profile
      final profileData = await Supabase.instance.client
          .from('profiles')
          .select()
          .eq('id', user.id)
          .single();

      // Fetch Recent Posts
      final postsData = await Supabase.instance.client
          .from('posts')
          .select()
          .order('created_at', ascending: false)
          .limit(3);

      if (mounted) {
        setState(() {
          _profileDataType = profileData;
          _recentPosts = List<Map<String, dynamic>>.from(postsData);
          _isLoadingFn = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoadingFn = false);
    }
  }

  Future<void> _fetchNotifications({VoidCallback? onUpdate}) async {
    setState(() => _isNotifLoading = true);
    if (onUpdate != null) onUpdate();
    
    try {
      final data = await Supabase.instance.client
          .from('posts')
          .select('*, profiles:user_id(full_name)')
          .order('created_at', ascending: false)
          .limit(10);
      
      if (mounted) {
        setState(() {
          _notifications = List<Map<String, dynamic>>.from(data);
          _isNotifLoading = false;
        });
        if (onUpdate != null) onUpdate();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isNotifLoading = false);
        if (onUpdate != null) onUpdate();
      }
    }
  }

  void _showNotifications() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) {
          // Trigger fetch if not already loading or empty
          if (!_isNotifLoading && _notifications.isEmpty) {
            Future.microtask(() => _fetchNotifications(onUpdate: () => setModalState(() {})));
          }
          
          return Container(
            height: MediaQuery.of(context).size.height * 0.7,
            decoration: BoxDecoration(
              color: Theme.of(context).scaffoldBackgroundColor,
              borderRadius: BorderRadius.only(topLeft: Radius.circular(24), topRight: Radius.circular(24)),
            ),
            padding: EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Notifications', style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.bold)),
                    IconButton(icon: Icon(Icons.close), onPressed: () => Navigator.pop(context)),
                  ],
                ),
                SizedBox(height: 16),
                Expanded(
                  child: _isNotifLoading 
                    ? Center(child: CircularProgressIndicator())
                    : _notifications.isEmpty
                      ? Center(child: Text('No recent activities'))
                      : ListView.builder(
                          itemCount: _notifications.length,
                          itemBuilder: (context, index) {
                            final post = _notifications[index];
                            final userName = post['profiles']?['full_name'] ?? 'Someone';
                            final type = post['is_lost'] == true ? 'lost' : 'found';
                            final title = post['title'] ?? 'an item';
                            
                            return ListTile(
                              leading: CircleAvatar(
                                backgroundColor: post['is_lost'] == true ? Colors.red.shade100 : Colors.green.shade100,
                                child: Icon(
                                  post['is_lost'] == true ? Icons.search_off : Icons.check_circle, 
                                  color: post['is_lost'] == true ? Colors.red : Colors.green,
                                  size: 20,
                                ),
                              ),
                              title: Text('$userName reported a $type $title', style: TextStyle(fontSize: 14)),
                              subtitle: Text(post['created_at'] != null 
                                ? _getTimeAgo(DateTime.parse(post['created_at'])) 
                                : 'Recent'),
                              onTap: () {
                                Navigator.pop(context);
                                Navigator.push(context, MaterialPageRoute(builder: (_) => PostDetailsScreen(
                                  title: post['title'] ?? '',
                                  location: post['location'] ?? '',
                                  isLost: post['is_lost'] ?? true,
                                  imageUrl: post['image_url'] ?? '',
                                  description: post['description'],
                                  category: post['category'],
                                )));
                              },
                            );
                          },
                        ),
                ),
              ],
            ),
          );
        },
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

  @override
  Widget build(BuildContext context) {
    final fullName = _profileDataType?['full_name'] ?? 'User';
    final avatarUrl = _profileDataType?['avatar_url'];

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        toolbarHeight: 60,
        titleSpacing: 16,
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        title: Row(
          children: [
            Image.asset('assets/images/logo.png', height: 40, width: 40),
            SizedBox(width: 8),
            CampusAidLogo(fontSize: 20),
          ],
        ),
        actions: [
          Stack(
            children: [
              IconButton(onPressed: _showNotifications, icon: Icon(Icons.notifications_outlined, size: 26, color: Theme.of(context).iconTheme.color)),
              Positioned(
                right: 12,
                top: 12,
                child: Container(
                  height: 8,
                  width: 8,
                  decoration: BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                ),
              ),
            ],
          ),
          SizedBox(width: 8),
          GestureDetector(
            onTap: widget.onProfileTap,
            child: Padding(
              padding: EdgeInsets.only(right: 16),
              child: CircleAvatar(
                radius: 16,
                backgroundColor: Colors.grey[200],
                backgroundImage: avatarUrl != null ? NetworkImage(avatarUrl) : null,
                child: avatarUrl == null ? Icon(Icons.person, size: 20, color: Colors.grey) : null,
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(16, 8, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // HERO SECTION
            Container(
              padding: EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.indigo.shade600, Colors.indigo.shade900],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(color: Colors.indigo.withOpacity(0.3), blurRadius: 12, offset: Offset(0, 6)),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Hello, $fullName',
                    style: GoogleFonts.poppins(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w500),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Lost something?', 
                    style: GoogleFonts.poppins(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Find it faster with CampusAid.', 
                    style: TextStyle(color: Colors.white70, fontSize: 13)
                  ),
                  SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CreatePostScreen(isLost: true))),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.indigo,
                      padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      elevation: 0,
                    ),
                    child: Text('Report Lost Item', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
            
            SizedBox(height: 24),

            // WOW: QUICK SEARCH
            Container(
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8),
                ],
              ),
              child: TextField(
                decoration: InputDecoration(
                  hintText: 'Search for laptops, IDs, bags...',
                  hintStyle: TextStyle(color: Colors.grey),
                  prefixIcon: Icon(Icons.search, color: Colors.indigo),
                  suffixIcon: _searchController.text.isNotEmpty 
                    ? IconButton(
                        icon: Icon(Icons.clear, color: Colors.grey),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {
                            _isSearching = false;
                            _searchResults = [];
                          });
                        },
                      ) 
                    : null,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: EdgeInsets.all(16),
                ),
                controller: _searchController,
              ),
            ),

            SizedBox(height: 24),

            if (!_isSearching) ...[
              // QUICK ACTIONS
              Text('Quick Actions', style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.w600)),
              SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: ActionCard(
                      title: 'Lost',
                      subtitle: 'Post lost item',
                      gradientColors: [Color(0xFFEF5350), Color(0xFFC62828)], // Soft Red
                      icon: Icons.search_off_rounded,
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CreatePostScreen(isLost: true))),
                    ),
                  ),
                  SizedBox(width: 16),
                  Expanded(
                    child: ActionCard(
                      title: 'Found',
                      subtitle: 'Post found item',
                      gradientColors: [Color(0xFF66BB6A), Color(0xFF2E7D32)], // Soft Green
                      icon: Icons.check_circle_outline_rounded,
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CreatePostScreen(isLost: false))),
                    ),
                  ),
                ],
              ),
            ],

            SizedBox(height: 24),

            // RECENT ALERTS or SEARCH RESULTS
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _isSearching ? 'Search Results' : 'Recent Alerts', 
                  style: GoogleFonts.poppins(fontSize: 18, fontWeight: FontWeight.w600)
                ),
                if (!_isSearching)
                  TextButton(
                    onPressed: () {
                      // Navigate to Feed
                    }, 
                    child: Text('See All', style: TextStyle(color: Colors.indigo))
                  ),
              ],
            ),
            SizedBox(height: 8),
            if (_isSearching && _isSearchLoading)
              Center(child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: CircularProgressIndicator(),
              ))
            else if (_isSearching && _searchResults.isEmpty)
              Padding(
                padding: const EdgeInsets.all(20.0),
                child: Center(
                  child: Column(
                    children: [
                      Icon(Icons.search_off, size: 48, color: Colors.grey[400]),
                      SizedBox(height: 8),
                      Text('No items found matching "${_searchController.text}"', style: TextStyle(color: Colors.grey)),
                    ],
                  ),
                ),
              )
            else if (_isSearching)
              Column(
                children: _searchResults.map((post) {
                  return PostCard(
                    postId: (post['id'] as num?)?.toInt(),
                    ownerId: post['user_id'],
                    title: post['title'] ?? 'No Title',
                    location: post['location'] ?? 'Unknown',
                    isLost: post['is_lost'] ?? true,
                    imagePath: post['image_url'] ?? '',
                    description: post['description'],
                    category: post['category'],
                  );
                }).toList(),
              )
            else
              _isLoadingFn
                ? Center(child: CircularProgressIndicator())
                : _recentPosts.isEmpty
                    ? Text('No recent alerts')
                    : Column(
                        children: _recentPosts.map((post) {
                          return PostCard(
                            postId: (post['id'] as num?)?.toInt(),
                            ownerId: post['user_id'],
                            title: post['title'] ?? 'No Title',
                            location: post['location'] ?? 'Unknown',
                            isLost: post['is_lost'] ?? true,
                            imagePath: post['image_url'] ?? '',
                            description: post['description'],
                            category: post['category'],
                          );
                        }).toList(),
                      ),
          ],
        ),
      ),
    );
  }
}
