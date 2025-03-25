create schema if not exists groupscholar_alumni_signal_hub;

create table if not exists groupscholar_alumni_signal_hub.alumni (
  id serial primary key,
  full_name text not null,
  email text not null unique,
  program text not null,
  grad_year integer not null,
  location text not null,
  created_at timestamptz not null default now()
);

create table if not exists groupscholar_alumni_signal_hub.updates (
  id serial primary key,
  alumni_id integer not null references groupscholar_alumni_signal_hub.alumni(id) on delete cascade,
  update_type text not null,
  summary text not null,
  source text not null,
  occurred_on date not null,
  created_at timestamptz not null default now()
);

create table if not exists groupscholar_alumni_signal_hub.outreach_tasks (
  id serial primary key,
  alumni_id integer not null references groupscholar_alumni_signal_hub.alumni(id) on delete cascade,
  task_type text not null,
  due_on date not null,
  status text not null default 'open',
  notes text not null,
  created_at timestamptz not null default now()
);

create index if not exists alumni_updates_occurred_on_idx
  on groupscholar_alumni_signal_hub.updates (occurred_on desc);

create index if not exists alumni_updates_type_idx
  on groupscholar_alumni_signal_hub.updates (update_type);

create index if not exists outreach_tasks_status_idx
  on groupscholar_alumni_signal_hub.outreach_tasks (status);

create or replace view groupscholar_alumni_signal_hub.weekly_update_rollup as
select
  date_trunc('week', occurred_on)::date as week_start,
  update_type,
  count(*) as update_count
from groupscholar_alumni_signal_hub.updates
group by week_start, update_type
order by week_start desc, update_type;
