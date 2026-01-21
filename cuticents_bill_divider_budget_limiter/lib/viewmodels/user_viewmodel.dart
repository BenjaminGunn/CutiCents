import 'package:flutter/foundation.dart';
import '../models/user.dart';
import '../services/firebase_service.dart';

class UserViewModel extends ChangeNotifier {
  final FirebaseService _firebaseService;

  User? _currentUser;
  Map<String, User> _usersCache = {};
  bool _isLoading = false;
  String? _errorMessage;

  UserViewModel({FirebaseService? firebaseService})
      : _firebaseService = firebaseService ?? FirebaseService();

  // Getters
  User? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isLoggedIn => _currentUser != null;

  /// Get user by ID (with caching)
  User? getUserById(String userId) {
    return _usersCache[userId];
  }

  /// Get user name by ID
  String getUserName(String userId) {
    if (_currentUser?.id == userId) {
      return 'You';
    }
    return _usersCache[userId]?.name ?? 'Unknown';
  }

  /// Get map of user IDs to names
  Map<String, String> getUserNames(List<String> userIds) {
    final names = <String, String>{};
    for (final id in userIds) {
      names[id] = getUserName(id);
    }
    return names;
  }

  /// Sign in (mock implementation - replace with Firebase Auth)
  Future<String?> signIn({
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // TODO: Replace with actual Firebase Auth
      // For now, create a mock user
      final userId = email.hashCode.toString();
      _currentUser = User(
        id: userId,
        name: email.split('@').first,
        email: email,
      );

      // Save to Firestore
      await _firebaseService.createUser(_currentUser!);

      _usersCache[_currentUser!.id] = _currentUser!;

      _isLoading = false;
      notifyListeners();
      return null;
    } catch (e) {
      _isLoading = false;
      _errorMessage = 'Failed to sign in: $e';
      notifyListeners();
      return _errorMessage;
    }
  }

  /// Sign up (mock implementation - replace with Firebase Auth)
  Future<String?> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // TODO: Replace with actual Firebase Auth
      final userId = DateTime.now().millisecondsSinceEpoch.toString();
      _currentUser = User(
        id: userId,
        name: name,
        email: email,
      );

      await _firebaseService.createUser(_currentUser!);

      _usersCache[_currentUser!.id] = _currentUser!;

      _isLoading = false;
      notifyListeners();
      return null;
    } catch (e) {
      _isLoading = false;
      _errorMessage = 'Failed to sign up: $e';
      notifyListeners();
      return _errorMessage;
    }
  }

  /// Sign out
  void signOut() {
    _currentUser = null;
    notifyListeners();
  }

  /// Load users for a trip (batch load for efficiency)
  Future<void> loadTripMembers(List<String> memberIds) async {
    try {
      for (final memberId in memberIds) {
        if (!_usersCache.containsKey(memberId)) {
          final user = await _firebaseService.getUser(memberId);
          if (user != null) {
            _usersCache[memberId] = user;
          }
        }
      }
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to load members: $e';
      notifyListeners();
    }
  }

  /// Get list of User objects for member IDs
  List<User> getMemberUsers(List<String> memberIds) {
    return memberIds
        .map((id) => _usersCache[id])
        .whereType<User>()
        .toList();
  }

  /// Update user profile
  Future<String?> updateProfile({
    String? name,
    String? avatarUrl,
  }) async {
    if (_currentUser == null) {
      return 'No user logged in';
    }

    try {
      _currentUser = _currentUser!.copyWith(
        name: name ?? _currentUser!.name,
        avatarUrl: avatarUrl ?? _currentUser!.avatarUrl,
      );

      await _firebaseService.updateUser(_currentUser!);

      _usersCache[_currentUser!.id] = _currentUser!;
      notifyListeners();
      return null;
    } catch (e) {
      return 'Failed to update profile: $e';
    }
  }

  /// Set current user (for mock/testing)
  void setCurrentUser(User user) {
    _currentUser = user;
    _usersCache[user.id] = user;
    notifyListeners();
  }

  /// Add user to cache
  void cacheUser(User user) {
    _usersCache[user.id] = user;
  }

  /// Clear error
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
