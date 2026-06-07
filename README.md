<div align="center">
  <img src="lib/logo.jpeg" alt="Lexlonnn Logo" width="150" height="150" style="border-radius: 20px;">
  
  # Lexlonnn: Personal Command Center

  **A secure, offline-first personal workspace, project, and task management app.**
  
  [![Flutter Version](https://img.shields.io/badge/Flutter-v3.12.1-blue.svg)](https://flutter.dev)
  [![License](https://img.shields.io/badge/license-MIT-green.svg)](LICENSE)
  [![Release](https://img.shields.io/badge/release-v1.0.0-orange.svg)]()
</div>

<br/>

Lexlonnn is a beautifully designed, privacy-focused productivity tool built with Flutter. It serves as your personal command center, helping you organize your life into workspaces, track projects, hit deadlines, and safely store sensitive information inside a biometric-protected vault.

---

## ✨ Features

* 📁 **Workspaces**: Group your projects by context (Work, Personal, Side-Hustles).
* 🔒 **Secure Workspaces**: A dedicated vault for sensitive projects, protected by system Fingerprint/Biometrics and a fallback PIN.
* 🎯 **Project Management**: Track active and completed projects with visual progress indicators.
* ✅ **Tasks & Deadlines**: Stay on top of your responsibilities with integrated to-do lists and deadline tracking.
* 📝 **Notes**: Built-in rich-text notes attached directly to your projects.
* 📥 **Quick Capture Inbox**: Instantly jot down ideas and thoughts without interrupting your workflow.
* 🌙 **Modern UI**: A premium, sleek dark-mode native interface with micro-animations.
* 💾 **100% Offline & Private**: All data is stored locally on your device using an embedded SQLite database (Drift).
* 📦 **Encrypted Backups**: Export and import your entire vault and settings as a portable JSON file, protected by biometric authentication.

---

## 📸 Screenshots

*(Add your screenshots here!)*

| Workspaces | Secure Vault | Project Details |
| :---: | :---: | :---: |
| <img src="" width="250"> | <img src="" width="250"> | <img src="" width="250"> |

---

## 🛠️ Technology Stack

* **Framework**: [Flutter](https://flutter.dev/) (Dart)
* **State Management**: [Riverpod](https://riverpod.dev/) (`flutter_riverpod`)
* **Local Database**: [Drift](https://drift.simonbinder.eu/) (SQLite)
* **Authentication**: `local_auth` (Biometrics / Fingerprint)
* **Backups**: JSON serialization + `file_picker`

---

## 🚀 Getting Started

### Prerequisites
- [Flutter SDK](https://docs.flutter.dev/get-started/install) (^3.12.1)
- Android Studio / Xcode (for emulation and building)

### Installation

1. **Clone the repository:**
   ```bash
   git clone https://github.com/yourusername/lexlonnn.git
   cd lexlonnn
   ```

2. **Install dependencies:**
   ```bash
   flutter pub get
   ```

3. **Generate database files:**
   *(Drift uses code generation for the database layer)*
   ```bash
   dart run build_runner build --delete-conflicting-outputs
   ```

4. **Run the app:**
   ```bash
   flutter run
   ```

---

## 🔒 Security Notes

- **Biometrics:** The app leverages your device's native hardware security module (Fingerprint/FaceID) to guard secure workspaces and backup exports. 
- **PIN Fallback:** If biometrics fail or are unavailable, a hashed PIN is used as a fallback. 
- **Offline First:** Your data never touches a cloud server unless you explicitly export your backup and upload it yourself.

---

## 🤝 Contributing

Contributions, issues, and feature requests are welcome! Feel free to check the [issues page](https://github.com/yourusername/lexlonnn/issues).

1. Fork the Project
2. Create your Feature Branch (`git checkout -b feature/AmazingFeature`)
3. Commit your Changes (`git commit -m 'Add some AmazingFeature'`)
4. Push to the Branch (`git push origin feature/AmazingFeature`)
5. Open a Pull Request

---

## 📄 License

Distributed under the MIT License. See `LICENSE` for more information.

---

<div align="center">
  <i>Built with ❤️ using Flutter</i>
</div>
