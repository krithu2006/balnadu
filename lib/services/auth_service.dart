import 'auth_copy.dart';
import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'cloud_local_store.dart';

import '../firebase_options.dart';
import 'auth_validation.dart';

class ParentAccount {
  const ParentAccount({
    this.uid,
    this.name,
    this.email,
    this.photoUrl,
    this.providerIds = const [],
  });
  final String? uid;
  final String? name;
  final String? email;
  final String? photoUrl;
  final List<String> providerIds;
  bool get canChangePassword =>
      providerIds.contains('password') &&
      uid != null &&
      email?.isNotEmpty == true;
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
  Future<void> verifyCurrentLogin(String uid);
  Future<void> changePassword({
    required String uid,
    required String currentPassword,
    required String newPassword,
  });
}

abstract class ParentRecoveryBackend {
  Future<void> reauthenticateParent({required String uid, String? password});
}

abstract interface class AccountDeletionAuthBackend
    implements ParentRecoveryBackend {
  Future<String?> freshDeletionToken(String uid);
}

class FirebaseAuthBackend implements AuthBackend, AccountDeletionAuthBackend {
  FirebaseAuthBackend({FirebaseAuth? auth}) {
    _auth = auth;
  }
  FirebaseAuth? _auth;
  static Future<void>? _googleInitialization;

