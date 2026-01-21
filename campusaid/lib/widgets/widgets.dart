import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../screens/post_details_screen.dart';

class PostCard extends StatelessWidget {
  final String title;
  final String location;
  final bool isLost;
  final String imagePath;
  final String? description; // Added for details
  final String? category;   // Added for details
  final Widget? trailing;   // Added for actions in Profile
  final int? postId;        // Added for comments
  final String? ownerId;    // Added for call feature

  PostCard({
    required this.title,
    required this.location,
    required this.isLost,
    required this.imagePath,
    this.postId,
    this.ownerId,
    this.description,
    this.category,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: () {
        Navigator.push(context, MaterialPageRoute(builder: (_) => PostDetailsScreen(
          postId: postId,
          ownerId: ownerId,
          title: title,
          location: location,
          isLost: isLost,
          imageUrl: imagePath,
          description: description,
          category: category,
        )));
      },
      child: Container(
        margin: EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(isDark ? 0.3 : 0.05), 
              blurRadius: 10, 
              offset: Offset(0, 4)
            ),
          ],
        ),
        child: Padding(
          padding: EdgeInsets.all(12),
          child: Row(
            children: [
              // 1. Thumbnail
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: isDark ? Colors.grey[800] : Colors.grey[200],
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: imagePath.isNotEmpty 
                    ? Image.network(
                        imagePath, 
                        fit: BoxFit.cover,
                        loadingBuilder: (context, child, loadingProgress) {
                          if (loadingProgress == null) return child;
                          return Center(
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              value: loadingProgress.expectedTotalBytes != null
                                  ? loadingProgress.cumulativeBytesLoaded / loadingProgress.expectedTotalBytes!
                                  : null,
                            ),
                          );
                        },
                        errorBuilder: (context, error, stackTrace) {
                          return Center(child: Icon(Icons.broken_image, size: 30, color: Colors.grey[400]));
                        },
                      )
                    : Center(child: Icon(Icons.image_not_supported, size: 30, color: Colors.grey[400])),
                ),
              ),
              SizedBox(width: 16),
              
              // 2. Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: isLost ? Colors.red.withOpacity(0.1) : Colors.green.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        isLost ? 'LOST' : 'FOUND',
                        style: TextStyle(
                          color: isLost ? Colors.redAccent : Colors.green,
                          fontWeight: FontWeight.bold,
                          fontSize: 10,
                        ),
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      title, 
                      style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w600),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.location_on_outlined, size: 14, color: Colors.grey),
                        SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            location, 
                            style: TextStyle(color: Colors.grey, fontSize: 13),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              
              // 3. Time & Arrow
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (trailing == null) ...[
                    Text('Recent', style: TextStyle(color: Colors.grey[600], fontSize: 11)),
                    SizedBox(height: 20),
                    Icon(Icons.chevron_right, color: Colors.grey[400]),
                  ] else 
                    trailing!,
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ActionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final List<Color> gradientColors;
  final IconData icon;
  final VoidCallback onTap;

  ActionCard({
    required this.title,
    required this.subtitle,
    required this.gradientColors,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 160,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: gradientColors,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(color: gradientColors.last.withOpacity(0.3), blurRadius: 8, offset: Offset(0, 4)),
          ],
        ),
        padding: EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              padding: EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 28, color: Colors.white),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.white.withOpacity(0.8),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class CampusAidLogo extends StatelessWidget {
  final double fontSize;
  final bool useThemeColorForAid; 
  
  const CampusAidLogo({super.key, this.fontSize = 32, this.useThemeColorForAid = false});

  @override
  Widget build(BuildContext context) {
    return RichText(
      text: TextSpan(
        style: GoogleFonts.poppins(
          fontSize: fontSize,
          fontWeight: FontWeight.bold,
        ),
        children: [
          TextSpan(
            text: 'C',
            style: TextStyle(color: Colors.green, fontSize: fontSize * 1.2),
          ),
          TextSpan(
            text: 'ampus',
            style: TextStyle(color: Colors.green),
          ),
          TextSpan(
            text: 'A',
            style: TextStyle(
              color: useThemeColorForAid ? Theme.of(context).primaryColor : Colors.red, 
              fontSize: fontSize * 1.2
            ),
          ),
          TextSpan(
            text: 'id',
            style: TextStyle(color: useThemeColorForAid ? Theme.of(context).primaryColor : Colors.red),
          ),
        ],
      ),
    );
  }
}
