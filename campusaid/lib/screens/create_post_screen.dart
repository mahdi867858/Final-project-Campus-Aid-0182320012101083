import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:typed_data';
import 'dart:io';

class CreatePostScreen extends StatefulWidget {
  final bool isLost;
  final int? postId;
  final String? initialTitle;
  final String? initialLocation;
  final String? initialDescription;
  final String? initialCategory;
  final File? initialImageMobile; // Renamed for clarity, though used less now
  final String? initialImageUrl;

  CreatePostScreen({
    required this.isLost,
    this.postId,
    this.initialTitle,
    this.initialLocation,
    this.initialDescription,
    this.initialCategory,
    this.initialImageMobile,
    this.initialImageUrl,
  });

  @override
  _CreatePostScreenState createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends State<CreatePostScreen> {
  late bool isLost;
  XFile? _imageFile;
  Uint8List? _imageBytes; // Added to store image bytes for cross-platform rendering
  final picker = ImagePicker();
  
  late TextEditingController _titleController;
  late TextEditingController _locationController;
  late TextEditingController _descriptionController;
  String? _selectedCategory;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    isLost = widget.isLost;
    // We don't auto-load initialImageMobile into _imageFile because XFile from File is tricky cross-platform
    // Use initialImageUrl if available for editing
    _titleController = TextEditingController(text: widget.initialTitle);
    _locationController = TextEditingController(text: widget.initialLocation);
    _descriptionController = TextEditingController(text: widget.initialDescription);
    _selectedCategory = widget.initialCategory;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _locationController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future getImage(ImageSource source) async {
    final pickedFile = await picker.pickImage(source: source);
    if (pickedFile != null) {
      final bytes = await pickedFile.readAsBytes();
      setState(() {
        _imageFile = pickedFile;
        _imageBytes = bytes;
      });
    }
  }

  Future<void> _submitPost() async {
    if (_titleController.text.isEmpty || _locationController.text.isEmpty || _selectedCategory == null) {
       ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Please fill all required fields'), backgroundColor: Colors.red));
       return;
    }

    setState(() => _isLoading = true);
    final supabase = Supabase.instance.client;
    final user = supabase.auth.currentUser;

    if (user == null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('You must be logged in'), backgroundColor: Colors.red));
        setState(() => _isLoading = false);
        return;
    }

