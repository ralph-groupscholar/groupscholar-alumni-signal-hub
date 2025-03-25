insert into groupscholar_alumni_signal_hub.alumni (full_name, email, program, grad_year, location)
values
  ('Avery Chen', 'avery.chen@groupscholar.example', 'STEM Scholars', 2022, 'Chicago, IL'),
  ('Luis Ramirez', 'luis.ramirez@groupscholar.example', 'Opportunity Fellows', 2021, 'Denver, CO'),
  ('Mei Patel', 'mei.patel@groupscholar.example', 'Future Leaders', 2023, 'Atlanta, GA'),
  ('Nora Williams', 'nora.williams@groupscholar.example', 'Bridge Scholars', 2020, 'Seattle, WA')
on conflict (email) do nothing;

with a as (select id from groupscholar_alumni_signal_hub.alumni where email = 'avery.chen@groupscholar.example')
insert into groupscholar_alumni_signal_hub.updates (alumni_id, update_type, summary, source, occurred_on)
select id, 'employment', 'Joined BlueRiver Labs as a data analyst', 'LinkedIn', '2025-12-15' from a;

with a as (select id from groupscholar_alumni_signal_hub.alumni where email = 'luis.ramirez@groupscholar.example')
insert into groupscholar_alumni_signal_hub.updates (alumni_id, update_type, summary, source, occurred_on)
select id, 'mentorship', 'Started mentoring two Group Scholar cohorts in STEM', 'Program manager', '2026-01-10' from a;

with a as (select id from groupscholar_alumni_signal_hub.alumni where email = 'mei.patel@groupscholar.example')
insert into groupscholar_alumni_signal_hub.updates (alumni_id, update_type, summary, source, occurred_on)
select id, 'milestone', 'Accepted into a masters program in public policy', 'Email update', '2025-11-22' from a;

with a as (select id from groupscholar_alumni_signal_hub.alumni where email = 'nora.williams@groupscholar.example')
insert into groupscholar_alumni_signal_hub.updates (alumni_id, update_type, summary, source, occurred_on)
select id, 'donation', 'Committed a $1,000 annual scholarship contribution', 'Fundraising team', '2026-01-28' from a;

with a as (select id from groupscholar_alumni_signal_hub.alumni where email = 'avery.chen@groupscholar.example')
insert into groupscholar_alumni_signal_hub.outreach_tasks (alumni_id, task_type, due_on, status, notes)
select id, 'Invite to mentor circle', '2026-02-20', 'open', 'Send mentor circle invite + RSVP form' from a;

with a as (select id from groupscholar_alumni_signal_hub.alumni where email = 'luis.ramirez@groupscholar.example')
insert into groupscholar_alumni_signal_hub.outreach_tasks (alumni_id, task_type, due_on, status, notes)
select id, 'Alumni spotlight interview', '2026-02-15', 'open', 'Schedule 30-min spotlight interview' from a;

with a as (select id from groupscholar_alumni_signal_hub.alumni where email = 'nora.williams@groupscholar.example')
insert into groupscholar_alumni_signal_hub.outreach_tasks (alumni_id, task_type, due_on, status, notes)
select id, 'Donor stewardship thank-you', '2026-02-12', 'open', 'Send thank-you note and impact brief' from a;
