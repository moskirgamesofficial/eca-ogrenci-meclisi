-- E.C.A. Elginkan Anadolu Lisesi Öğrenci Meclisi
-- Site URL: https://ecaogrencimeclisi.netlify.app
-- Redirect URLs: https://ecaogrencimeclisi.netlify.app/**
-- TAM KURULUM: Supabase SQL Editor > New query > Run.
-- Mevcut hesap ve içerikleri silmez. İşlem hata verirse tamamı geri alınır.
begin;
create extension if not exists pgcrypto;

create table if not exists public.profiles (
 id uuid primary key references auth.users(id) on delete cascade,
 full_name text not null default '',
 class_name text,
 requested_role text not null default 'standart_uye',
 role text not null default 'standart_uye',
 created_at timestamptz not null default now()
);
alter table public.profiles add column if not exists full_name text not null default '';
alter table public.profiles add column if not exists class_name text;
alter table public.profiles add column if not exists requested_role text not null default 'standart_uye';
alter table public.profiles add column if not exists role text not null default 'standart_uye';
alter table public.profiles add column if not exists created_at timestamptz not null default now();

-- Sadece rol sütununa ait eski CHECK kısıtını değiştirir.
do $roles$
declare c record;
begin
 for c in
  select conname from pg_constraint
  where conrelid='public.profiles'::regclass and contype='c'
  and conkey = array[(select attnum from pg_attribute where attrelid='public.profiles'::regclass and attname='role')]::smallint[]
 loop
  execute format('alter table public.profiles drop constraint %I', c.conname);
 end loop;
end;
$roles$;
alter table public.profiles add constraint profiles_role_allowed
 check (role in ('pending','admin','president','vice_president','board_member','commission_chair','sinif_temsilcisi','sinif_baskani','onur_kurulu_uyesi','standart_uye')) not valid;
alter table public.profiles alter column role set default 'standart_uye';

create or replace function public.is_admin()
returns boolean language sql stable security definer set search_path=''
as $admin$ select exists(select 1 from public.profiles where id=auth.uid() and role='admin'); $admin$;
revoke all on function public.is_admin() from public,anon;
grant execute on function public.is_admin() to authenticated;

-- Açık üyelik: Yetkiler kullanıcı tarafından seçilemez, sadece istek belirtilebilir.
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path=''
as $new_user$
begin
 insert into public.profiles(id,full_name,class_name,requested_role,role)
 values(new.id,left(coalesce(new.raw_user_meta_data->>'full_name',''),100),
 nullif(left(coalesce(new.raw_user_meta_data->>'class_name',''),30),''),
 case when new.raw_user_meta_data->>'requested_role' in ('sinif_temsilcisi','sinif_baskani','onur_kurulu_uyesi')
 then new.raw_user_meta_data->>'requested_role' else 'standart_uye' end,'standart_uye')
 on conflict(id) do nothing;
 return new;
end;
$new_user$;
drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users
for each row execute function public.handle_new_user();
-- Daha önce kayıt olan ancak profili oluşturulmayan kullanıcıları tamamla.
insert into public.profiles(id,full_name,class_name,requested_role,role)
select u.id,left(coalesce(u.raw_user_meta_data->>'full_name',''),100),
nullif(left(coalesce(u.raw_user_meta_data->>'class_name',''),30),''),
'standart_uye','standart_uye'
from auth.users u where not exists (select 1 from public.profiles p where p.id=u.id)
on conflict(id) do nothing;
update public.profiles set role='standart_uye' where role='pending' and requested_role='standart_uye';

create table if not exists public.announcements(
 id uuid primary key default gen_random_uuid(), title text not null, content text not null,
 published boolean not null default false, created_at timestamptz not null default now()
);
alter table public.announcements add column if not exists published boolean not null default false;
create table if not exists public.suggestions(
 id uuid primary key default gen_random_uuid(), user_id uuid not null references auth.users(id) on delete cascade,
 title text not null, content text not null, category text, status text not null default 'new',
 created_at timestamptz not null default now()
);
alter table public.suggestions add column if not exists category text;
alter table public.suggestions add column if not exists status text not null default 'new';

create table if not exists public.activities(
 id uuid primary key default gen_random_uuid(), title text not null, description text not null,
 activity_date date, commission text, image_url text, published boolean not null default false,
 created_at timestamptz not null default now()
);
alter table public.activities add column if not exists image_url text;
create table if not exists public.commissions(
 id uuid primary key default gen_random_uuid(), name text not null unique,
 description text not null default '', capacity integer not null default 0,
 created_at timestamptz not null default now()
);
create table if not exists public.commission_members(
 id uuid primary key default gen_random_uuid(), commission_id uuid not null references public.commissions(id) on delete cascade,
 full_name text not null, class_name text, public_visible boolean not null default false,
 created_at timestamptz not null default now()
);
alter table public.commission_members add column if not exists public_visible boolean not null default false;
create table if not exists public.board_members(
 id uuid primary key default gen_random_uuid(), full_name text not null, position text not null,
 class_name text, bio text, photo_url text, sort_order integer not null default 100,
 public_visible boolean not null default false, created_at timestamptz not null default now()
);
alter table public.board_members add column if not exists photo_url text;
alter table public.board_members add column if not exists public_visible boolean not null default false;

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

