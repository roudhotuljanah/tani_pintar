# Tani Pintar 🌱

Aplikasi mobile Smart Farming berbasis Flutter dengan On-Device Machine Learning untuk deteksi penyakit tanaman.

## Fitur
- Deteksi penyakit tanaman via kamera (on-device ML)
- Riwayat deteksi (SQLite)
- Ensiklopedia penyakit
- Rekomendasi penanganan

## Setup
1. `flutter pub get`
2. Tambahkan `plant_disease_model.tflite` ke `assets/models/`
3. `flutter run`

## Struktur
Clean Architecture (app, core, data, domain, presentation).