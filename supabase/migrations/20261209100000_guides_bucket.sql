-- User guide PDFs for the Tutorial button, in the private bucket "guides".
-- Read: price roles only (office, admin), because the screenshots show real jobs and prices.
-- Upload / replace / delete: admin only, from the Supabase dashboard or the storage API.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('guides', 'guides', false, 26214400, array['application/pdf'])
on conflict (id) do nothing;

create policy "guides: price roles read" on storage.objects for select to authenticated
  using (bucket_id = 'guides' and (select private.sees_prices()));
create policy "guides: admin upload" on storage.objects for insert to authenticated
  with check (bucket_id = 'guides' and (select private.is_admin()));
create policy "guides: admin replace" on storage.objects for update to authenticated
  using (bucket_id = 'guides' and (select private.is_admin()))
  with check (bucket_id = 'guides' and (select private.is_admin()));
create policy "guides: admin delete" on storage.objects for delete to authenticated
  using (bucket_id = 'guides' and (select private.is_admin()));
