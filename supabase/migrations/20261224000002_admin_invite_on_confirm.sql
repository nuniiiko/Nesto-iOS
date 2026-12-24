-- Yönetici daveti e-posta onaylanınca kullanılır (Supabase onayı kayıttan sonra ayrı bir güncellemeyle yazar).
create or replace function private.handle_new_user() returns trigger language plpgsql security definer set search_path = '' as $$
declare m jsonb := coalesce(new.raw_user_meta_data, '{}'::jsonb);
begin
  insert into public.profiles (id, first_name, last_name, email, provider, privacy_version)
  values (new.id,
          left(coalesce(nullif(trim(m ->> 'first_name'), ''), 'Nesto'), 60),
          left(coalesce(nullif(trim(m ->> 'last_name'), ''), 'kullanıcısı'), 60),
          lower(coalesce(new.email, '')),
          case when new.raw_app_meta_data ->> 'provider' = 'apple' then 'apple' else 'password' end,
          left(coalesce(m ->> 'privacy_version', ''), 20));
  return new;
end $$;

create function private.claim_admin_invite() returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if new.email_confirmed_at is not null then
    delete from private.admin_invites where email = lower(new.email);
    if found then update public.profiles set role = 'admin' where id = new.id; end if;
  end if;
  return null;
end $$;
revoke execute on function private.claim_admin_invite() from public, anon, authenticated;
-- Ad sırası önemlidir: profil önce açılır, davet sonra işlenir.
create trigger on_auth_user_created_invite after insert or update of email_confirmed_at on auth.users
  for each row execute function private.claim_admin_invite();
