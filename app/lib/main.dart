import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'config/theme.dart';
import 'providers/hydro_provider.dart';
import 'screens/dashboard_screen.dart';

void main() {
  runApp(const PantauHidroApp());
}

class PantauHidroApp extends StatelessWidget {
  const PantauHidroApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => HydroProvider()..init(),
      child: MaterialApp(
        title: 'PantauHidro',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          brightness: Brightness.dark,
          scaffoldBackgroundColor: AppColors.bgPrimary,
          colorScheme: const ColorScheme.dark(
            primary: AppColors.accentGreen,
            secondary: AppColors.accentCyan,
            surface: AppColors.bgCard,
          ),
          textTheme: GoogleFonts.interTextTheme(
            ThemeData.dark().textTheme,
          ),
          useMaterial3: true,
        ),
        home: const DashboardScreen(),
      ),
    );
  }
}
