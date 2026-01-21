import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'theme/app_theme.dart';
import 'views/screens/home_screen.dart';
import 'viewmodels/expense_viewmodel.dart';
import 'viewmodels/trip_viewmodel.dart';
import 'viewmodels/user_viewmodel.dart';
import 'viewmodels/settlement_viewmodel.dart';
import 'services/firebase_service.dart';
import 'models/user.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const CutiCentsApp());
}

class CutiCentsApp extends StatelessWidget {
  const CutiCentsApp({super.key});

  @override
  Widget build(BuildContext context) {
    final firebaseService = FirebaseService();

    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => UserViewModel(firebaseService: firebaseService),
        ),
        ChangeNotifierProvider(
          create: (_) => TripViewModel(firebaseService: firebaseService),
        ),
        ChangeNotifierProvider(
          create: (_) => ExpenseViewModel(),
        ),
        ChangeNotifierProvider(
          create: (_) => SettlementViewModel(firebaseService: firebaseService),
        ),
      ],
      child: MaterialApp(
        title: 'CutiCents',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: const AppInitializer(),
      ),
    );
  }
}

class AppInitializer extends StatefulWidget {
  const AppInitializer({super.key});

  @override
  State<AppInitializer> createState() => _AppInitializerState();
}

class _AppInitializerState extends State<AppInitializer> {
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initializeMockData();
    });
  }

  void _initializeMockData() {
    final userViewModel = context.read<UserViewModel>();

    // Create mock current user
    final mockUser = User(
      id: 'user1',
      name: 'You',
      email: 'you@email.com',
    );
    userViewModel.setCurrentUser(mockUser);

    // Add mock friend
    userViewModel.cacheUser(User(
      id: 'user2',
      name: 'Alice',
      email: 'alice@email.com',
    ));

    setState(() {
      _isInitialized = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_isInitialized) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }
    return const HomeScreen();
  }
}
