-- حساب اللاعبين (Supabase مشروع mazad). ينطبق مرة وحدة
create table public.saves (
  uid uuid primary key references auth.users(id) on delete cascade,
  data jsonb not null default '{}'::jsonb,
  device text not null default '',
  seen_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint saves_size check (octet_length(data::text) < 400000),
  constraint saves_device check (length(device) <= 64)
);
-- RLS: كل واحد يشوف صفه بس. login_relay للخادم فقط. الدوال save_get و save_put و account_delete
