-- E.C.A. Elginkan Anadolu Lisesi - Öğrenci Meclisi Portalı
-- Supabase > SQL Editor bölümünde bir kez çalıştırın.
-- Bu dosya mevcut profiles / announcements / suggestions altyapısını tamamlar.

create extension if not exists pgcrypto;

create or replace function public.is_admin()
returns boolean language sql stable security definer set search_path=public
as $$ select exists(select 1 from public.profiles where id=auth.uid() and role='admin'); $$;
grant execute on function public.is_admin() to authenticated;

-- İçerik tabloları
create table if not exists public.activities(
 id uuid primary key default gen_random_uuid(),
 title text not null,
 description text not null,
 activity_date date,
 commission text,
 image_url text,
 published boolean not null default false,
 created_at timestamptz not null default now()
);
create table if not exists public.commissions(
 id uuid primary key default gen_random_uuid(),
 name text not null unique,
 description text not null default '',
 capacity integer not null default 0,
 created_at timestamptz not null default now()
);
create table if not exists public.commission_members(
 id uuid primary key default gen_random_uuid(),
 commission_id uuid not null references public.commissions(id) on delete cascade,
 full_name text not null,
 class_name text,
 created_at timestamptz not null default now()
);
create table if not exists public.board_members(
 id uuid primary key default gen_random_uuid(),
 full_name text not null,
 position text not null,
 class_name text,
 bio text,
 photo_url text,
 sort_order integer not null default 100,
 created_at timestamptz not null default now()
);

-- Var olan duyuru ve öneri tablolarını tamamla.
alter table public.announcements add column if not exists published boolean not null default false;
alter table public.suggestions add column if not exists category text;
alter table public.suggestions add column if not exists status text not null default 'new';

-- Komisyon kayıtları: var olanlar korunur, eksikler eklenir.
insert into public.commissions(name,description,capacity) values
('Organizasyon ve Etkinlik Komisyonu','Okul içi etkinlikleri, törenleri ve sosyal-kültürel organizasyonları planlar.',7),
('Sosyal Medya ve Dijital Tasarım Komisyonu','Meclis çalışmalarının dijital duyurularını, sosyal medya içeriklerini ve dijital tasarımları hazırlar.',7),
('Pano ve Görsel Tasarım Komisyonu','Okul panoları, bilgilendirici afişler ve okul içi görsel iletişim çalışmalarını yürütür.',8),
('Öğrenci İletişim ve Bildirme Komisyonu','Öğrenci görüş, talep ve bildirimlerini toplar ve meclise aktarır.',6),
('STK ve Sosyal Sorumluluk Komisyonu','Sivil toplum iş birlikleri, dayanışma ve sosyal sorumluluk çalışmalarını geliştirir.',6),
('Seminer ve Konferans Komisyonu','Seminer, söyleşi, konferans ve bilgilendirme etkinlikleri planlar.',6),
('Çevre ve Temizlik Komisyonu','Çevre bilinci, temizlik, geri dönüşüm ve sürdürülebilir okul yaşamı çalışmalarını yürütür.',6),
('Kutlama ve Özel Günler Fikir Komisyonu','Millî, resmî ve özel günler için kutlama fikirleri ve etkinlik konseptleri geliştirir.',6)
on conflict(name) do update set description=excluded.description,capacity=excluded.capacity;

-- RLS etkinleştir.
alter table public.activities enable row level security;
alter table public.commissions enable row level security;
alter table public.commission_members enable row level security;
alter table public.board_members enable row level security;
alter table public.announcements enable row level security;
alter table public.suggestions enable row level security;
alter table public.profiles enable row level security;
-- Kullanılacak kurumsal roller. Eski role CHECK kısıtlaması varsa yenisiyle değiştir.
do $ declare c record; begin
 for c in select conname from pg_constraint
 where conrelid='public.profiles'::regclass and contype='c'
 and pg_get_constraintdef(oid) ilike '%role%'
 loop execute format('alter table public.profiles drop constraint %I',c.conname); end loop;
