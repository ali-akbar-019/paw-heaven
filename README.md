# PawHaven setup (Windows)
Need: Flutter (recent stable), Android Studio with an emulator, Node.js.
1. Unzip to a simple path, e.g. C:\projects\pawhaven.
2. console.firebase.google.com: create a project. Enable Authentication > Email/Password.
3. Create a Firestore database, paste firestore.rules into its Rules tab, Publish.
4. Terminal: npm install -g firebase-tools   then   firebase login
5. In the project folder run: setup.bat   (pick your Firebase project when asked)
6. Open the folder in Android Studio and run: flutter run
7. Staff account: sign up in the app, then in Firestore add collection `staff`, document ID = your user UID.
Staff screens PIN: 2468. Tests: flutter test
