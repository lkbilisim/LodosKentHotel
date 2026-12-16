# LodosKent Hotel — 0.1.0

Android için 3D otel işletme prototipi. Godot 4.4.1, GL Compatibility, GDScript.
Mobil joystick veya PC'de WASD/yön tuşları ile hareket edilir. Resepsiyonda bekleyerek müşteri alınır; müşteri ayrılınca oda temizlenir. Mavi alanda yeni oda, mor alanda personel satın alınır. Oyun ilerlemesi yerelde kaydedilir.

## Derleme
GitHub Actions Android iş akışı, resmi Godot Linux editörünü ve Android export şablonlarını indirir. APK arm64-v8a ve debug anahtarıyla imzalanır. Test APK'sı Actions artifact'ı ve mümkünse GitHub Releases olarak yayımlanır. Üretim sürümü için ayrı güvenli yayın anahtarı gerekir.

## Görseller
İlk sürümde özgün prosedürel low-poly karakterler ve sahne mobilyaları bulunur. Derleme sırasında Kenney Furniture Kit (CC0, https://kenney.nl/assets/furniture-kit) içinden uygun GLB yatak modeli alınabiliyorsa kullanılır; bulunamazsa yerleşik yatak modeli kullanılır. Bu bir prototiptir; gelişmiş animasyon, fiziksel nakit toplama, gerçek çarpışma/navigasyon, sesler, ek işletme ve sunucu entegrasyonu henüz tamamlanmamıştır. Telefon üzerindeki performans ve oynanabilirlik ayrıca doğrulanmalıdır.