end $;
alter table public.profiles add constraint profiles_role_allowed
check (role in ('pending','admin','president','vice_president','board_member','commission_chair','sinif_temsilcisi','sinif_baskani','onur_kurulu_uyesi','standart_uye'));


-- Herkes yalnızca yayımlanmış duyuru ve faaliyetleri okuyabilir.
drop policy if exists "Public read published activities" on public.activities;
create policy "Public read published activities" on public.activities for select to anon,authenticated using(published=true);
drop policy if exists "Admins manage activities" on public.activities;
create policy "Admins manage activities" on public.activities for all to authenticated using(public.is_admin()) with check(public.is_admin());

drop policy if exists "Public read commissions" on public.commissions;
create policy "Public read commissions" on public.commissions for select to anon,authenticated using(true);
drop policy if exists "Admins manage commissions" on public.commissions;
create policy "Admins manage commissions" on public.commissions for all to authenticated using(public.is_admin()) with check(public.is_admin());

drop policy if exists "Public read commission members" on public.commission_members;
create policy "Public read commission members" on public.commission_members for select to anon,authenticated using(true);
drop policy if exists "Admins manage commission members" on public.commission_members;
create policy "Admins manage commission members" on public.commission_members for all to authenticated using(public.is_admin()) with check(public.is_admin());

drop policy if exists "Public read board members" on public.board_members;
create policy "Public read board members" on public.board_members for select to anon,authenticated using(true);
drop policy if exists "Admins manage board members" on public.board_members;
create policy "Admins manage board members" on public.board_members for all to authenticated using(public.is_admin()) with check(public.is_admin());

drop policy if exists "Public read published announcements" on public.announcements;
create policy "Public read published announcements" on public.announcements for select to anon,authenticated using(published=true);
drop policy if exists "Admins manage announcements" on public.announcements;
create policy "Admins manage announcements" on public.announcements for all to authenticated using(public.is_admin()) with check(public.is_admin());

-- Öğrenci yalnızca kendi önerisini ekleyebilir ve okuyabilir; yöneticiler tüm önerileri yönetebilir.
drop policy if exists "Students submit own suggestions" on public.suggestions;
create policy "Students submit own suggestions" on public.suggestions for insert to authenticated with check(user_id=auth.uid());
drop policy if exists "Students read own suggestions" on public.suggestions;
create policy "Students read own suggestions" on public.suggestions for select to authenticated using(user_id=auth.uid() or public.is_admin());
drop policy if exists "Admins update suggestions" on public.suggestions;
create policy "Admins update suggestions" on public.suggestions for update to authenticated using(public.is_admin()) with check(public.is_admin());

-- Üyeler kendi profillerini okuyabilir; rol değişikliğini yalnızca yönetici yapabilir.
drop policy if exists "Users read own profile" on public.profiles;
create policy "Users read own profile" on public.profiles for select to authenticated using(id=auth.uid() or public.is_admin());
drop policy if exists "Admins update profiles" on public.profiles;
create policy "Admins update profiles" on public.profiles for update to authenticated using(public.is_admin()) with check(public.is_admin());

grant select on public.activities,public.commissions,public.commission_members,public.board_members,public.announcements to anon,authenticated;
grant select,insert,update on public.suggestions to authenticated;
grant select on public.profiles to authenticated;
grant insert,update,delete on public.activities,public.commissions,public.commission_members,public.board_members,public.announcements to authenticated;

-- ÖNEMLİ: İlk site yöneticisini yalnızca senin hesabın için bir kez tanımla.
-- Önce aşağıdaki satırdaki e-posta adresini kendi kayıt e-postanla değiştirip
-- SQL Editor'da ayrı olarak çalıştır. Bu satırı otomatik çalıştırmayın.
-- update public.profiles p set role='admin'
-- from auth.users u where p.id=u.id and lower(u.email)=lower('KENDI_EPOSTAN');
