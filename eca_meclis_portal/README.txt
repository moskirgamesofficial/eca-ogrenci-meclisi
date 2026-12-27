E.C.A. Elginkan Anadolu Lisesi Okul Öğrenci Meclisi Başkanlığı

Netlify: https://eca-ogrenci-meclisi.netlify.app/
Yayın dizini: eca_meclis_portal

Tek kurulum dosyası: supabase-portal-setup.sql
1. Supabase projenizde SQL Editor > New query açın.
2. Dosyanın TAMAMINI kopyalayıp Run ile çalıştırın. Eski kurulum kodunu kullanmayın.
3. Authentication > URL Configuration:
   Site URL: https://eca-ogrenci-meclisi.netlify.app
   Redirect URLs: https://eca-ogrenci-meclisi.netlify.app/**
4. Sitede kendi hesabınıza kayıt olun ve e-postanızı doğrulayın.
5. SQL Editor'da ayrı sorgu açın:
   update public.profiles p set role='admin'
   from auth.users u where p.id=u.id and lower(u.email)=lower('KENDI_EPOSTAN')
   returning p.full_name,p.role;
   E-posta alanını kendi giriş e-postanızla değiştirin.
6. Sitede çıkış yapıp tekrar giriş yapın; Yönetim Paneli sekmesi görünür.
Komisyon başvuruları kapalıdır. Öneri sistemi açıktır.
Yönetim ve komisyon üyelerini kamuya yayımlamadan önce izin alın.
