import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter/foundation.dart';
import '../domain/auth_repository.dart';

class FirebaseAuthRepository implements AuthRepository {
  final FirebaseAuth _firebaseAuth;
  final GoogleSignIn _googleSignIn;

  FirebaseAuthRepository({
    FirebaseAuth? firebaseAuth,
    GoogleSignIn? googleSignIn,
    FirebaseFirestore? firestore,
  }) : _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance,
       _googleSignIn = googleSignIn ?? GoogleSignIn(
         serverClientId: '854711836346-p4s049j2i67rqoo735dt2m2mojjtgu91.apps.googleusercontent.com',
       ),
       _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  @override
  Stream<User?> authStateChanges() => _firebaseAuth.authStateChanges();

  @override
  User? get currentUser => _firebaseAuth.currentUser;

  @override
  Future<void> signInAnonymously() async {
    try {
      UserCredential userCredential = await _firebaseAuth.signInAnonymously();
      await _syncUserToFirestore(userCredential.user);
    } catch (e) {
      debugPrint("Error signing in anonymously: $e");
      rethrow;
    }
  }

  @override
  Future<void> signInWithGoogle() async {
    try {
      if (kIsWeb) {
        // Web sign-in
        GoogleAuthProvider authProvider = GoogleAuthProvider();
        await _firebaseAuth.signInWithPopup(authProvider);
      } else {
        // Mobile sign-in
        final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
        if (googleUser == null) {
          return; // user canceled sign in
        }

        final GoogleSignInAuthentication googleAuth =
            await googleUser.authentication;
        final AuthCredential credential = GoogleAuthProvider.credential(
          accessToken: googleAuth.accessToken,
          idToken: googleAuth.idToken,
        );

        UserCredential userCredential = await _firebaseAuth.signInWithCredential(credential);
        await _syncUserToFirestore(userCredential.user);
      }
    } catch (e) {
      debugPrint("Error signing in with Google: $e");
      rethrow;
    }
  }

  Future<void> _syncUserToFirestore(User? user) async {
    if (user == null) return;
    
    final userRef = _firestore.collection('users').doc(user.uid);
    final docSnapshot = await userRef.get();
    
    if (!docSnapshot.exists) {
      await userRef.set({
        'uid': user.uid,
        'email': user.email ?? '',
        'name': user.displayName ?? 'Google User',
        'createdAt': FieldValue.serverTimestamp(),
        'banned': false,
        'loyaltyPoints': 0,
        'orderCount': 0,
        'referralCode': user.uid.substring(0, 6).toUpperCase(),
      });
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
    } catch (e) {
      debugPrint("Error signing out of Google: $e");
    }
    await _firebaseAuth.signOut();
  }

  @override
  Future<void> deleteAccount() async {
    final user = _firebaseAuth.currentUser;
    if (user == null) return;

    try {
      // 1. Delete user data from Firestore
      await _firestore.collection('users').doc(user.uid).delete();
      
      // 2. Delete the Firebase User account
      await user.delete();
      
      // 3. Significance for Google Sign-In
      await _googleSignIn.signOut();
    } catch (e) {
      debugPrint("Error deleting account: $e");
      rethrow;
    }
  }
}
