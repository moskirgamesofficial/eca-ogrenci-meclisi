-- E.C.A. Öğrenci Meclisi: Supabase tamamlayıcı güvenlik kurulumu
-- Supabase SQL Editor'da bir kez çalıştırın.

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, full_name, class_name, requested_role, role)
  values (
    new.id,
    coalesce(new.raw_user_meta_data->>'full_name', ''),
    nullif(new.raw_user_meta_data->>'class_name', ''),
    coalesce(new.raw_user_meta_data->>'requested_role', 'sinif_temsilcisi'),
    'pending'
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
after insert on auth.users
for each row execute procedure public.handle_new_user();

create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.profiles
    where id = auth.uid() and role = 'admin'
  );
$$;

grant execute on function public.is_admin() to authenticated;

alter table public.projects
  add column if not exists published boolean not null default false;

-- Gerekli API izinleri; satır erişimini RLS politikaları sınırlar.
grant select on public.announcements, public.projects to anon, authenticated;
grant select, insert, update on public.profiles to authenticated;
grant select, insert, update, delete on public.tasks, public.suggestions, public.announcements, public.projects to authenticated;
grant usage, select on all sequences in schema public to authenticated;

-- Herkes yalnızca yayınlanmış duyuru/projeleri görebilir.
drop policy if exists "Public can read published announcements" on public.announcements;
create policy "Public can read published announcements"
on public.announcements for select to anon, authenticated
using (published = true);

drop policy if exists "Public can read published projects" on public.projects;
create policy "Public can read published projects"
on public.projects for select to anon, authenticated
using (published = true);

-- Yönetici profilleri görebilir ve rol atayabilir; öğrenci kendi rolünü değiştiremez.
drop policy if exists "Admins can read all profiles" on public.profiles;
create policy "Admins can read all profiles"
on public.profiles for select to authenticated
using (public.is_admin());

drop policy if exists "Admins can update profiles" on public.profiles;
create policy "Admins can update profiles"
on public.profiles for update to authenticated
using (public.is_admin())
with check (public.is_admin());

-- Yönetici içerik ve görevleri yönetebilir.
drop policy if exists "Admins manage announcements" on public.announcements;
create policy "Admins manage announcements"
on public.announcements for all to authenticated
using (public.is_admin())
with check (public.is_admin());

drop policy if exists "Admins manage projects" on public.projects;
create policy "Admins manage projects"
on public.projects for all to authenticated
using (public.is_admin())
with check (public.is_admin());

drop policy if exists "Admins manage tasks" on public.tasks;
create policy "Admins manage tasks"
on public.tasks for all to authenticated
using (public.is_admin())
with check (public.is_admin());

drop policy if exists "Admins read suggestions" on public.suggestions;
create policy "Admins read suggestions"
on public.suggestions for select to authenticated
using (public.is_admin());

drop policy if exists "Admins update suggestions" on public.suggestions;
create policy "Admins update suggestions"
on public.suggestions for update to authenticated
using (public.is_admin())
with check (public.is_admin());

-- İlk yönetici: aşağıdaki komutu, kendi kayıt e-postanı doğru yazarak
-- SQL Editor'da ayrıca çalıştır. E-posta adresini tahmin etmeyin.
-- update public.profiles p set role='admin', requested_role='sinif_temsilcisi'
-- from auth.users u where p.id=u.id and lower(u.email)=lower('SENIN_EPOSTAN');
