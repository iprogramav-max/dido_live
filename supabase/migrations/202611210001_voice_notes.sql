begin;

alter table public.chat_messages
  add column if not exists voice_path text,
  add column if not exists voice_duration_seconds integer;

alter table public.chat_messages
  add constraint chat_messages_voice_duration_check
  check (
    voice_duration_seconds is null
    or (
      voice_duration_seconds >= 1
      and voice_duration_seconds <= 120
    )
  );

alter table public.chat_messages
  add constraint chat_messages_voice_pair_check
  check (
    (voice_path is null and voice_duration_seconds is null)
    or (voice_path is not null and voice_duration_seconds is not null)
  );

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'voice-notes',
  'voice-notes',
  false,
  5242880,
  array['audio/mp4', 'audio/m4a', 'audio/aac']
)
on conflict (id) do update set
  public = false,
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "voice_notes_select_conversation_member" on storage.objects;
create policy "voice_notes_select_conversation_member"
  on storage.objects for select to authenticated
  using (
    bucket_id = 'voice-notes'
    and (
      (storage.foldername(name))[1] in ('general', 'general-v2')
      or public.is_conversation_member((storage.foldername(name))[1])
    )
  );

drop policy if exists "voice_notes_insert_conversation_member" on storage.objects;
create policy "voice_notes_insert_conversation_member"
  on storage.objects for insert to authenticated
  with check (
    bucket_id = 'voice-notes'
    and (storage.foldername(name))[2] = auth.uid()::text
    and (
      (storage.foldername(name))[1] in ('general', 'general-v2')
      or public.is_conversation_member((storage.foldername(name))[1])
    )
  );

drop policy if exists "voice_notes_update_owner" on storage.objects;
create policy "voice_notes_update_owner"
  on storage.objects for update to authenticated
  using (
    bucket_id = 'voice-notes'
    and (storage.foldername(name))[2] = auth.uid()::text
  )
  with check (
    bucket_id = 'voice-notes'
    and (storage.foldername(name))[2] = auth.uid()::text
  );

drop policy if exists "voice_notes_delete_owner" on storage.objects;
create policy "voice_notes_delete_owner"
  on storage.objects for delete to authenticated
  using (
    bucket_id = 'voice-notes'
    and (storage.foldername(name))[2] = auth.uid()::text
  );

drop policy if exists "voice_notes_restrict_select" on storage.objects;
create policy "voice_notes_restrict_select"
  on storage.objects as restrictive for select to public
  using (
    bucket_id <> 'voice-notes'
    or (
      auth.uid() is not null
      and (
        (storage.foldername(name))[1] in ('general', 'general-v2')
        or public.is_conversation_member((storage.foldername(name))[1])
      )
    )
  );

drop policy if exists "voice_notes_restrict_insert" on storage.objects;
create policy "voice_notes_restrict_insert"
  on storage.objects as restrictive for insert to public
  with check (
    bucket_id <> 'voice-notes'
    or (
      auth.uid() is not null
      and (storage.foldername(name))[2] = auth.uid()::text
      and (
        (storage.foldername(name))[1] in ('general', 'general-v2')
        or public.is_conversation_member((storage.foldername(name))[1])
      )
    )
  );

commit;
