Letakkan model TFLite di folder ini dengan nama persis:

    plant_disease_model.tflite

- Input  : [1, H, W, 3] float32 (normalisasi default 0..1, atur di lib/core/services/ml_service.dart)
- Output : [1, N]; N dan urutan kelas harus sama dengan assets/labels/disease_labels.txt

Tanpa file ini, aplikasi berjalan di MODE DEMO (hasil simulasi) dan hasilnya diberi tanda di layar Hasil.
