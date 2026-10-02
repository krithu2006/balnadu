import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../firebase_options.dart';
import 'auth_validation.dart';

class ParentAccount {
  const ParentAccount({this.uid, this.name, this.email, this.photoUrl});
  final String? uid;
  final String? name;
  final String? email;
  final String? photoUrl;
}

/// SDK boundary. Tests inject an offline backend without initializing Firebase.
abstract class AuthBackend {
  Future<void> initialize();
  Stream<ParentAccount?> get accountChanges;
  Future<void> signIn();
  Future<void> signOut();
  Future<ParentAccount> createAccountWithEmailPassword({
    required String name,
    required String email,
    required String password,
  });
  Future<void> signInWithEmailPassword({
    required String email,
    required String password,
  });
  Future<void> sendPasswordResetEmail(String email);
}

class FirebaseAuthBackend implements AuthBackend {
  FirebaseAuth? _auth;
  static Future<void>? _googleInitialization;

  @override
  Future<void> initialize() async {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    _auth = FirebaseAuth.instance;
  }

  @override
  Stream<ParentAccount?> get accountChanges => _auth!.authStateChanges().map(
    (user) => user == null
        ? null
        : ParentAccount(
            uid: user.uid,
            name: user.displayName,
            email: user.email,
            photoUrl: user.photoURL,
          ),
  );

  Future<void> _initializeGoogle() =>
      _googleInitialization ??= GoogleSignIn.instance.initialize();

  @override
  Future<ParentAccount> createAccountWithEmailPassword({
    required String name,
    required String email,
    required String password,
  }) async {
    final credential = await _auth!.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    final user = credential.user!;
    await user.updateDisplayName(name);
    return ParentAccount(
      uid: user.uid,
      name: name,
      email: user.email,
      photoUrl: user.photoURL,
    );
  }

  @override
  Future<void> signInWithEmailPassword({
    required String email,
    required String password,
  }) async {
    await _auth!.signInWithEmailAndPassword(email: email, password: password);
  }

  @override
  Future<void> sendPasswordResetEmail(String email) =>
      _auth!.sendPasswordResetEmail(email: email);

  @override
  Future<void> signIn() async {
    if (kIsWeb) {
      await _auth!.signInWithPopup(GoogleAuthProvider());
      return;
    }
    await _initializeGoogle();
    if (!GoogleSignIn.instance.supportsAuthenticate()) {
      throw UnsupportedError('Google authentication unavailable');
    }
    final account = await GoogleSignIn.instance.authenticate();
    final token = account.authentication.idToken;
    if (token == null) throw StateError('Missing Google ID token');
    await _auth!.signInWithCredential(
      GoogleAuthProvider.credential(idToken: token),
    );
  }

  @override
  Future<void> signOut() async {
    // Firebase is the routing authority. Google cleanup never deletes data.
    await _auth!.signOut();
    if (!kIsWeb) {
      try {
        await _initializeGoogle();
        await GoogleSignIn.instance.signOut();
      } catch (_) {
        // Firebase has already ended the session, including when offline.
      }
    }
  }
}

enum EmailAuthOperation { create, login, reset }

class AuthService extends GetxService {
  AuthService({required this.backend});
  static const guestPreferenceKey = 'auth_guest_mode';
  static const configurationMessage =
      "Google sign-in isn't ready on this device yet.";
  static const networkMessage =
      'Please check your internet connection and try again.';
  static const genericMessage = "We couldn't sign you in. Please try again.";

  final AuthBackend backend;
  final resolved = false.obs;
  final guest = false.obs;
  final busy = false.obs;
  final account = Rxn<ParentAccount>();
  final error = RxnString();
  final emailOperation = Rxn<EmailAuthOperation>();
  SharedPreferences? _prefs;
  StreamSubscription<ParentAccount?>? _subscription;
  Timer? _resolutionTimeout;
  bool _ready = false;

  bool get canEnter => resolved.value && (account.value != null || guest.value);

  Future<AuthService> init() async {
    try {
      _prefs = await SharedPreferences.getInstance();
      guest.value = _prefs!.getBool(guestPreferenceKey) ?? false;
      await backend.initialize().timeout(const Duration(seconds: 12));
      _ready = true;
      _subscription = backend.accountChanges.listen((value) {
        _resolutionTimeout?.cancel();
        account.value = value;
        resolved.value = true;
      }, onError: (Object _) => _startupFailed());
      _resolutionTimeout = Timer(const Duration(seconds: 12), () {
        if (!resolved.value) _startupFailed();
      });
    } catch (_) {
      _startupFailed();
    }
    return this;
  }

  void _startupFailed() {
    resolved.value = true;
    error.value = configurationMessage;
  }

  Future<void> _setGuest(bool value) async {
    final prefs = _prefs ??= await SharedPreferences.getInstance();
    if (!await prefs.setBool(guestPreferenceKey, value)) {
      throw StateError('Could not save guest choice');
    }
    guest.value = value;
  }

  Future<void> continueAsGuest() async {
    if (busy.value) return;
    busy.value = true;
    error.value = null;
    try {
      await _setGuest(true);
      resolved.value = true;
    } catch (_) {
      error.value = 'We couldn’t save your choice. Please try again.';
    } finally {
      busy.value = false;
    }
  }

