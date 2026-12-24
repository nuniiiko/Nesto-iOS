-- API oturumlarında koşulsuz UPDATE yasaktır; sayaç tek satırını anahtarıyla günceller.
create or replace function private.bump() returns trigger language plpgsql security definer set search_path = '' as $$
begin
  update private.change_counter set version = version + 1 where id;
  return null;
end $$;
