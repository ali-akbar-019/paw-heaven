# Firebase setup (free Spark plan)
1. console.firebase.google.com: create a project.
2. Authentication > Sign-in method: enable Email/Password.
3. Firestore Database: create it, then paste firestore.rules into the Rules tab and Publish.
4. In the project terminal:
   flutter pub add firebase_core firebase_auth cloud_firestore
   dart pub global activate flutterfire_cli
   flutterfire configure      (creates lib/firebase_options.dart; needs the Firebase CLI and `firebase login`)
5. flutter run. Create the staff account in the app.
6. Make it staff: in Firestore add collection `staff`, document ID = that user's UID (Authentication tab), any field.

Updating from the earlier stage: paste firestore.rules into the Rules tab again and Publish.
