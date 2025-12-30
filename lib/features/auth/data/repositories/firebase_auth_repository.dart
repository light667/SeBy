import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/repositories/auth_repository.dart';
import '../models/user_model.dart';

class FirebaseAuthRepository implements AuthRepository {
  final FirebaseAuth _firebaseAuth;
  final FirebaseFirestore _firestore;

  FirebaseAuthRepository(this._firebaseAuth, this._firestore);

  @override
  Stream<UserEntity?> get authStateChanges {
    return _firebaseAuth.authStateChanges().asyncMap((firebaseUser) async {
      if (firebaseUser == null) return null;
      try {
        final doc = await _firestore.collection('users').doc(firebaseUser.uid).get();
        if (doc.exists) {
          return UserModel.fromDocument(doc);
        }
        // Fallback if user exists in Auth but not Firestore (shouldn't happen ideally)
        return UserModel(
          id: firebaseUser.uid,
          email: firebaseUser.email ?? '',
          name: firebaseUser.displayName ?? 'No Name',
        );
      } catch (e) {
        // Handle error or return minimal user
        return null;
      }
    });
  }

  @override
  Future<UserEntity> signInWithEmail({required String email, required String password}) async {
    final credential = await _firebaseAuth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    final uid = credential.user!.uid;
    final doc = await _firestore.collection('users').doc(uid).get();
    return UserModel.fromDocument(doc);
  }

  @override
  Future<UserEntity> signUpWithEmail({
    required String email,
    required String password,
    required String name,
  }) async {
    final credential = await _firebaseAuth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    
    final userModel = UserModel(
      id: credential.user!.uid,
      email: email,
      name: name,
    );

    // Save to Firestore
    await _firestore.collection('users').doc(userModel.id).set(userModel.toJson());

    return userModel;
  }

  @override
  Future<UserEntity> signInWithGoogle() async {
    final GoogleSignIn googleSignIn = GoogleSignIn();
    final GoogleSignInAccount? googleUser = await googleSignIn.signIn();
    
    if (googleUser == null) {
      throw Exception('Google Sign In annulé');
    }

    final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
    final credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );

    final userCredential = await _firebaseAuth.signInWithCredential(credential);
    final uid = userCredential.user!.uid;
    
    // Check if user exists in Firestore
    final doc = await _firestore.collection('users').doc(uid).get();
    
    if (doc.exists) {
      return UserModel.fromDocument(doc);
    } else {
      // Create new user document
      final userModel = UserModel(
        id: uid,
        email: userCredential.user!.email ?? '',
        name: userCredential.user!.displayName ?? 'No Name',
      );
      await _firestore.collection('users').doc(uid).set(userModel.toJson());
      return userModel;
    }
  }

  @override
  Future<void> signOut() async {
    await GoogleSignIn().signOut();
    return _firebaseAuth.signOut();
  }

  @override
  Future<UserEntity?> getCurrentUser() async {
    final user = _firebaseAuth.currentUser;
    if (user == null) return null;
    final doc = await _firestore.collection('users').doc(user.uid).get();
    if (doc.exists) {
        return UserModel.fromDocument(doc);
    }
    return null;
  }
}
