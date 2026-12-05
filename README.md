# Pardus Sınıf Yönetimi — Komut Mağazası (Topluluk Deposu)

Bu depo, **Lab Kaptanı (Pardus Sınıf Yönetimi)** uygulaması için öğretmenler tarafından hazırlanan hazır sınıf yönetim araçlarını ve bash betiklerini barındırır.

## 📦 Katalog Dosyası
Okullardaki Lab Kaptanı uygulaması, tüm depoyu klonlamadan doğrudan bu depodaki `katalog.json` dosyasını HTTP GET ile çeker.
URL: `https://raw.githubusercontent.com/mukaddesalat/pardus_yonet_magaza/main/katalog.json`

## 🧰 Hazır Araçlar Listesi (Katalog - 14 Araç)
1. **Tekil Tarayıcı: Sadece Firefox Bırak ve Varsayılan Yap** (`sadece-firefox-yap`)
2. **Çift Tarayıcı: Firefox ve Chromium Bırak, Diğerlerini Temizle** (`firefox-ve-chromium-yap`)
3. **Tekil Tarayıcı: Sadece Chromium Bırak ve Varsayılan Yap** (`sadece-chromium-yap`)
4. **Sistemi ve Tüm Paketleri Güncelle (APT Full Upgrade)** (`tum-paketleri-guncelle`)
5. **Veyon Servisini Kontrol Et ve Başlat** (`veyon-servis-ac`)
6. **Yerel Alan Adı (Hosts) Dağıt** (`hosts-kayit-ekle`)
7. **Kullanıcı ve Ev Dizinini Sil** (`kullanici-ev-dizini-sil`)
8. **Disk ve RAM Sağlık Özeti** (`disk-bellek-raporu`)
9. **Kilitli ve Bozuk Paketleri Onar** (`bozuk-paket-onar`)
10. **Öğrenci Masaüstü ve İndirilenleri Temizle** (`ogrenci-masaustu-temizle`)
11. **Tarayıcı Önbellek ve Açık Oturumları Temizle** (`tarayici-sifirla`)
12. **Ağ ve Ağ Geçidi Bağlantı Testi** (`ag-baglanti-testi`)
13. **Güncellenebilir Paket Sayacı ve Raporu** (`paket-guncelleme-sayaci`)
14. **Pardus 23 Edu Oyunlarını Listele ve Kaldır** (`pardus-oyunlari-kaldir`)

## 🤝 Katkıda Bulunma ve Araç Geliştirme Rehberi
Öğretmenlerin katkı sağlaması için karmaşık dijital imza süreçlerine gerek yoktur:

1. Bu depoyu çatallayın (Fork) veya doğrudan bir dal (branch) açın.
2. `araclar/<arac-id>/` klasörü altına aracınızı ekleyin (`arac.json` ve `betik.sh`).
3. PR göndererek diğer öğretmenlerle paylaşın.

Ayrıntılı geliştirici kılavuzu ve örnek senaryolar için [Lab Kaptanı Komut Mağazası Kılavuzu](https://github.com/mukaddesalat/pardus_yonet/blob/main/belgeler/magaza_kilavuzu.md) dokümanını inceleyebilirsiniz.
