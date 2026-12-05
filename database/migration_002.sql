-- ============================================================================
-- COMMUNITY LIBRARY — DATABASE MIGRATION 002 (RESERVATIONS)
-- Part 2 of the assignment.
--
-- Adds book reservations with lifecycle tracking, duplicate-active prevention,
-- and Row Level Security aligned with database/migration.sql.
-- ============================================================================


-- ----------------------------------------------------------------------------
-- 1. RESERVATIONS
--    Tracks member reservations for books that are currently unavailable.
--    `notified_at` records notification state only (no delivery integration).
-- ----------------------------------------------------------------------------

create table reservations (
  id          uuid primary key default gen_random_uuid(),
  member_id   uuid not null references members(id) on delete cascade,
  book_id     uuid not null references books(id)   on delete cascade,
  reserved_at timestamptz not null default now(),
  status      text not null default 'pending',
  notified_at timestamptz,

  constraint reservations_status_check
    check (status in ('pending', 'notified', 'fulfilled', 'cancelled'))
);


-- ----------------------------------------------------------------------------
-- 2. INDEXES
--    - Partial unique index prevents a member from holding more than one
--      active ('pending' or 'notified') reservation for the same book, while
--      allowing re-reservation once previous ones are fulfilled or cancelled.
--    - Member index supports full reservation history and RLS-filtered queries
--      across all statuses (not covered by the partial index).
--    - Book queue index supports FIFO lookup of pending reservations when a
--      book is returned.
-- ----------------------------------------------------------------------------

create unique index idx_reservations_active_member_book
  on reservations (member_id, book_id)
  where status in ('pending', 'notified');

create index idx_reservations_member
  on reservations (member_id);

create index idx_reservations_book_queue
  on reservations (book_id, status, reserved_at);


-- ----------------------------------------------------------------------------
-- 3. ROW LEVEL SECURITY
--
--    Reservations are private to the member who placed them.
--    Authenticated members can view and create only their own reservations.
--    No public read policy; no member UPDATE or DELETE policies.
-- ----------------------------------------------------------------------------

alter table reservations enable row level security;

-- Reservations: readable only by the authenticated member who created them.
create policy reservations_select_own on reservations
  for select
  to authenticated
  using (auth.uid() = member_id);

-- Reservations: insertable only by the authenticated member for themselves.
create policy reservations_insert_own on reservations
  for insert
  to authenticated
  with check (auth.uid() = member_id);


-- ----------------------------------------------------------------------------
-- 4. VERIFICATION
--    All six lines must read PASS.
-- ----------------------------------------------------------------------------

do $$
declare v_ok boolean;
begin
  -- 1. Reservations table exists
  select count(*) = 1 into v_ok
    from information_schema.tables
   where table_schema = 'public'
     and table_name = 'reservations';
  raise notice '[1/6] reservations table exists ............ %', case when v_ok then 'PASS' else 'FAIL' end;

  -- 2. All required columns exist
  select count(*) = 6 into v_ok
    from information_schema.columns
   where table_schema = 'public'
     and table_name = 'reservations'
     and column_name in ('id', 'member_id', 'book_id', 'reserved_at', 'status', 'notified_at');
  raise notice '[2/6] all six columns exist ................ %', case when v_ok then 'PASS' else 'FAIL' end;

  -- 3. Status CHECK constraint exists
  select exists (
    select 1
      from pg_constraint c
      join pg_class t on t.oid = c.conrelid
      join pg_namespace n on n.oid = t.relnamespace
     where n.nspname = 'public'
       and t.relname = 'reservations'
       and c.contype = 'c'
       and pg_get_constraintdef(c.oid) like '%status%'
       and pg_get_constraintdef(c.oid) like '%pending%'
       and pg_get_constraintdef(c.oid) like '%notified%'
       and pg_get_constraintdef(c.oid) like '%fulfilled%'
       and pg_get_constraintdef(c.oid) like '%cancelled%'
  ) into v_ok;
  raise notice '[3/6] status CHECK constraint exists ....... %', case when v_ok then 'PASS' else 'FAIL' end;

  -- 4. Partial unique index exists with the correct predicate
  select exists (
    select 1
      from pg_index i
      join pg_class idx on idx.oid = i.indexrelid
      join pg_class tbl on tbl.oid = i.indrelid
      join pg_namespace n on n.oid = tbl.relnamespace
     where n.nspname = 'public'
       and tbl.relname = 'reservations'
       and i.indisunique = true
       and i.indpred is not null
       and pg_get_indexdef(i.indexrelid) like '%(member_id, book_id)%'
       and pg_get_expr(i.indpred, i.indrelid) like '%pending%'
       and pg_get_expr(i.indpred, i.indrelid) like '%notified%'
  ) into v_ok;
  raise notice '[4/6] partial unique index exists .......... %', case when v_ok then 'PASS' else 'FAIL' end;

  -- 5. RLS is enabled on reservations
  select relrowsecurity into v_ok
    from pg_class t
    join pg_namespace n on n.oid = t.relnamespace
   where n.nspname = 'public'
     and t.relname = 'reservations';
  raise notice '[5/6] RLS enabled on reservations .......... %', case when coalesce(v_ok, false) then 'PASS' else 'FAIL' end;

  -- 6. Expected SELECT and INSERT policies exist (and no extra UPDATE/DELETE)
  select (
    select count(*)
      from pg_policies
     where schemaname = 'public'
       and tablename = 'reservations'
       and cmd in ('SELECT', 'INSERT')
  ) = 2 and (
    select count(*)
      from pg_policies
     where schemaname = 'public'
       and tablename = 'reservations'
       and cmd not in ('SELECT', 'INSERT')
  ) = 0 into v_ok;
  raise notice '[6/6] SELECT & INSERT RLS policies exist ... %', case when v_ok then 'PASS' else 'FAIL' end;
end$$;

-- END MIGRATION 002
