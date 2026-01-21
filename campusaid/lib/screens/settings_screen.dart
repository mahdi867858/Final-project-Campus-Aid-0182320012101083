import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../main.dart';
import 'terms_screen.dart';

class SettingsScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Settings',
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.bold,
            color: Theme.of(context).textTheme.bodyLarge?.color,
          ),
        ),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        iconTheme: IconThemeData(color: Theme.of(context).iconTheme.color),
      ),
      body: ValueListenableBuilder<ThemeMode>(
        valueListenable: themeModeNotifier,
        builder: (context, mode, child) {
          final isDark = mode == ThemeMode.dark ||
              (mode == ThemeMode.system &&
                  MediaQuery.of(context).platformBrightness == Brightness.dark);

          return ListView(
            children: [
              SwitchListTile(
                title: Text('Dark Mode', style: GoogleFonts.poppins()),
                secondary: Icon(isDark ? Icons.dark_mode : Icons.light_mode),
                value: isDark,
                onChanged: (val) {
                  themeModeNotifier.value = val ? ThemeMode.dark : ThemeMode.light;
                },
              ),
              Divider(),
              ListTile(
                title: Text('Terms & Conditions', style: GoogleFonts.poppins()),
                leading: Icon(Icons.description_outlined),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const TermsScreen()),
                  );
                },
              ),
              ListTile(
                title: Text('About', style: GoogleFonts.poppins()),
                subtitle: Text('CampusAid v1.0.0'),
                leading: Icon(Icons.info_outline),
              ),
            ],
          );
        },
      ),
    );
  }
}
