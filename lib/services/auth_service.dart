import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class FirebaseService {
  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Register a new user
  static Future<User?> registerUser(String email, String password) async {
    try {
      UserCredential userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      return userCredential.user;
    } catch (e) {
      print('Registration error: $e');
      rethrow;
    }
  }

  // Get current user
  static User? getCurrentUser() {
    return _auth.currentUser;
  }

  // Save user profile to Firestore
  static Future<void> saveUserProfile({
    required String userId,
    required String name,
    required String email,
    required String gender,
    required String preference,
    required DateTime dob,
    required String bio,
    required List<String> interests,
    required String jobTitle,
    required String education,
    required String location,
    required double height,
    required List<String> profilePics,
    required double minAge,
    required double maxAge,
    required double distanceRadius,
  }) async {
    try {
      await _firestore.collection('users').doc(userId).set({
        'name': name,
        'email': email,
        'gender': gender,
        'preference': preference,
        'dob': Timestamp.fromDate(dob),
        'bio': bio,
        'interests': interests,
        'jobTitle': jobTitle,
        'education': education,
        'location': location,
        'height': height,
        'profilePics': profilePics,
        'minAge': minAge,
        'maxAge': maxAge,
        'distanceRadius': distanceRadius,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error saving profile: $e');
      rethrow;
    }
  }

  // Login user
  static Future<User?> loginUser(String email, String password) async {
    try {
      UserCredential userCredential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      return userCredential.user;
    } catch (e) {
      print('Login error: $e');
      rethrow;
    }
  }

  // Sign out user
  static Future<void> signOut() async {
    await _auth.signOut();
  }
}