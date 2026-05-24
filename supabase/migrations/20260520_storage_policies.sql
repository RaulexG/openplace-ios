drop policy if exists "avatars_select_public" on storage.objects;
drop policy if exists "avatars_insert_own" on storage.objects;
drop policy if exists "avatars_update_own" on storage.objects;
drop policy if exists "avatars_delete_own" on storage.objects;

create policy "avatars_select_public"
on storage.objects
for select
to public
using (bucket_id = 'avatares');

create policy "avatars_insert_own"
on storage.objects
for insert
to authenticated
with check (
    bucket_id = 'avatares'
    and (storage.foldername(storage.objects.name))[1] = auth.uid()::text
);

create policy "avatars_update_own"
on storage.objects
for update
to authenticated
using (
    bucket_id = 'avatares'
    and (storage.foldername(storage.objects.name))[1] = auth.uid()::text
)
with check (
    bucket_id = 'avatares'
    and (storage.foldername(storage.objects.name))[1] = auth.uid()::text
);

create policy "avatars_delete_own"
on storage.objects
for delete
to authenticated
using (
    bucket_id = 'avatares'
    and (storage.foldername(storage.objects.name))[1] = auth.uid()::text
);

drop policy if exists "business_images_select_public" on storage.objects;
drop policy if exists "business_images_insert_owner" on storage.objects;
drop policy if exists "business_images_update_owner" on storage.objects;
drop policy if exists "business_images_delete_owner" on storage.objects;

create policy "business_images_select_public"
on storage.objects
for select
to public
using (bucket_id = 'negocios');

create policy "business_images_insert_owner"
on storage.objects
for insert
to authenticated
with check (
    bucket_id = 'negocios'
    and exists (
        select 1
        from public.businesses b
        where b.id::text = (storage.foldername(storage.objects.name))[1]
          and b.owner_id::text = auth.uid()::text
    )
);

create policy "business_images_update_owner"
on storage.objects
for update
to authenticated
using (
    bucket_id = 'negocios'
    and exists (
        select 1
        from public.businesses b
        where b.id::text = (storage.foldername(storage.objects.name))[1]
          and b.owner_id::text = auth.uid()::text
    )
)
with check (
    bucket_id = 'negocios'
    and exists (
        select 1
        from public.businesses b
        where b.id::text = (storage.foldername(storage.objects.name))[1]
          and b.owner_id::text = auth.uid()::text
    )
);

create policy "business_images_delete_owner"
on storage.objects
for delete
to authenticated
using (
    bucket_id = 'negocios'
    and exists (
        select 1
        from public.businesses b
        where b.id::text = (storage.foldername(storage.objects.name))[1]
          and b.owner_id::text = auth.uid()::text
    )
);