    try {
      String? imageUrl = widget.initialImageUrl;

      // 1. Upload Image if new one selected
      if (_imageFile != null) {
        final bytes = await _imageFile!.readAsBytes();
        
        // Use .name for extension because .path is a blob URL on Web
        final rawExt = _imageFile!.name.split('.').last.toLowerCase();
        final fileExt = ['jpg', 'jpeg', 'png', 'webp', 'gif'].contains(rawExt) ? rawExt : 'png';
        
        final fileName = '${DateTime.now().millisecondsSinceEpoch}.$fileExt';
        final filePath = 'user_${user.id}/$fileName';
        
        final contentType = fileExt == 'jpg' || fileExt == 'jpeg' ? 'image/jpeg' : 'image/$fileExt';

        await supabase.storage.from('post_images').uploadBinary(
          filePath,
          bytes,
          fileOptions: FileOptions(
            contentType: contentType, 
            upsert: true
          ),
        );
        
        imageUrl = supabase.storage.from('post_images').getPublicUrl(filePath);
      }

      // 2. Prepare Data
      final data = {
        'user_id': user.id,
        'is_lost': isLost,
        'title': _titleController.text.trim(),
        'location': _locationController.text.trim(),
        'description': _descriptionController.text.trim(),
        'category': _selectedCategory,
        if (imageUrl != null) 'image_url': imageUrl,
      };

      // 3. Insert or Update
      if (widget.postId != null) {
        await supabase.from('posts').update(data).eq('id', widget.postId!);
      } else {
        await supabase.from('posts').insert(data);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(widget.postId != null ? 'Post Updated!' : 'Post Created!'),
          backgroundColor: Colors.green
        ));
        Navigator.pop(context, true); 
      }

    } on PostgrestException catch (e) {
       if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message), backgroundColor: Colors.red));
    } catch (e) {
       if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;
    bool isEditing = widget.postId != null;
    
    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Post' : (isLost ? 'Report Lost Item' : 'Report Found Item')),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isLost ? Colors.red.withOpacity(0.1) : Colors.green.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: isLost ? Colors.red.withOpacity(0.3) : Colors.green.withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline, color: isLost ? Colors.red : Colors.green),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      isLost 
                        ? 'Lost something? Fill details below. Photo is optional.' 
                        : 'Found something? Please upload a photo and details.',
                      style: TextStyle(fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 24),
            
            GestureDetector(
              onTap: () {
                showModalBottomSheet(
                  context: context,
                  builder: (context) => Container(
                    padding: EdgeInsets.all(20),
                    height: 150,
                    child: Column(
                      children: [
                        ListTile(
                          leading: Icon(Icons.camera_alt),
                          title: Text('Take Photo'),
                          onTap: () {
                            Navigator.pop(context);
                            getImage(ImageSource.camera);
                          },
                        ),
                        ListTile(
                          leading: Icon(Icons.photo_library),
                          title: Text('Choose from Gallery'),
                          onTap: () {
                            Navigator.pop(context);
                            getImage(ImageSource.gallery);
                          },
                        ),
                      ],
                    ),
                  ),
                );
              },
              child: Container(
                height: 200,
                decoration: BoxDecoration(
                  color: isDark ? Colors.grey[900] : Colors.grey[100],
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey[300]!),
                ),
                child: (_imageBytes != null || (kIsWeb && _imageFile != null))
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: kIsWeb 
                          ? Image.network(_imageFile!.path, fit: BoxFit.cover, width: double.infinity)
                          : Image.memory(_imageBytes!, fit: BoxFit.cover, width: double.infinity),
                      )
                    : (widget.initialImageUrl != null && widget.initialImageUrl!.isNotEmpty)
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: Image.network(widget.initialImageUrl!, fit: BoxFit.cover, width: double.infinity),
                          )
                        : Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.add_a_photo, size: 48, color: Colors.grey[400]),
                              SizedBox(height: 8),
                              Text('Add Photo (Tap here)', style: TextStyle(color: Colors.grey[600])),
                            ],
                          ),
              ),
            ),
            SizedBox(height: 24),
            TextField(
              controller: _titleController,
              decoration: InputDecoration(
                labelText: 'Item Name',
                hintText: 'e.g., Blue Samsung Galaxy S21',
              ),
            ),
            SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _selectedCategory,
              decoration: InputDecoration(labelText: 'Category'),
              items: ['Electronics', 'Clothing', 'Books', 'Keys', 'Wallet', 'Other']
                  .map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
              onChanged: (val) {
                setState(() => _selectedCategory = val);
              },
            ),
            SizedBox(height: 16),
            TextField(
              controller: _locationController,
              decoration: InputDecoration(
                labelText: 'Location',
                hintText: isLost ? 'Where did you lose it?' : 'Where did you find it?',
                prefixIcon: Icon(Icons.location_on_outlined),
              ),
            ),
            SizedBox(height: 16),
            TextField(
              controller: _descriptionController,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: 'Description',
                hintText: 'Provide detailed description...',
                alignLabelWithHint: true,
              ),
            ),
            SizedBox(height: 32),
            ElevatedButton(
              onPressed: _isLoading ? null : _submitPost,
              style: ElevatedButton.styleFrom(
                backgroundColor: isLost ? Colors.red : Colors.green,
                foregroundColor: Colors.white,
              ),
              child: _isLoading 
                ? SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                : Text(isEditing ? 'Update Post' : 'Post Item', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }
}
