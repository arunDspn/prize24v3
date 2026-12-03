import 'package:firebase_core/firebase_core.dart';
import 'package:p24/firebase_options_development.dart';

/// Selects only explicitly configured deployments; never falls back across environments.
FirebaseOptions firebaseOptionsForFlavor(String flavor) {
  if (flavor != 'development') {
    throw StateError('Firebase has not been configured for $flavor.');
  }
  return DefaultFirebaseOptions.currentPlatform;
}

Future<void> initializeDeploymentFirebase(String flavor) async {
  final options = firebaseOptionsForFlavor(flavor);
  if (Firebase.apps.isEmpty) {
    await Firebase.initializeApp(options: options);
  } else if (Firebase.app().options.projectId != options.projectId) {
    throw StateError(
      'Firebase project does not match the selected deployment.',
    );
  }
}
