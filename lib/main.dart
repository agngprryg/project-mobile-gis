import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'firebase_options.dart';
import 'screens/auth_wrapper.dart'; // BARU: route guard
import 'services/firebase_service.dart';
import 'services/location_service.dart';
import 'services/auth_service.dart'; // BARU
import 'services/notification_service.dart'; // BARU
import 'package:intl/date_symbol_data_local.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID', null);
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthService()), // BARU
        ChangeNotifierProvider(create: (_) => NotificationService()), // BARU
        ChangeNotifierProvider(create: (_) => FirebaseService()),
        ChangeNotifierProvider(create: (_) => LocationService()),
      ],
      child: MaterialApp(
        title: 'GIS Longsor Slamet',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF1B5E20),
            primary: const Color(0xFF1B5E20),
            secondary: const Color(0xFFFF6F00),
          ),
          useMaterial3: true,
          fontFamily: 'Roboto',
        ),
        // BARU: AuthWrapper menggantikan SplashScreen sebagai home
        // AuthWrapper otomatis redirect ke Login atau Map
        home: const AuthWrapper(),
      ),
    );
  }
}
