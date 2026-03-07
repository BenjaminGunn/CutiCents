import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'theme/app_theme.dart';
import 'views/screens/home_screen.dart';
import 'viewmodels/expense_viewmodel.dart';
import 'viewmodels/itinerary_viewmodel.dart';
import 'viewmodels/trip_viewmodel.dart';
import 'viewmodels/user_viewmodel.dart';
import 'viewmodels/settlement_viewmodel.dart';
import 'services/firebase_service.dart';
import 'models/user.dart';
import 'models/trip.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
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
        ChangeNotifierProvider(
          create: (_) => ItineraryViewModel(),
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
    final tripViewModel = context.read<TripViewModel>();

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

    // Add sample trips for demonstration
    final sampleTrips = [
      Trip(
        id: 'trip1',
        name: 'Langkawi 2024',
        location: 'Malaysia',
        totalBudget: 5000,
        dailyBudget: 500,
        inviteCode: 'LANG24',
        memberIds: ['user1', 'user2'],
        status: TripStatus.completed,
        startDate: DateTime(2024, 3, 2),
        endDate: DateTime(2024, 3, 6),
        numberOfTravelers: 2,
        destinations: ['Kedah'],
        tripType: 'Leisure & Relaxation',
        interests: ['Beaches', 'Photography'],
        totalSpent: 4800,
      ),
      Trip(
        id: 'trip2',
        name: 'Pangkor 2024',
        location: 'Malaysia',
        totalBudget: 3000,
        dailyBudget: 400,
        inviteCode: 'PANG24',
        memberIds: ['user1'],
        status: TripStatus.ongoing,
        startDate: DateTime(2024, 4, 4),
        endDate: DateTime(2024, 4, 8),
        numberOfTravelers: 1,
        destinations: ['Perak'],
        tripType: 'Adventure & Outdoor',
        interests: ['Beaches', 'Water Sports'],
        totalSpent: 1500,
      ),
    ];

    for (final trip in sampleTrips) {
      tripViewModel.addTrip(trip);
    }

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
