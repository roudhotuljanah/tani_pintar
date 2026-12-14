import '../models/disease_model.dart';

/// Sumber data penyakit tunggal dan komprehensif untuk Ensiklopedia & ML Service.
class DiseaseCatalog {
  DiseaseCatalog._();

  static final List<DiseaseModel> all = [
    // PADI - Bercak Daun Bakteri
    DiseaseModel(
      diseaseId: 'd001',
      plantName: 'Padi',
      diseaseName: 'Bercak Daun Bakteri',
      scientificName: 'Xanthomonas oryzae pv. oryzae',
      symptoms: 'Garis-garis basah kebasahan pada tepi daun yang berubah kuning kecokelatan. Daun lama-kelamaan mengering, memutih, dan mati (hawar).',
      cause: 'Infeksi bakteri Xanthomonas oryzae melalui luka atau stomata daun saat kelembapan tinggi.',
      prevention: 'Gunakan benih sehat dan varietas yang lebih toleran, atur jarak tanam, hindari pemupukan nitrogen berlebihan, dan bersihkan gulma serta sisa tanaman sakit.',
      recommendations: [
        RecommendationModel(
          recommendationId: 'r001_org',
          diseaseId: 'd001',
          type: 'organik',
          description: 'Semprotkan pupuk hayati atau ekstrak daun sirih / mimba secara berkala. Atur jarak tanam agar sirkulasi udara baik.',
          severity: 'sedang',
        ),
        RecommendationModel(
          recommendationId: 'r001_kim',
          diseaseId: 'd001',
          type: 'kimiawi',
          description: 'Gunakan bakterisida berbahan aktif Tembaga Hidroksida atau Oksitetrasiklin sesuai dosis anjuran.',
          severity: 'sedang',
        ),
      ],
    ),
    // PADI - Bercak Daun Cokelat
    DiseaseModel(
      diseaseId: 'd002',
      plantName: 'Padi',
      diseaseName: 'Bercak Daun Cokelat',
      scientificName: 'Helminthosporium oryzae',
      symptoms: 'Bercak berbentuk oval / bulat berwarna cokelat tua dengan bagian tengah abu-abu atau kekuningan melingkari bercak.',
      cause: 'Jamur Helminthosporium oryzae yang berkembang pesat pada tanah kurang hara dan kelembapan tinggi.',
      prevention: 'Lakukan pemupukan berimbang (terutama kalium), perbaiki drainase, gunakan benih sehat, dan bersihkan sisa tanaman bergejala setelah panen.',
      recommendations: [
        RecommendationModel(
          recommendationId: 'r002_org',
          diseaseId: 'd002',
          type: 'organik',
          description: 'Pemupukan berimbang dengan penambahan pupuk kalium (K) dan pupuk organik matang.',
          severity: 'sedang',
        ),
        RecommendationModel(
          recommendationId: 'r002_kim',
          diseaseId: 'd002',
          type: 'kimiawi',
          description: 'Aplikasi fungisida sistemik berbahan aktif Mankozeb, Difenokonazol, atau Azoksistrobin.',
          severity: 'tinggi',
        ),
      ],
    ),
    // PADI - Blast Padi
    DiseaseModel(
      diseaseId: 'd003',
      plantName: 'Padi',
      diseaseName: 'Blast Padi',
      scientificName: 'Pyricularia oryzae',
      symptoms: 'Bercak berbentuk belah ketupat dengan ujung runcing, bagian tengah putih/abu-abu dan tepi cokelat tua.',
      cause: 'Infeksi jamur Pyricularia oryzae yang ditularkan lewat angin dan sisa tanaman sakit.',
      prevention: 'Tanam varietas yang lebih tahan, hindari nitrogen berlebihan, tanam serempak dengan jarak yang tidak terlalu rapat, dan bersihkan sisa jerami terinfeksi.',
      recommendations: [
        RecommendationModel(
          recommendationId: 'r003_org',
          diseaseId: 'd003',
          type: 'organik',
          description: 'Musnahkan sisa jerami yang terinfeksi dan kurangi penggunaan pupuk Nitrogen berlebihan.',
          severity: 'tinggi',
        ),
        RecommendationModel(
          recommendationId: 'r003_kim',
          diseaseId: 'd003',
          type: 'kimiawi',
          description: 'Semprot fungisida Tricyclazole atau Isoprothiolane pada fase vegetatif dan generatif.',
          severity: 'tinggi',
        ),
      ],
    ),
    // CABAI - Bercak Daun Cercospora (Mata Katak)
    DiseaseModel(
      diseaseId: 'd004',
      plantName: 'Cabai',
      diseaseName: 'Bercak Daun Cercospora',
      scientificName: 'Cercospora capsici',
      symptoms: 'Bercak bulat kecil berpusat abu-abu/putih dengan pinggiran cokelat tua melingkar (mirip mata katak). Daun menguning lalu rontok.',
      cause: 'Spora jamur Cercospora capsici menyebar melalui percikan air hujan dan angin pada kondisi lembap.',
      prevention: 'Gunakan bibit sehat, jaga sirkulasi udara, hindari menyiram daun, dan bersihkan sisa tanaman bergejala.',
      recommendations: [
        RecommendationModel(
          recommendationId: 'r004_org',
          diseaseId: 'd004',
          type: 'organik',
          description: 'Petik dan bakar daun yang terserang. Gunakan agens hayati Trichoderma sp. pada media tanam.',
          severity: 'sedang',
        ),
        RecommendationModel(
          recommendationId: 'r004_kim',
          diseaseId: 'd004',
          type: 'kimiawi',
          description: 'Penyemprotan fungisida kontak/sistemik bahan aktif Difenokonazol, Propineb, atau Mankozeb.',
          severity: 'sedang',
        ),
      ],
    ),
    // CABAI - Antraknosa (Busuk Buah)
    DiseaseModel(
      diseaseId: 'd005',
      plantName: 'Cabai',
      diseaseName: 'Antraknosa / Busuk Buah',
      scientificName: 'Colletotrichum capsici',
      symptoms: 'Bercak melekuk kehitaman melingkar pada buah cabai, bercak cokelat kehitaman pada daun dan batang.',
      cause:
          'Jamur Colletotrichum capsici yang menyebar cepat saat musim hujan.',
      prevention: 'Pilih benih sehat, gunakan mulsa agar buah tidak menyentuh tanah, panen tepat waktu, buang buah busuk, dan lakukan rotasi tanaman.',
      recommendations: [
        RecommendationModel(
          recommendationId: 'r005_org',
          diseaseId: 'd005',
          type: 'organik',
          description: 'Pangkas bagian tanaman yang terinfeksi dan jaga kebersihan gulma di sekitar bedengan.',
          severity: 'tinggi',
        ),
        RecommendationModel(
          recommendationId: 'r005_kim',
          diseaseId: 'd005',
          type: 'kimiawi',
          description: 'Aplikasi fungisida tembaga hidroksida atau azoksistrobin berselingan.',
          severity: 'tinggi',
        ),
      ],
    ),
  ];

  static DiseaseModel? findByName(String label) {
    final key = label.trim().toLowerCase();
    for (final d in all) {
      if (d.diseaseName.trim().toLowerCase() == key) return d;
    }
    return null;
  }
}
