# PyRaksha

<div align="center">

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?style=for-the-badge&logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.x-0175C2?style=for-the-badge&logo=dart&logoColor=white)](https://dart.dev)
[![Python](https://img.shields.io/badge/Python-3.10+-3776AB?style=for-the-badge&logo=python&logoColor=white)](https://www.python.org)
[![FastAPI](https://img.shields.io/badge/FastAPI-0.110+-009688?style=for-the-badge&logo=fastapi&logoColor=white)](https://fastapi.tiangolo.com)
[![Supabase](https://img.shields.io/badge/Supabase-PostgreSQL%20%7C%20Auth%20%7C%20Realtime-3ECF8E?style=for-the-badge&logo=supabase&logoColor=white)](https://supabase.com)
[![Patent](https://img.shields.io/badge/Intellectual%20Property-Indian%20Patent-orange?style=for-the-badge)](#intellectual-property--patent)
[![Download APK](https://img.shields.io/badge/Download-APK%20(Google%20Drive)-34A853?style=for-the-badge&logo=google-drive&logoColor=white)](https://drive.google.com/drive/folders/1-_JNEX_PGNf0onmMPaehsmuyv81yK5Xx?usp=drive_link)

**Advance Women's Safety and Guardian Network App**

*A proactive, calm companion designed to provide seamless protection, emergency dispatch, live tracking, and discreet security for women across India and beyond.*

---

<img src="./pyraksha-screenshots/PyRaksha.jpeg" alt="PyRaksha Homepage" width="850"/>

</div>

---

## Features

### 1. Instant & Shake Emergency SOS
* **One-Touch Emergency Dispatch**: Broadcasts urgent alerts with live GPS coordinates, battery level, and nearest landmark context across multiple channels (SMS, WhatsApp, and emergency lines).
* **Shake-to-Trigger Detection**: Arms the 3-axis accelerometer to detect rapid physical shakes and trigger a 20-second failsafe countdown with an audible warning.
* **Ambient Audio Vault**: Automatically captures high-fidelity ambient audio evidence during distress and uploads it to an encrypted evidence repository.

<div align="center">
  <img src="./pyraksha-screenshots/WhatsApp%20Image%202026-08-21%20at%204.24.25%20PM%20(1).jpeg" alt="Emergency SOS Dashboard" width="420"/>
</div>

---

### 2. Real-Time Guardian Network
* **Live GPS Telemetry**: Enables trusted guardians to track real-time location updates via WebSockets and cloud database streams.
* **Geofencing & Safe Zones**: Set personalized home and commute safe-zone radii with automated arrival and departure notifications.
* **Permission-Controlled Access**: Granular privacy controls ensuring location data is accessible only to approved guardians during active monitoring.

<div align="center">
  <img src="./pyraksha-screenshots/WhatsApp%20Image%202026-08-21%20at%204.24.25%20PM%20(2).jpeg" alt="Guardian Network & Live Tracking" width="420"/>
</div>

---

### 3. Discreet De-escalation & Stealth Tools
* **Functional Stealth Calculator**: Conceals the app behind a fully operational calculator UI with a single tap. Obfuscates recent apps drawer preview; unlocks only via a secret long-press sequence.
* **OS-Native Fake Call Simulator**: Configurable incoming call simulator with custom caller names, phone numbers, and delay timers (3s to 15m) to de-escalate uncomfortable situations.
* **Digital Shield**: Cyber safety protocols, anti-stalking checklists, and fast reporting workflows for digital harassment.

<div align="center">
  <img src="./pyraksha-screenshots/WhatsApp%20Image%202026-08-21%20at%204.24.26%20PM.jpeg" alt="Discreet Safety & Stealth Tools" width="420"/>
</div>

---

### 4. Safe Havens Directory & Whisper Network
* **Interactive Safety Map**: Discover nearby verified safe havens including 24/7 police stations, women's shelters, hospitals, and pharmacies.
* **Crowdsourced Whisper Network**: Community-driven safety ledger allowing users to view and drop anonymous safety pins (e.g., poor lighting, isolated transit points, safe zones).

<div align="center">
  <img src="./pyraksha-screenshots/WhatsApp%20Image%202026-08-21%20at%204.24.25%20PM.jpeg" alt="Safe Havens & Community Map" width="420"/>
</div>

---

### 5. Transit Vault & Trip Guard
* **OCR License Plate Scanner**: Uses on-device machine learning (Google ML Kit) to scan and extract vehicle registration numbers for auto-rickshaws and cabs.
* **Silent Transit Ledger**: Logs commute details, drivers, and route estimates securely with timed check-ins.
* **Black Box Incident Vault**: Local encrypted storage for telemetry, audio clips, and safety snapshots.

---

### 6. Legal Navigator & Bureaucracy Flowcharts
* **Step-by-Step Legal Rights**: Clear, plain-language guides for filing Zero FIRs, reporting cyber harassment, domestic violence recourse, and IPC/BNS provisions.
* **Sanctuary Directory**: Direct helplines and contacts for legal aid attorneys, trauma counselors, and emergency hotlines (112, 181, 1091).

<div align="center">
  <img src="./pyraksha-screenshots/WhatsApp%20Image%202026-08-21%20at%204.24.26%20PM%20(1).jpeg" alt="Legal Navigator & Rights Flowchart" width="420"/>
</div>

---

### 7. Multilingual Support & Calm UI Architecture
* **Regional Language Localization**: Fully localized experience across English, Hindi (हिंदी), and Gujarati (ગુજરાતી).
* **Soft Neumorphic Aesthetic**: Designed with gentle pastel tones (`#FDF4F7`), high-contrast typography (Urbanist), and zero anxiety triggers.
* **Theme Customization**: Includes Soft Blush, Dark Blue, and AMOLED Dark modes.

<div align="center">
  <img src="./pyraksha-screenshots/hindi_mode.jpeg" alt="Hindi Mode" width="270"/>
  &nbsp;&nbsp;
  <img src="./pyraksha-screenshots/Gujarati_mode.jpeg" alt="Gujarati Mode" width="270"/>
  &nbsp;&nbsp;
  <img src="./pyraksha-screenshots/scrolled%20menu.jpeg" alt="Quick Actions Menu" width="270"/>
</div>

---

### 8. Frictionless Onboarding & Safety Dossier
* **Flexible Authentication**: Phone OTP, Email/Password, and Google OAuth sign-in.
* **Encrypted Safety Dossier**: Biometric authentication (`local_auth`) and 4-digit PIN protection for medical records, blood group, allergies, and responder notes.

<div align="center">
  <img src="./pyraksha-screenshots/login.jpeg" alt="Login Screen" width="270"/>
  &nbsp;&nbsp;
  <img src="./pyraksha-screenshots/signup1.jpeg" alt="Registration Step 1" width="270"/>
  &nbsp;&nbsp;
  <img src="./pyraksha-screenshots/signup2.jpeg" alt="Safety Dossier Setup" width="270"/>
</div>

---

## Tech Stack

| Layer | Technologies / Libraries |
|---|---|
| **Mobile Frontend** | Flutter 3.x, Dart 3.x |
| **Backend & Cloud (BaaS)** | Supabase (PostgreSQL 15+, PostGIS Geospatial, Realtime WebSockets, Row Level Security, Auth, Storage) |
| **Microservices Backend** | Python 3.10+, FastAPI, Uvicorn, Pydantic v2, HTTPX, NumPy |
| **Location & Geolocation** | `geolocator`, `flutter_map`, `latlong2`, OpenStreetMap |
| **Sensors & Hardware** | `sensors_plus` (Accelerometer), `battery_plus`, `local_auth` (Biometrics), `record`, `audioplayers` |
| **Background & Notifications** | `flutter_background_service`, `flutter_local_notifications`, `background_sms` |
| **Machine Learning & OCR** | Google ML Kit (`google_mlkit_text_recognition`) |
| **Typography & Styling** | Google Fonts (`Urbanist`), Flutter SVG, Custom Neumorphic Theme System |

---

## Download & APK Installation (Android)

Get the latest build of PyRaksha for Android directly via Google Drive:

<div align="center">

[![Download APK Button](https://img.shields.io/badge/📥%20Download%20Latest%20APK-Google%20Drive-2E7D32?style=for-the-badge&logo=android&logoColor=white)](https://drive.google.com/drive/folders/1-_JNEX_PGNf0onmMPaehsmuyv81yK5Xx?usp=drive_link)

</div>

### Google Play Protect Installation Guide

Because PyRaksha is distributed directly as an APK and accesses security-critical background hardware (continuous background GPS, direct emergency SMS dispatch, accelerometer shake listening, and microphone audio capture), **Google Play Protect** may prompt a standard sideload warning. 

Follow these steps to safely complete installation:

1. **Download APK**: Download the latest `.apk` file from the [Google Drive Folder](https://drive.google.com/drive/folders/1-_JNEX_PGNf0onmMPaehsmuyv81yK5Xx?usp=drive_link).
2. **Open & Trigger Install**: Open the downloaded package and tap **Install** (enable "Install from Unknown Sources" in your browser/file manager settings if prompted).
3. **Expand Play Protect Details**: When the Play Protect prompt appears (*"Blocked by Play Protect"* / *"Unrecognised app"*), tap **"More details"** (or the down arrow).
4. **Bypass & Complete**: Tap **"Install anyway"** to finish installing the application.
5. **Launch & Authorize**: Open PyRaksha, register/sign in, and grant required permissions (Location, SMS, Microphone) for proactive guardian protection.

<div align="center">
  <img src="./pyraksha-screenshots/playprotect/WhatsApp%20Image%202026-08-18%20at%209.27.56%20PM.jpeg" alt="Step 1 - Package Installer" width="180"/>
  &nbsp;
  <img src="./pyraksha-screenshots/playprotect/WhatsApp%20Image%202026-08-18%20at%209.28.03%20PM.jpeg" alt="Step 2 - Play Protect Warning" width="180"/>
  &nbsp;
  <img src="./pyraksha-screenshots/playprotect/WhatsApp%20Image%202026-08-18%20at%209.28.10%20PM.jpeg" alt="Step 3 - More Details" width="180"/>
  &nbsp;
  <img src="./pyraksha-screenshots/playprotect/WhatsApp%20Image%202026-08-18%20at%209.28.22%20PM.jpeg" alt="Step 4 - Install Anyway" width="180"/>
  &nbsp;
  <img src="./pyraksha-screenshots/playprotect/WhatsApp%20Image%202026-08-18%20at%209.28.27%20PM.jpeg" alt="Step 5 - Installation Complete" width="180"/>
</div>

---

## Getting Started

### Prerequisites

Ensure the following tools and environments are installed on your workstation:

* **Flutter SDK**: `>= 3.2.0 < 4.0.0` ([Install Flutter](https://docs.flutter.dev/get-started/install))
* **Dart SDK**: `>= 3.2.0`
* **Python**: `>= 3.10` ([Install Python](https://www.python.org/downloads/))
* **Android Studio / VS Code**: Configured with Flutter and Dart extensions
* **Android SDK**: API Level 21+ (Physical Android device recommended for GPS, SMS, and sensor features)
* **Supabase Account**: A Supabase project with PostgreSQL, Auth, and Storage buckets enabled

---

### Installation

#### 1. Clone the Repository
```bash
git clone https://github.com/yourusername/pyraksha.git
cd pyraksha
```

#### 2. Configure the Flutter Mobile App
```bash
cd pyraksha_app

# Install Flutter dependencies
flutter pub get

# Verify environment setup
flutter doctor
```

#### 3. (Optional) Set Up the Python Microservices Backend
```bash
cd ../pyraksha_backend

# Create and activate a virtual environment
python -m venv .venv

# On Windows:
.venv\Scripts\activate
# On macOS/Linux:
# source .venv/bin/activate

# Install required dependencies
pip install -r requirements.txt
```

#### 4. Database Setup (Supabase)
1. Navigate to your **Supabase Dashboard** -> **SQL Editor**.
2. Run the migration scripts located in `supabase/migrations/` (or apply `supabase_schema.sql`) to initialize tables, PostGIS extensions, and RLS policies for:
   * `profiles`
   * `emergency_contacts`
   * `guardian_relationships`
   * `sos_incidents`
   * `sos_location_pings`
   * `whisper_pins`
   * `evidence_records`
3. Create a private storage bucket named `evidence-vault` with authenticated write policies.

---

## Usage

### Running the Mobile Application

Connect your physical Android device or launch an emulator, then execute:

```bash
cd pyraksha_app

# Run in debug mode
flutter run

# Run with custom backend / Supabase definitions
flutter run --dart-define=SUPABASE_URL=https://YOUR_PROJECT_ID.supabase.co --dart-define=SUPABASE_ANON_KEY=YOUR_ANON_KEY

# Build production Android APK
flutter build apk --release
```

### Running the Python Backend

```bash
cd pyraksha_backend

# Launch the FastAPI server with hot-reload
uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```
Interactive API documentation will be available at `http://localhost:8000/docs`.

### Running Tests

```bash
# Run Flutter unit and widget tests
cd pyraksha_app
flutter test

# Run Backend test suite
cd ../pyraksha_backend
pytest
```

---

## Configuration

### 1. Mobile App Configuration (`.dart-defines` or Config Files)
Configure your Supabase credentials in `lib/core/config/supabase_config.dart` or via `--dart-define`:

```dart
const String supabaseUrl = 'https://YOUR_PROJECT_ID.supabase.co';
const String supabaseAnonKey = 'YOUR_SUPABASE_ANON_KEY';
```

### 2. Backend Environment Variables (`pyraksha_backend/.env`)
Create a `.env` file inside `pyraksha_backend/`:

```env
SUPABASE_URL=https://YOUR_PROJECT_ID.supabase.co
SUPABASE_KEY=YOUR_SUPABASE_SERVICE_ROLE_KEY
API_V1_STR=/api/v1
PROJECT_NAME=PyRaksha_Backend
CORS_ORIGINS=["*"]
```

### 3. Android Permissions
The application requires the following permissions declared in `android/app/src/main/AndroidManifest.xml`:
* `ACCESS_FINE_LOCATION` & `ACCESS_COARSE_LOCATION` (GPS Tracking)
* `ACCESS_BACKGROUND_LOCATION` (Trip Guard & Live SOS)
* `SEND_SMS` (Emergency SMS dispatch)
* `CALL_PHONE` (Direct emergency dialer)
* `RECORD_AUDIO` (Evidence vault capture)
* `CAMERA` (Transit OCR scanner)
* `USE_BIOMETRIC` / `USE_FINGERPRINT` (Safety dossier protection)

---

## Contributing

Contributions are welcome! To contribute to PyRaksha:

1. **Fork** the repository.
2. **Create a Feature Branch**:
   ```bash
   git checkout -b feature/AmazingFeature
   ```
3. **Commit your changes**:
   ```bash
   git commit -m "feat: add AmazingFeature to PyRaksha"
   ```
4. **Push to the branch**:
   ```bash
   git push origin feature/AmazingFeature
   ```
5. **Open a Pull Request** describing your changes and testing procedures.

Please adhere to standard Flutter/Dart linting rules (`flutter_lints`) and ensure all test cases pass before submitting pull requests.

---

## Intellectual Property & Patent

PyRaksha and its core proprietary safety architectures, emergency dispatch algorithms, and guardian communication protocols are **Patented in India (Indian Patent)**. All rights reserved. 

Unauthorized reproduction, distribution, reverse engineering, or commercial use without explicit prior written authorization is strictly prohibited.

---

<div align="center">
  <sub>Built with care for safety, autonomy, and peace of mind.</sub>
</div>