  Future<void> signInWithGoogle() async {
    if (busy.value) return;
    busy.value = true;
    error.value = null;
    try {
      if (!_ready) {
        error.value = configurationMessage;
        return;
      }
      await backend.signIn();
      await _setGuest(false);
    } catch (exception) {
      error.value = friendlyError(exception);
    } finally {
      busy.value = false;
    }
  }

  Future<void> signOut() async {
    if (busy.value) return;
    busy.value = true;
    error.value = null;
    try {
      await _setGuest(false);
      await backend.signOut();
    } catch (_) {
      error.value = 'We couldn’t sign you out. Please try again.';
    } finally {
      busy.value = false;
    }
  }

  Future<bool> _emailAction(
    EmailAuthOperation operation,
    Future<void> Function() action, {
    bool entersAccount = true,
  }) async {
    if (busy.value) return false;
    busy.value = true;
    emailOperation.value = operation;
    error.value = null;
    try {
      if (!_ready) {
        error.value = "Account sign-in isn't ready on this device yet.";
        return false;
      }
      await action();
      if (entersAccount) await _setGuest(false);
      return true;
    } catch (exception) {
      error.value = friendlyEmailError(exception);
      return false;
    } finally {
      emailOperation.value = null;
      busy.value = false;
    }
  }

  Future<bool> createAccountWithEmailPassword({
    required String name,
    required String email,
    required String password,
  }) async {
    if (busy.value) return false;
    final invalid =
        AuthValidation.name(name) ??
        AuthValidation.email(email) ??
        AuthValidation.password(password);
    if (invalid != null) {
      error.value = invalid;
      return false;
    }
    return _emailAction(EmailAuthOperation.create, () async {
      final created = await backend.createAccountWithEmailPassword(
        name: name.trim(),
        email: AuthValidation.normalizeEmail(email),
        password: password,
      );
      // Authentication state remains the routing authority. Refresh only the
      // display metadata of that same UID after Firebase saves the name.
      if (account.value != null && account.value!.uid == created.uid) {
        account.value = created;
      }
    });
  }

  Future<bool> signInWithEmailPassword({
    required String email,
    required String password,
  }) async {
    if (busy.value) return false;
    final invalid =
        AuthValidation.email(email) ?? AuthValidation.password(password);
    if (invalid != null) {
      error.value = invalid;
      return false;
    }
    return _emailAction(
      EmailAuthOperation.login,
      () => backend.signInWithEmailPassword(
        email: AuthValidation.normalizeEmail(email),
        password: password,
      ),
    );
  }

  Future<bool> sendPasswordResetEmail(String email) async {
    if (busy.value) return false;
    final invalid = AuthValidation.email(email);
    if (invalid != null) {
      error.value = invalid;
      return false;
    }
    return _emailAction(
      EmailAuthOperation.reset,
      () =>
          backend.sendPasswordResetEmail(AuthValidation.normalizeEmail(email)),
      entersAccount: false,
    );
  }

  static String friendlyEmailError(Object exception) {
    if (exception is FirebaseAuthException) {
      return switch (exception.code) {
        'email-already-in-use' => 'An account already exists with this email.',
        'invalid-email' => 'Enter a valid email address.',
        'weak-password' => 'Choose a stronger password.',
        'user-not-found' ||
        'wrong-password' ||
        'invalid-credential' => 'Email or password is incorrect.',
        'too-many-requests' => 'Too many attempts. Please try again later.',
        'network-request-failed' =>
          "You're offline. Check your connection and try again.",
        'account-exists-with-different-credential' ||
        'credential-already-in-use' =>
          'This email already has an account. Try signing in with Google.',
        'user-disabled' =>
          'This account is unavailable. Please contact support.',
        'operation-not-allowed' => "Email sign-in isn't available right now.",
        _ => "We couldn't complete that request. Please try again.",
      };
    }
    return "We couldn't complete that request. Please try again.";
  }

  static String? friendlyError(Object exception) {
    if (exception is GoogleSignInException) {
      switch (exception.code) {
        case GoogleSignInExceptionCode.canceled:
        case GoogleSignInExceptionCode.interrupted:
          return null;
        case GoogleSignInExceptionCode.clientConfigurationError:
        case GoogleSignInExceptionCode.providerConfigurationError:
        case GoogleSignInExceptionCode.uiUnavailable:
          return configurationMessage;
        default:
          return (exception.description ?? '').toLowerCase().contains('network')
              ? networkMessage
              : genericMessage;
      }
    }
    if (exception is FirebaseAuthException) {
      return switch (exception.code) {
        'popup-closed-by-user' || 'cancelled-popup-request' => null,
        'account-exists-with-different-credential' ||
        'credential-already-in-use' =>
          'This email already has an account. Try signing in with Google.',
        'network-request-failed' => networkMessage,
        'operation-not-allowed' ||
        'invalid-credential' ||
        'unauthorized-domain' ||
        'invalid-api-key' => configurationMessage,
        _ => genericMessage,
      };
    }
    if (exception is UnsupportedError || exception is MissingPluginException) {
      return configurationMessage;
    }
    if (exception is PlatformException) {
      return exception.code.toLowerCase().contains('network')
          ? networkMessage
          : configurationMessage;
    }
    return genericMessage;
  }

  @override
  void onClose() {
    _resolutionTimeout?.cancel();
    _subscription?.cancel();
    super.onClose();
  }
}