  @override
  Future<void> initialize() async {
    if (_auth != null) return;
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
            providerIds: user.providerData
                .map((provider) => provider.providerId)
                .toList(growable: false),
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
      providerIds: user.providerData
          .map((provider) => provider.providerId)
          .toList(growable: false),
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
  Future<void> verifyCurrentLogin(String uid) async {
    final user = _auth!.currentUser;
    if (user == null || user.uid != uid) return;
    // Only called after a server authorization failure, never on a Sync tap.
    await user.reload();
    await user.getIdToken(true);
  }

  @override
  Future<void> changePassword({
    required String uid,
    required String currentPassword,
    required String newPassword,
  }) async {
    final user = _auth!.currentUser;
    if (user == null || user.uid != uid) {
      throw FirebaseAuthException(code: 'user-token-expired');
    }
    if (user.email == null ||
        !user.providerData.any((p) => p.providerId == 'password')) {
      throw FirebaseAuthException(code: 'operation-not-allowed');
    }
    final credential = EmailAuthProvider.credential(
      email: user.email!,
      password: currentPassword,
    );
    Future<void> reauthenticate() async {
      await user.reauthenticateWithCredential(credential);
      if (_auth!.currentUser?.uid != uid) {
        throw FirebaseAuthException(code: 'user-token-expired');
      }
    }

    await reauthenticate();
    try {
      await user.updatePassword(newPassword);
    } on FirebaseAuthException catch (exception) {
      if (exception.code != 'requires-recent-login') rethrow;
      // Firebase remains the authority. Renew credentials once if the recent
      // login requirement changes between verification and the update.
      await reauthenticate();
      await user.updatePassword(newPassword);
    }
  }

  @override
  Future<void> reauthenticateParent({
    required String uid,
    String? password,
  }) async {
    final user = _auth!.currentUser;
    if (user == null || user.uid != uid) {
      throw FirebaseAuthException(code: 'user-token-expired');
    }
    if (password != null && user.email != null) {
      await user.reauthenticateWithCredential(
        EmailAuthProvider.credential(email: user.email!, password: password),
      );
    } else if (kIsWeb) {
      await user.reauthenticateWithPopup(GoogleAuthProvider());
    } else {
      await _initializeGoogle();
      final account = await GoogleSignIn.instance.authenticate();
      final token = account.authentication.idToken;
      if (token == null || _auth!.currentUser?.uid != uid) {
        throw FirebaseAuthException(code: 'user-token-expired');
      }
      await user.reauthenticateWithCredential(
        GoogleAuthProvider.credential(idToken: token),
      );
    }
    if (_auth!.currentUser?.uid != uid) {
      throw FirebaseAuthException(code: 'user-token-expired');
    }
  }

  @override
  Future<String?> freshDeletionToken(String uid) async {
    final user = _auth?.currentUser;
    if (user?.uid != uid) return null;
    return user!.getIdToken(true);
  }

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

enum EmailAuthOperation { create, login, reset, changePassword }

class AuthService extends GetxService {
  AuthService({required this.backend});
  static const guestPreferenceKey = 'auth_guest_mode';
  static String get configurationMessage =>
      authText('auth_error_google_unavailable');
  static String get networkMessage => authText('auth_error_connection');
  static String get genericMessage => authText('auth_error_signin');

  final AuthBackend backend;
  final resolved = false.obs;
  final guest = false.obs;
  final busy = false.obs;
  final account = Rxn<ParentAccount>();
  final error = RxnString();
  final emailOperation = Rxn<EmailAuthOperation>();
  final signInAgainRequired = false.obs;

  /// Transient UI request only: restored sessions and reauthentication do not
  /// trigger setup. No account, child or cloud record is written here.
  final setupPending = false.obs;
  String? _endingUid;
  String? _lastAccountUid;
  int _explicitSessionChoice = 0;
  SharedPreferences? _prefs;
  StreamSubscription<ParentAccount?>? _subscription;
  Timer? _resolutionTimeout;
  bool _ready = false;

  bool get canEnter =>
      resolved.value &&
      !signInAgainRequired.value &&
      (account.value != null || guest.value);

  int get workspaceSessionRevision => _explicitSessionChoice;

  bool get canConfirmParentRecovery {
    final current = account.value;
    return canEnter &&
        backend is ParentRecoveryBackend &&
        current?.uid != null &&
        (current!.canChangePassword ||
            current.providerIds.contains('google.com'));
  }

  Future<bool> confirmParentRecovery({String? password}) async {
    final current = account.value;
    final verifier = backend;
    if (!canConfirmParentRecovery ||
        current == null ||
        verifier is! ParentRecoveryBackend ||
        (current.canChangePassword
            ? password?.isNotEmpty != true
            : password != null)) {
      return false;
    }
    final choice = _explicitSessionChoice;
    try {
      await (verifier as ParentRecoveryBackend).reauthenticateParent(
        uid: current.uid!,
        password: password,
      );
      return canEnter &&
          account.value?.uid == current.uid &&
          choice == _explicitSessionChoice;
    } catch (_) {
      return false;
    }
  }

  static bool isInvalidLogin(Object exception) =>
      exception is FirebaseAuthException &&
      const {
        'user-token-expired',
        'invalid-user-token',
        'user-disabled',
        'user-not-found',
      }.contains(exception.code);

  /// Returns true only after Firebase confirms the same account is no longer
  /// usable. Offline, permission, and stale-account failures do not end a login.
  Future<bool> confirmCurrentLogin(String uid) async {
    if (account.value?.uid != uid) return false;
    final choice = _explicitSessionChoice;
    try {
      await backend.verifyCurrentLogin(uid);
    } catch (exception) {
      if (choice != _explicitSessionChoice) return false;
      if (exception is FirebaseAuthException &&
          exception.code == 'user-not-found' &&
          (account.value?.uid == uid ||
              (account.value == null && _lastAccountUid == uid))) {
        final prefs = _prefs ?? await SharedPreferences.getInstance();
        final store = PreferencesAccountStore(prefs);
        await store.recordAcceptedDeletion(uid);
        await store.finishInactiveDeletionCleanup();
      }
      // The Firebase SDK can publish null before throwing the refresh error.
      return handleInvalidLogin(
        exception,
        uid,
        allowSignedOut: account.value == null && _lastAccountUid == uid,
      );
    }
    return false;
  }

  Future<bool> handleInvalidLogin(
    Object exception,
    String uid, {
    bool allowSignedOut = false,
  }) async {
    if (!isInvalidLogin(exception) ||
        (account.value?.uid != uid &&
            !(allowSignedOut &&
                account.value == null &&
                _lastAccountUid == uid))) {
      return false;
    }
    if (_endingUid == uid) return true;
    _endingUid = uid;
    setupPending.value = false;
    signInAgainRequired.value = true;
    error.value = null;
    try {
      await _setGuest(false);
      if (account.value?.uid == uid) await backend.signOut();
    } catch (_) {
      // The confirmed invalid account must not keep accessing account screens.
      // All progress remains in the existing UID cache; no data is removed.
    } finally {
      if (account.value?.uid == uid) {
        account.value = null;
      } else if (account.value != null) {
        signInAgainRequired.value = false;
      }
      resolved.value = true;
      _endingUid = null;
    }
    return true;
  }

  Future<AuthService> init() async {
    try {
      _prefs = await SharedPreferences.getInstance();
      guest.value = _prefs!.getBool(guestPreferenceKey) ?? false;
      await backend.initialize().timeout(const Duration(seconds: 12));
      _ready = true;
      _subscription = backend.accountChanges.listen(
        (value) {
          _resolutionTimeout?.cancel();
          account.value = value;
          if (value?.uid != null) _lastAccountUid = value!.uid;
          resolved.value = true;
        },
        onError: (Object exception) {
          final uid = account.value?.uid;
          if (uid != null && isInvalidLogin(exception)) {
            unawaited(handleInvalidLogin(exception, uid));
          } else {
            _startupFailed();
          }
        },
      );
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
    setupPending.value = false;
    _explicitSessionChoice++;
    busy.value = true;
    error.value = null;
    try {
      await _setGuest(true);
      signInAgainRequired.value = false;
      resolved.value = true;
    } catch (_) {
      error.value = authText('auth_error_guest');
    } finally {
      busy.value = false;
    }
  }

  Future<void> signInWithGoogle() async {
    if (busy.value) return;
    _explicitSessionChoice++;
    busy.value = true;
    error.value = null;
    try {
      if (!_ready) {
        error.value = configurationMessage;
        return;
      }
      await backend.signIn();
      await _setGuest(false);
      signInAgainRequired.value = false;
      setupPending.value = true;
    } catch (exception) {
      error.value = friendlyError(exception);
    } finally {
      busy.value = false;
    }
  }

  Future<void> signOut() async {
    if (busy.value) return;
    setupPending.value = false;
    _explicitSessionChoice++;
    busy.value = true;
    error.value = null;
    try {
      await _setGuest(false);
      await backend.signOut();
    } catch (_) {
      error.value = authText('auth_error_signout');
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
    if (entersAccount) _explicitSessionChoice++;
    busy.value = true;
    emailOperation.value = operation;
    error.value = null;
    final startingUid = account.value?.uid;
    try {
      if (!_ready) {
        error.value = authText('auth_error_account_unavailable');
        return false;
      }
      await action();
      if (entersAccount) {
        await _setGuest(false);
        signInAgainRequired.value = false;
        setupPending.value = true;
      }
      return true;
    } catch (exception) {
      if (!entersAccount &&
          operation == EmailAuthOperation.changePassword &&
          startingUid != null &&
          await handleInvalidLogin(exception, startingUid)) {
        return false;
      }
      error.value = friendlyEmailError(exception, operation: operation);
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
    final invalid = AuthValidation.resetEmail(email);
    if (invalid != null) {
      error.value = invalid;
      return false;
    }
    return _emailAction(
      EmailAuthOperation.reset,
      () => backend.sendPasswordResetEmail(email.trim()),
      entersAccount: false,
    );
  }

  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
    required String confirmation,
  }) async {
    if (busy.value) return false;
    final user = account.value;
    if (user?.canChangePassword != true) {
      error.value = authText('auth_error_password_provider');
      return false;
    }
    final invalid =
        AuthValidation.currentPassword(currentPassword) ??
        AuthValidation.password(newPassword) ??
        AuthValidation.confirmation(confirmation, newPassword);
    if (invalid != null) {
      error.value = invalid;
      return false;
    }
    return _emailAction(EmailAuthOperation.changePassword, () async {
      await backend.changePassword(
        uid: user!.uid!,
        currentPassword: currentPassword,
        newPassword: newPassword,
      );
      if (account.value?.uid != user.uid) {
        throw FirebaseAuthException(code: 'user-token-expired');
      }
    }, entersAccount: false);
  }

  static String friendlyEmailError(
    Object exception, {
    EmailAuthOperation? operation,
  }) {
    if (exception is FirebaseAuthException) {
      if (operation == EmailAuthOperation.reset &&
          !const {
            'invalid-email',
            'network-request-failed',
            'too-many-requests',
          }.contains(exception.code)) {
        return authText('auth_reset_error_message');
      }
      if (operation == EmailAuthOperation.changePassword) {
        final specific = switch (exception.code) {
          'wrong-password' ||
          'invalid-credential' => authText('auth_error_current'),
          'requires-recent-login' => authText('auth_error_recent'),
          'user-token-expired' ||
          'user-not-found' => authText('auth_error_session'),
          'operation-not-allowed' => authText('auth_error_change_unavailable'),
          _ => null,
        };
        if (specific != null) return specific;
      }
      return switch (exception.code) {
        'email-already-in-use' => authText('auth_error_email_exists'),
        'invalid-email' => authText('auth_validate_email'),
        'weak-password' => authText('auth_error_weak'),
        'user-not-found' ||
        'wrong-password' ||
        'invalid-credential' => authText('auth_signin_error_message'),
        'too-many-requests' => authText('auth_error_attempts'),
        'network-request-failed' => authText('auth_error_network'),
        'account-exists-with-different-credential' ||
        'credential-already-in-use' => authText('auth_error_other_provider'),
        'user-disabled' => authText('auth_error_disabled'),
        'operation-not-allowed' => authText('auth_error_email_unavailable'),
        _ => authText('auth_error_generic'),
      };
    }
    return authText('auth_error_generic');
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
        'credential-already-in-use' => authText('auth_error_other_provider'),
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
