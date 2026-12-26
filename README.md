# E.C.A. Elginkan Anadolu Lisesi - Okul Öğrenci Meclisi

Kurumsal okul meclisi sitesi. Netlify üzerinde statik olarak yayımlanır; üyelik ve güvenli veri işlemleri Supabase ile yürütülür.

## Netlify
- Netlify yapılandırması kökteki `netlify.toml` dosyasındadır.
- Yayın klasörü: `eca_meclis_portal`
- Derleme komutu gerekmez.
- GitHub `main` dalına gönderilen değişiklikler Netlify tarafından otomatik yayımlanır (site GitHub'a bağlıysa).

## Supabase kurulumu
1. Supabase projesinde SQL Editor'ü açın.
2. `eca_meclis_portal/supabase-portal-setup.sql` dosyasının tamamını çalıştırın.
3. Authentication > URL Configuration bölümünde Site URL olarak `https://eca-ogrenci-meclisi.netlify.app` adresini belirleyin.
4. Redirect URLs listesine `https://eca-ogrenci-meclisi.netlify.app/**` adresini ekleyin.
5. İlk yönetici hesabı için SQL dosyasının sonundaki açıklamalı UPDATE sorgusunu kendi kayıt e-posta adresinizle düzenleyip ayrı olarak çalıştırın.

## Güvenlik notları
- Tarayıcıda yalnızca Supabase publishable/anon anahtarı kullanılmalıdır.
- `service_role` veya secret key asla HTML/JavaScript içine konulmamalıdır.
- Öğrenci önerileri RLS ile korunur; öğrenciler yalnızca kendi önerilerini görür, yöneticiler tüm önerileri yönetir.
- Yeni kayıtlar ilk aşamada `pending` rolüyle açılır; yönetici onayından sonra yetkileri verilir.
- Şifreler Supabase Auth tarafından yönetilir; site yöneticileri şifreleri görüntüleyemez.

## Dosyalar
- `eca_meclis_portal/index.html`: Sayfa yapısı
- `eca_meclis_portal/styles.css`: Tasarım ve mobil uyumluluk
- `eca_meclis_portal/app.js`: Menü, üyelik, portal ve Supabase işlemleri
- `eca_meclis_portal/supabase-portal-setup.sql`: Veri tabloları ve RLS politikaları
- `eca_meclis_portal/assets/`: Okul ve meclis logoları
