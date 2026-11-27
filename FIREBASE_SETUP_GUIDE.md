# 🔥 Firebase Setup Guide for MandalMate

This guide provides a beginner-friendly walkthrough to set up **Firebase** for **MandalMate**.

---

## 🎯 What Does Firebase Do in MandalMate?

1. **Firebase Phone Authentication**:
   - Sends real SMS OTP to users anywhere in India or abroad.
   - Automatically detects and verifies SMS without the user typing anything (Swiggy / Zomato style auto-verification).
2. **Firebase Cloud Messaging (FCM)**:
   - Delivers instant push notifications to members when:
     - Admin changes the meeting date.
     - Admin schedules a 2X double contribution month.
     - Cash payment is confirmed or a loan is disbursed.

---

## 📋 Step 1: Create a Free Project in Firebase Console

1. Go to the [Firebase Console](https://console.firebase.google.com/) and sign in with your Google account.
2. Click **"Add project"** (or **"Create a project"**).
3. Project Name: Enter **`MandalMate`**.
4. Google Analytics: You can leave it enabled or disabled, then click **Create project**.

---

## 🤖 Step 2: Add Your Android App

1. On your Firebase project dashboard, click the **Android** icon (`</>`).
2. **Android package name**: Enter:
   ```
   com.example.mandal_mate
   ```
3. **App nickname**: `MandalMate Android`
4. Click **Register app**.
5. **Download `google-services.json`**:
   - Click the blue button to download `google-services.json`.
   - Copy this file into your Flutter project at:
     ```
     mandal-mate/android/app/google-services.json
     ```
6. **Add the Google Services Gradle Plugin**:
   - In `android/settings.gradle.kts`, ensure the plugin is listed:
     ```kotlin
     plugins {
         id("dev.flutter.flutter-gradle-plugin") version "1.0.0" apply false
         id("com.android.application") version "8.7.0" apply false
         id("org.jetbrains.kotlin.android") version "2.1.0" apply false
         id("com.google.gms.google-services") version "4.4.2" apply false
     }
     ```
   - In `android/app/build.gradle.kts`, add to the `plugins` block:
     ```kotlin
     plugins {
         id("com.android.application")
         id("dev.flutter.flutter-gradle-plugin")
         id("com.google.gms.google-services") // <-- Add this line
     }
     ```

---

## 🍏 Step 3: Add Your iOS App (Optional / If Targeting iPhone)

1. On the Firebase project dashboard, click **Add app** -> **iOS**.
2. **Apple bundle ID**: Enter:
   ```
   com.example.mandalMate
   ```
3. Click **Register app**.
4. Download **`GoogleService-Info.plist`**.
5. Copy this file into:
   ```
   mandal-mate/ios/Runner/GoogleService-Info.plist
   ```

---

## 📞 Step 4: Enable Phone Authentication in Firebase

1. In the Firebase Console left menu, click **Build** -> **Authentication**.
2. Click **Get started**.
3. Under the **Sign-in method** tab, click **Phone**.
4. Toggle the switch to **Enable**.
5. *(Highly Recommended for Testing)* **Add Phone numbers for testing (without SMS costs!)**:
   - Expand **Phone numbers for testing**.
   - Add:
     - Phone: `+91 98765 43210`, Test verification code: `123456`
     - Phone: `+91 98222 11111`, Test verification code: `123456`
   - Click **Save**.
   Now you can log in during development without consuming any SMS balance!

---

## 🔑 Step 5: Add Android SHA-1 Fingerprint (For Real SMS Auto-Detection)

To enable automatic SMS reading without manual code entry:
1. Open terminal in the project directory:
   ```bash
   cd /Users/squareinfosoft/StudioProjects/MandalMate_Starter/mandal-mate/android
   ./gradlew signingReport
   ```
2. Look for `SHA1: XX:XX:XX:...` under `Variant: debugUnitTest`.
3. In Firebase Console:
   - Go to **Project Settings** (gear icon next to Project Overview).
   - Scroll down to **Your apps** -> **MandalMate Android**.
   - Click **Add fingerprint**.
   - Paste the `SHA-1` value and click **Save**.

---

## 🔔 Step 6: Enable Cloud Messaging (FCM) for Notifications

1. In the Firebase Console left menu, go to **Engage** (or **Build**) -> **Cloud Messaging**.
2. Notifications are automatically enabled when you add `google-services.json`.
3. Whenever an Admin changes a date or double amount, you can send notifications using the Firebase Admin SDK or Console.

---

## 🚀 Step 7: Initialize Firebase in Flutter (`lib/main.dart`)

When you place `google-services.json` in `android/app/`, update `lib/main.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'app.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Firebase when google-services.json is present
  try {
    await Firebase.initializeApp();
    print('Firebase initialized successfully!');
  } catch (e) {
    print('Firebase not yet configured: $e');
  }

  runApp(const ProviderScope(child: MandalMateApp()));
}
```

---

## Summary Checklist

- [ ] Firebase project created (`MandalMate`).
- [ ] Android app added (`com.example.mandal_mate`) and `google-services.json` placed in `android/app/`.
- [ ] Phone Authentication enabled with test phone numbers (`+91 98765 43210` / `123456`).
- [ ] SHA-1 fingerprint added for automatic SMS retrieval.
- [ ] Backend server running locally via `python3 backend/server.py` or deployed to Render.
