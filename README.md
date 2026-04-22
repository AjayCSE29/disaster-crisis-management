# Disaster Crisis Management System 🚑 🌍

An AI-powered emergency response and disaster management platform designed for real-time reporting, analysis, and visualization. Built with **Flutter**, **FastAPI**, and **Google Gemini AI**, this system enables citizens to report incidents and authorities to manage them with data-driven precision.

---

## 🌟 Key Features

### 🧠 AI-Powered Analysis
- **Automatic Severity Assessment**: Uses Google Gemini AI to analyze report descriptions and classify incidents as Low, Medium, or High priority.
* **Elaborated Briefs**: Generates professional summaries of incident reports automatically.
* **Intelligent Automation**: Automatically enables picture upload features for high-priority incidents or missing person reports.

### 🗺️ Interactive Maps
- **Severity Visualization**: Real-time map markers color-coded by incident severity (Red: High, Orange: Medium, Green: Low).
* **Collision Prevention**: Intelligent jitter logic ensures that overlapping incidents in the same area remain individually visible.
* **Precision Pinning**: Map pins are calibrated to point accurately to incident coordinates.

### 📸 Advanced Image Management
- **Universal Compatibility**: Automatically converts HEIC (iPhone) images to JPEG during upload for perfect cross-platform rendering.
* **Premium Gallery**: Horizontal scrollable thumbnails with a blurred background aesthetics.
* **Full-Screen Viewer**: Immersive image viewer with swipe support, navigation controls, and zoom.
* **Admin Controls**: Toggle picture uploads per report and automated cleanup of storage on disable.

### 🔐 Secure Admin Dashboard
- **Incognito Login**: Hidden admin access via a secure credential check.
* **Report Management**: Full CRUD operations for reports and media.
* **Real-time Sync**: Direct integration with Firebase Firestore for instantaneous updates.

---

## 🛠️ Tech Stack

- **Frontend**: Flutter (3.x) for Web & Mobile
- **Backend API**: FastAPI (Python 3.9+)
- **AI Engine**: Google Gemini (Pro/Flash)
- **Database**: Firebase Firestore
- **CORS/Storage**: Firebase Storage with custom security rules
- **Maps**: Flutter Map (Leaflet/OpenStreetMap)

---

## 🚀 Getting Started

### 1. Prerequisites
- [Flutter SDK](https://docs.flutter.dev/get-started/install)
- [Python 3.9+](https://www.python.org/downloads/)
- Firebase Project with Firestore and Storage enabled.

### 2. Backend Setup
1. Navigate to the `backend/` directory.
2. Create a `.env` file based on `.env.example`:
   ```bash
   cp .env.example .env
   ```
3. Add your **GOOGLE_API_KEY** (Gemini) to the `.env` file.
4. Install dependencies and run:
   ```bash
   pip install -r requirements.txt
   python main.py
   ```

### 3. Frontend Setup
1. Navigate to `frontend/app/`.
2. **Secure Configuration**: The project uses a `lib/config.dart` file (ignored by Git) for secrets.
   - Create `lib/config.dart` and define your keys:
   ```dart
   class AppConfig {
     static const String firebaseWebApiKey = 'YOUR_KEY';
     static const String firebaseAndroidApiKey = 'YOUR_KEY';
     static const String googleMapsApiKey = 'YOUR_KEY';
     static const String adminPassword = 'YOUR_PASSWORD';
   }
   ```
3. **Google Maps**: In `web/index.html`, replace `YOUR_GOOGLE_MAPS_API_KEY` with your actual key.
4. Run the app:
   ```bash
   flutter pub get
   flutter run -d chrome
   ```

---

## 📂 Project Structure

```text
.
├── backend/                # FastAPI server & AI logic
│   ├── main.py             # Main entry point
│   └── .env                # Secrets (ignored)
├── frontend/app/           # Flutter application
│   ├── lib/
│   │   ├── services/       # Image, Location, and Firebase services
│   │   ├── admin_dashboard.dart
│   │   ├── report_form.dart
│   │   └── config.dart     # Secret configuration (ignored)
│   └── web/                # Web manifest and HTML
└── README.md               # You are here
```

---

## 🛡️ Security
This repository is configured to prevent API key leaks:
- `lib/config.dart` is added to `.gitignore`.
- Backend `.env` is added to `.gitignore`.
- All hardcoded credentials have been abstracted into configuration classes.

---

## 📄 License
This project is licensed under the MIT License - see the LICENSE file for details.
