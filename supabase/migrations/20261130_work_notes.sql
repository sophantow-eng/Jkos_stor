-- โน๊ตงาน (ช่วยจำ): แยกตามส่วนงาน (แพ็ค/เติม) และบริษัท — ทุกคนในทีมเห็นโน๊ตเดียวกัน
create table if not exists public.work_notes (
  id uuid primary key default gen_random_uuid(),
  section text not null check (section in ('pack','refill')),
  company text not null default '' check (company in ('','jkos','karmart')),
  title text not null check (length(btrim(title)) between 1 and 120),
  rules jsonb not null default '[]'::jsonb check (jsonb_typeof(rules) = 'array'),
  body text not null default '' check (length(body) <= 4000),
  created_by text not null default lower(coalesce(auth.jwt() ->> 'email', '')),
  updated_by text not null default lower(coalesce(auth.jwt() ->> 'email', '')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists work_notes_scope_idx on public.work_notes (section, company, title);

alter table public.work_notes enable row level security;

create policy wn_select on public.work_notes for select to authenticated
  using ((select my_perm('active')));
create policy wn_insert on public.work_notes for insert to authenticated
  with check ((select my_perm('active')) and created_by = lower(coalesce((select auth.jwt()) ->> 'email','')));
create policy wn_update on public.work_notes for update to authenticated
  using ((select my_perm('active')))
  with check ((select my_perm('active')));
create policy wn_delete on public.work_notes for delete to authenticated
  using ((select is_wms_admin()) or created_by = lower(coalesce((select auth.jwt()) ->> 'email','')));

create or replace function public.work_notes_touch() returns trigger
language plpgsql set search_path = public as $$
begin
  new.updated_at := now();
  new.updated_by := lower(coalesce(auth.jwt() ->> 'email', new.updated_by));
  new.created_by := old.created_by;
  new.created_at := old.created_at;
  return new;
end $$;
drop trigger if exists work_notes_touch on public.work_notes;
create trigger work_notes_touch before update on public.work_notes
  for each row execute function public.work_notes_touch();

grant select, insert, update, delete on public.work_notes to authenticated;
