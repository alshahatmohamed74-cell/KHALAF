-- KHALAF COMPANY
create table if not exists members (email text primary key);
create table if not exists customers (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  phone text not null default '',
  created_at timestamptz not null default now()
);
create table if not exists entries (
  id uuid primary key default gen_random_uuid(),
  customer_id uuid not null references customers(id),
  type text not null check (type in ('sale','pay','open')),
  item text, qty numeric, price numeric, note text,
  amount bigint not null check (amount >= 0),  -- بالقرش
  date date not null,
  deleted boolean not null default false,
  created_at timestamptz not null default now()
);
alter table members enable row level security;
alter table customers enable row level security;
alter table entries enable row level security;

create or replace function is_member() returns boolean
language sql security definer set search_path = public stable as
$$ select exists (select 1 from members where lower(email) = lower(auth.jwt() ->> 'email')) $$;

drop policy if exists team on customers;
drop policy if exists team on entries;
create policy team on customers for all to authenticated using (is_member()) with check (is_member());
create policy team on entries for all to authenticated using (is_member()) with check (is_member());
grant select, insert, update on customers, entries to authenticated;

-- غير الإيميلات دي لإيميلك وإيميل الشخص اللي هيشتغل معاك
insert into members (email) values ('you@example.com'), ('employee@example.com')
on conflict do nothing;

alter table entries add column if not exists method text check (method in ('cash','vodafone','instapay','bank'));

alter table customers add column if not exists deleted boolean not null default false;
alter table customers drop constraint if exists customers_name_key;
create unique index if not exists customers_name_active on customers(name) where not deleted;

-- كود العميل (من 1001) ورقم الفاتورة المسلسل: اتطبقوا على Supabase في migration باسم customer_codes_and_invoice_numbers

-- الموردين والمشتريات والوحدة ورقم الإيصال: اتطبقوا على Supabase في migration باسم suppliers_stock_units_receipt_numbers

-- الأصناف وسندات الصرف: اتطبقوا على Supabase في migration باسم items_and_supplier_payments

-- سجل تعديل الفواتير: اتطبق على Supabase في migration باسم invoice_edit_history
