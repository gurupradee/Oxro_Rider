# OXRO Delivery Partner

This Flutter project opens the rider setup on first use. After the setup is
completed, the next launch goes from the splash screen to the existing rider
Home. If you reopen the app in the middle of setup, it resumes at the next
uncompleted step. An explicit sign-out asks for the demo OTP again for the
same phone number and retains the completed setup.

## Run on Android

Extract the ZIP and open the folder containing `pubspec.yaml` in VS Code.
With a Flutter SDK and Android toolchain installed, connect an Android device
and run:

```powershell
flutter pub get
flutter run
```

For an APK, run `flutter build apk` or open `BUILD_APK.bat` on Windows.
The APK is written to
`build/app/outputs/flutter-apk/app-release.apk`. The Android Gradle wrapper
is included. The package ID is `com.oxro.partner.demo`, and the release
configuration uses the debug key for local demo installation.

## First launch

1. Enter a 10-digit demo mobile number. Tap **Send OTP** and use **Fill Demo
   OTP (1234)**, then tap **Verify & Continue**.
2. Choose a language. The choice is saved in Profile and applied to Flutter
   system controls. The current app copy is in English.
3. Select a Tamil Nadu district. Android can ask for approximate location to
   suggest a district. Use the district selector whenever a match is unavailable.
4. Enter your name and use the camera or the demo selfie.
5. Choose a delivery vehicle.
6. Try the sample document checks or tap **Skip**. Personal document numbers
   are not needed in this demo.
7. Choose the T-shirt size and a kit plan, then open Home. The one-time plan
   includes a demo confirmation. Kit charges and weekly deductions are simulated.

Home and Profile use the saved rider information. The rider tabs include order
notifications, manual order acceptance, the Namakkal order and maps demo,
delivery verification with the supplied customer UPI QR, custom shifts of
4–15 hours, the Home online timer, Earnings History, and the COD ledger and
deposit demo. Existing local rider activity and booking data are kept when the
new setup screen is introduced.

OTP, document verification, kit payment, and wallet deposits are local demo
flows. Customer UPI on the delivery screen displays the supplied static QR.
Check that payment was credited before confirming receipt in the app.
