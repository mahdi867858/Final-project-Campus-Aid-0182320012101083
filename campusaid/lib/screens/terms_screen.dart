import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class TermsScreen extends StatelessWidget {
  const TermsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textColor = Theme.of(context).textTheme.titleLarge?.color;
    final backgroundColor = Theme.of(context).scaffoldBackgroundColor;
    
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Terms & Conditions',
          style: GoogleFonts.poppins(fontWeight: FontWeight.bold, color: textColor),
        ),
        backgroundColor: backgroundColor,
        elevation: 0,
        iconTheme: IconThemeData(color: textColor),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(context, '📜 CampusAid – Terms & Conditions'),
            const SizedBox(height: 8),
            _buildSubtitle(context, 'Last Updated: 1 January 2026'),
            const Divider(height: 32),
            
            _buildSectionTitle(context, '1. Acceptance of Terms'),
            _buildParagraph(context, 
                'By accessing or using the CampusAid application, users agree to comply with and be bound by these Terms and Conditions. If a user does not agree with any part of these terms, they should not use the application.'),
            
            _buildSectionTitle(context, '2. User Eligibility'),
            _buildParagraph(context, 'CampusAid is strictly designed for campus students only.'),
            _buildParagraph(context, 'Users must provide accurate and valid information during registration, including:'),
            _buildBulletPoint(context, 'Full Name'),
            _buildBulletPoint(context, 'Student ID'),
            _buildBulletPoint(context, 'Batch, Section, and Department'),
            _buildBulletPoint(context, 'Blood Group'),
            _buildBulletPoint(context, 'Mobile Number'),
            _buildParagraph(context, 'Providing false or misleading information may result in account suspension or permanent removal.'),

            _buildSectionTitle(context, '3. Purpose of the Application'),
            _buildParagraph(context, 'CampusAid is intended solely for:'),
            _buildBulletPoint(context, 'Reporting and receiving Lost & Found item alerts'),
            _buildBulletPoint(context, 'Blood donation and emergency blood request notifications'),
            _buildBulletPoint(context, 'Sharing campus-related emergency information'),
            const SizedBox(height: 8),
            _buildParagraph(context, '❌ CampusAid is not a social media platform and should not be used for unrelated communication.', isBold: true, color: Colors.red),

            _buildSectionTitle(context, '4. User Responsibilities'),
            _buildBulletPoint(context, 'Users must post only genuine and relevant information.'),
            _buildBulletPoint(context, 'Fake, misleading, or inappropriate posts are strictly prohibited.'),
            _buildBulletPoint(context, 'Users are expected to behave responsibly and respectfully toward others.'),

            _buildSectionTitle(context, '5. Admin Verification & Control'),
            _buildParagraph(context, 'All posts are subject to admin review and approval before being broadcast.'),
            _buildParagraph(context, 'The admin reserves the right to reject, edit, or remove any post that:'),
            _buildBulletPoint(context, 'Contains false information'),
            _buildBulletPoint(context, 'Violates campus rules'),
            _buildBulletPoint(context, 'Is inappropriate or harmful'),
            
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, String text) {
    return Text(
      text,
      style: GoogleFonts.poppins(
        fontSize: 22, 
        fontWeight: FontWeight.bold,
        color: Theme.of(context).textTheme.titleLarge?.color,
      ),
    );
  }

  Widget _buildSubtitle(BuildContext context, String text) {
    return Text(
      text,
      style: GoogleFonts.poppins(
        fontSize: 14, 
        color: Theme.of(context).textTheme.bodySmall?.color, 
        fontStyle: FontStyle.italic
      ),
    );
  }

  Widget _buildSectionTitle(BuildContext context, String text) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.only(top: 24.0, bottom: 8.0),
      child: Text(
        text,
        style: GoogleFonts.poppins(
          fontSize: 18, 
          fontWeight: FontWeight.w600, 
          color: isDark ? Colors.indigoAccent[100] : Colors.indigo
        ),
      ),
    );
  }

  Widget _buildParagraph(BuildContext context, String text, {bool isBold = false, Color? color}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Text(
        text,
        style: GoogleFonts.poppins(
          fontSize: 14,
          fontWeight: isBold ? FontWeight.w600 : FontWeight.normal,
          color: color ?? Theme.of(context).textTheme.bodyLarge?.color,
          height: 1.5,
        ),
      ),
    );
  }

  Widget _buildBulletPoint(BuildContext context, String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 16.0, bottom: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('• ', style: TextStyle(
            fontSize: 16, 
            fontWeight: FontWeight.bold,
            color: Theme.of(context).textTheme.bodyLarge?.color,
          )),
          Expanded(
            child: Text(
              text,
              style: GoogleFonts.poppins(
                fontSize: 14, 
                height: 1.5,
                color: Theme.of(context).textTheme.bodyLarge?.color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
