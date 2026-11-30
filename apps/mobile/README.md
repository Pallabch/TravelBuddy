# Travel Buddy for Android and iOS

A Flutter app for the same account and trips as the website. It signs in through Neon Auth, then reads trips, the itinerary, tickets, shared documents, and expenses from `/api/v1`.

## Run it

Install Flutter, then from this folder:

```bash
flutter pub get
flutter run
```

This Mac does not have Xcode or the Android SDK yet, so a phone or simulator will not start until those are installed. `flutter run -d chrome` opens the same screens in Chrome while you set that up. Sign-in from that preview does not start a session; use Android or iOS for that.

On the sign-in screen, set **Server** to the site you are using.

- A phone on the same Wi-Fi as your computer: `http://YOUR-LAN-IP:3000`
- The Android emulator: `http://10.0.2.2:3000`
- The iOS simulator: `http://localhost:3000`
- The deployed site: `https://travel-buddy-tau-peach.vercel.app` once that deploy includes `/api/v1`

The live site does not serve the mobile API until this web change is deployed.
