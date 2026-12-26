E.C.A. Elginkan Anadolu Lisesi - Okul Öğrenci Meclisi Portalı

Site dosyaları:
- index.html: Türkçe sayfalar ve portal arayüzü
- styles.css: Lacivert, beyaz ve altın sarısı kurumsal tasarım
- app.js: Supabase üyelik, giriş, şifre sıfırlama, öneriler ve yönetim işlemleri
- supabase-portal-setup.sql: Yeni tablolar ve güvenlik/RLS politikaları
- assets/: Okul ve öğrenci meclisi logoları

Netlify yayın klasörü eca_meclis_portal olarak ayarlanmıştır (kök dizindeki netlify.toml).

Gerçek üyelik ve yönetim işlemlerini kullanmak için supabase-portal-setup.sql dosyasını Supabase SQL Editor'da bir kez çalıştırın. Ardından Supabase Authentication > URL Configuration bölümüne Netlify adresini ekleyin. İlk yönetici hesabı, SQL dosyasının sonundaki açıklamalı sorguyla atanır.

Şifreler Supabase Auth tarafından korunur; site yöneticileri şifreleri görüntüleyemez. Yeni hesaplar ilk olarak yönetici onayına bekler.
