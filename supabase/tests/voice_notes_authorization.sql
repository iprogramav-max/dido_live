begin;

create extension if not exists pgtap with schema extensions;

insert into auth.users (
  id,
  aud,
  role,
  email,
  encrypted_password,
  email_confirmed_at,
  raw_app_meta_data,
  raw_user_meta_data
)
values
  (
    'e1e00000-0000-4000-8000-000000000001',
    'authenticated',
    'authenticated',
    'voice-one@example.invalid',
    crypt('temporary-test-password', gen_salt('bf')),
    now(),
    '{"provider":"email","providers":["email"]}',
    '{"display_name":"Voice one"}'
  ),
  (
    'e1e00000-0000-4000-8000-000000000002',
    'authenticated',
    'authenticated',
    'voice-two@example.invalid',
    crypt('temporary-test-password', gen_salt('bf')),
    now(),
    '{"provider":"email","providers":["email"]}',
    '{"display_name":"Voice two"}'
  ),
  (
    'e1e00000-0000-4000-8000-000000000003',
    'authenticated',
    'authenticated',
    'voice-three@example.invalid',
    crypt('temporary-test-password', gen_salt('bf')),
    now(),
    '{"provider":"email","providers":["email"]}',
    '{"display_name":"Voice three"}'
  );

insert into public.profiles (id, display_name)
values
  ('e1e00000-0000-4000-8000-000000000001', 'Voice one'),
  ('e1e00000-0000-4000-8000-000000000002', 'Voice two'),
  ('e1e00000-0000-4000-8000-000000000003', 'Voice three');

select extensions.plan(5);

set local role authenticated;
select set_config(
  'request.jwt.claim.sub',
  'e1e00000-0000-4000-8000-000000000001',
  true
);
select set_config('request.jwt.claim.role', 'authenticated', true);

select set_config(
  'test.voice_conversation',
  public.open_direct_conversation(
    'e1e00000-0000-4000-8000-000000000002'
  ),
  true
);

insert into public.chat_messages (
  conversation_id,
  sender_id,
  body,
  voice_path,
  voice_duration_seconds
)
values (
  current_setting('test.voice_conversation'),
  auth.uid(),
  'Nota de voz',
  format(
    '%s/%s/test-voice.m4a',
    current_setting('test.voice_conversation'),
    auth.uid()
  ),
  8
);

select set_config(
  'request.jwt.claim.sub',
  'e1e00000-0000-4000-8000-000000000002',
  true
);
select set_config('request.jwt.claim.role', 'authenticated', true);

select extensions.is(
  (
    select count(*)::integer
    from public.chat_messages
    where conversation_id = current_setting('test.voice_conversation')
      and voice_path is not null
  ),
  1,
  'the second private participant can read voice-note metadata'
);

select set_config(
  'request.jwt.claim.sub',
  'e1e00000-0000-4000-8000-000000000003',
  true
);
select set_config('request.jwt.claim.role', 'authenticated', true);

select extensions.is(
  (
    select count(*)::integer
    from public.chat_messages
    where conversation_id = current_setting('test.voice_conversation')
      and voice_path is not null
  ),
  0,
  'a third account cannot read voice-note metadata'
);

select extensions.is(
  (
    select count(*)::integer
    from pg_policies
    where schemaname = 'storage'
      and tablename = 'objects'
      and policyname like 'voice_notes_%'
  ),
  6,
  'private voice storage has select, insert, update, delete and restrictive policies'
);

select extensions.is(
  (
    select public.is_conversation_member(
      current_setting('test.voice_conversation')
    )
  ),
  false,
  'the third account is not a private-conversation member'
);

select extensions.throws_ok(
  format(
    'insert into storage.objects (bucket_id, name, owner, metadata) values (%L, %L, auth.uid(), %L)',
    'voice-notes',
    format('%s/%s/unauthorized.m4a', current_setting('test.voice_conversation'), auth.uid()),
    '{"mimetype":"audio/mp4"}'
  ),
  '42501',
  'new row violates row-level security policy for table "objects"',
  'the third account cannot upload into a private conversation'
);

reset role;
select * from extensions.finish();
rollback;
