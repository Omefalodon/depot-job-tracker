-- User guides (PDF) behind the login: private bucket "guides" holding two fixed files,
-- user-guide-el.pdf and user-guide-en.pdf, opened by the app's Help button through a signed link.
-- They are not in the public repo because their screenshots show real jobs (clients, containers, prices).
-- Read: price roles only (office, admin), like prices and attachments, so a depot-only login never sees prices.
-- Upload / replace / delete: admin only (in the app: ⋯ › Upload the Greek / English user guide).
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('guides', 'guides', false, 26214400, array['application/pdf']);

create policy "guides: price roles read" on storage.objects for select to authenticated
  using (bucket_id = 'guides' and (select private.sees_prices()));
create policy "guides: admin upload" on storage.objects for insert to authenticated
  with check (bucket_id = 'guides' and name in ('user-guide-el.pdf', 'user-guide-en.pdf') and (select private.is_admin()));
-- Replacing a file (upsert) needs UPDATE as well as INSERT and SELECT.
create policy "guides: admin replace" on storage.objects for update to authenticated
  using (bucket_id = 'guides' and (select private.is_admin()))
  with check (bucket_id = 'guides' and name in ('user-guide-el.pdf', 'user-guide-en.pdf') and (select private.is_admin()));
create policy "guides: admin delete" on storage.objects for delete to authenticated
  using (bucket_id = 'guides' and (select private.is_admin()));