-- Önceki gevşek erişim kurallarıyla birleştirilmesin: portalın kendi 7 tablosundaki
-- eski politikalar kaldırılır, güvenli politikalar aşağıda yeniden tanımlanır.
do $rules$
declare p record; t text;
begin
 foreach t in array array['profiles','announcements','suggestions','activities','commissions','commission_members','board_members']
 loop
  execute format('alter table public.%I enable row level security',t);
  execute format('revoke all on table public.%I from public, anon, authenticated',t);
 end loop;
 for p in select tablename,policyname from pg_policies where schemaname='public'
  and tablename in ('profiles','announcements','suggestions','activities','commissions','commission_members','board_members')
 loop
  execute format('drop policy %I on public.%I',p.policyname,p.tablename);
 end loop;
end;
$rules$;

-- Normal üye kendi profilini ve önerilerini okuyabilir; rol değiştiremez.
create policy profile_read on public.profiles for select to authenticated
 using(id=auth.uid() or public.is_admin());
create policy profile_admin_update on public.profiles for update to authenticated
 using(public.is_admin()) with check(public.is_admin());
grant select,update on public.profiles to authenticated;

-- Öneri gönderimi korunur; komisyon başvurusu arayüzde ve API'de kapalıdır.
create policy suggestions_insert on public.suggestions for insert to authenticated
 with check(user_id=auth.uid() and status='new'
 and category in ('Etkinlik önerisi','Okul düzeni','Sosyal sorumluluk','Eğitim','Diğer')
 and char_length(trim(title)) between 1 and 120 and char_length(trim(content)) between 1 and 3000);
create policy suggestions_read on public.suggestions for select to authenticated
 using(user_id=auth.uid() or public.is_admin());
create policy suggestions_admin_update on public.suggestions for update to authenticated
 using(public.is_admin()) with check(public.is_admin());
grant select,insert,update on public.suggestions to authenticated;

create policy announcements_public on public.announcements for select to anon,authenticated using(published);
create policy announcements_admin on public.announcements for all to authenticated
 using(public.is_admin()) with check(public.is_admin());
create policy activities_public on public.activities for select to anon,authenticated using(published);
create policy activities_admin on public.activities for all to authenticated
 using(public.is_admin()) with check(public.is_admin());
create policy commissions_public on public.commissions for select to anon,authenticated using(true);
create policy commissions_admin on public.commissions for all to authenticated
 using(public.is_admin()) with check(public.is_admin());
grant select on public.announcements,public.activities,public.commissions to anon,authenticated;
grant insert,update,delete on public.announcements,public.activities,public.commissions to authenticated;

-- Üyelerin özel alanları yalnızca yöneticiye açık. Kamuya yalnızca izinli
-- adlar, görev ve tanıtım verileri aşağıdaki sınırlı fonksiyonlardan döner.
create policy commission_members_admin on public.commission_members for all to authenticated
 using(public.is_admin()) with check(public.is_admin());
create policy board_members_admin on public.board_members for all to authenticated
 using(public.is_admin()) with check(public.is_admin());
grant select,insert,update,delete on public.commission_members,public.board_members to authenticated;

create or replace function public.public_commission_members()
returns table(commission_name text, full_name text)
language sql stable security definer set search_path=''
as $directory$
 select c.name,m.full_name from public.commission_members m
 join public.commissions c on c.id=m.commission_id where m.public_visible order by c.name,m.full_name;
$directory$;
create or replace function public.public_board_members()
returns table(full_name text,position text,bio text,photo_url text)
language sql stable security definer set search_path=''
as $directory$
 select b.full_name,b.position,b.bio,b.photo_url from public.board_members b
 where b.public_visible order by b.sort_order,b.full_name;
$directory$;
revoke all on function public.public_commission_members(),public.public_board_members() from public;
grant execute on function public.public_commission_members(),public.public_board_members() to anon,authenticated;

-- Öğrenci kendi adını ve sınıfını düzenleyebilir; rol alanına dokunulmaz.
create or replace function public.update_my_profile(new_full_name text,new_class_name text)
returns void language plpgsql security definer set search_path=''
as $edit_profile$
begin
 if auth.uid() is null then raise exception 'Giriş gerekli'; end if;
 if char_length(trim(coalesce(new_full_name,''))) not between 1 and 100
 or char_length(trim(coalesce(new_class_name,''))) not between 1 and 30
 then raise exception 'Ad veya sınıf geçersiz'; end if;
 update public.profiles set full_name=trim(new_full_name), class_name=trim(new_class_name)
 where id=auth.uid();
end;
$edit_profile$;
revoke all on function public.update_my_profile(text,text) from public,anon;
grant execute on function public.update_my_profile(text,text) to authenticated;
commit;

-- İlk yönetici hesabı: Bu komut ayrı bir sorguda, kendi kayıt e-postanızla çalıştırılır.
-- update public.profiles p set role='admin'
-- from auth.users u where p.id=u.id and lower(u.email)=lower('KENDI_EPOSTAN')
-- returning p.id, p.full_name, p.role;
