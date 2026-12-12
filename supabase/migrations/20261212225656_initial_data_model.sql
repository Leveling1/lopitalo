-- Modèle serveur Lopitalo : 42 tables. Les six tables locales sont exclues.

-- updated_at contient un HLC opaque : ne jamais le remplacer par now().

-- Pas de droits applicatifs avant le service de synchronisation et ses contrôles.

create schema if not exists private;

revoke all on schema private from public, anon, authenticated;

create table public.permissions (
  id uuid primary key,
  created_at timestamptz not null default now(),
  created_by uuid,
  updated_at text not null,
  updated_by uuid,
  device_id uuid,
  deleted_at timestamptz,
  code text not null,
  module text not null,
  label text not null
);

alter table public.permissions enable row level security;

revoke all on public.permissions from public, anon, authenticated;

create table public.establishment_templates (
  id uuid primary key,
  created_at timestamptz not null default now(),
  created_by uuid,
  updated_at text not null,
  updated_by uuid,
  device_id uuid,
  deleted_at timestamptz,
  code text not null,
  name text not null,
  version integer not null check (version >= 0),
  content_json jsonb not null
);

alter table public.establishment_templates enable row level security;

revoke all on public.establishment_templates from public, anon, authenticated;

create table public.establishments (
  id uuid primary key,
  establishment_id uuid not null,
  created_at timestamptz not null default now(),
  created_by uuid,
  updated_at text not null,
  updated_by uuid,
  device_id uuid,
  deleted_at timestamptz,
  code text not null,
  name text not null,
  type text,
  country text,
  city text,
  address text,
  timezone text,
  locale text,
  logo_path text,
  template_id uuid,
  status text,
  owner_account_id uuid,
  unique (establishment_id, id)
);

alter table public.establishments enable row level security;

revoke all on public.establishments from public, anon, authenticated;

create policy establishment_guard on public.establishments as restrictive for all to authenticated
using (establishment_id::text = (select auth.jwt()->>'establishment_id'))
with check (establishment_id::text = (select auth.jwt()->>'establishment_id'));

create index on public.establishments (establishment_id, updated_at);

create table public.establishment_settings (
  id uuid primary key,
  establishment_id uuid not null,
  created_at timestamptz not null default now(),
  created_by uuid,
  updated_at text not null,
  updated_by uuid,
  device_id uuid,
  deleted_at timestamptz,
  key text not null,
  value_json jsonb not null,
  unique (establishment_id, id)
);

alter table public.establishment_settings enable row level security;

revoke all on public.establishment_settings from public, anon, authenticated;

create policy establishment_guard on public.establishment_settings as restrictive for all to authenticated
using (establishment_id::text = (select auth.jwt()->>'establishment_id'))
with check (establishment_id::text = (select auth.jwt()->>'establishment_id'));

create index on public.establishment_settings (establishment_id, updated_at);

create table public.establishment_modules (
  id uuid primary key,
  establishment_id uuid not null,
  created_at timestamptz not null default now(),
  created_by uuid,
  updated_at text not null,
  updated_by uuid,
  device_id uuid,
  deleted_at timestamptz,
  module_code text not null,
  enabled boolean not null,
  settings_json jsonb,
  unique (establishment_id, id)
);

alter table public.establishment_modules enable row level security;

revoke all on public.establishment_modules from public, anon, authenticated;

create policy establishment_guard on public.establishment_modules as restrictive for all to authenticated
using (establishment_id::text = (select auth.jwt()->>'establishment_id'))
with check (establishment_id::text = (select auth.jwt()->>'establishment_id'));

create index on public.establishment_modules (establishment_id, updated_at);

create table public.units (
  id uuid primary key,
  establishment_id uuid not null,
  created_at timestamptz not null default now(),
  created_by uuid,
  updated_at text not null,
  updated_by uuid,
  device_id uuid,
  deleted_at timestamptz,
  parent_id uuid,
  kind text not null,
  name text not null,
  short_name text,
  sort_order integer check (sort_order >= 0),
  archived_at timestamptz,
  unique (establishment_id, id)
);

alter table public.units enable row level security;

revoke all on public.units from public, anon, authenticated;

create policy establishment_guard on public.units as restrictive for all to authenticated
using (establishment_id::text = (select auth.jwt()->>'establishment_id'))
with check (establishment_id::text = (select auth.jwt()->>'establishment_id'));

create index on public.units (establishment_id, updated_at);

create table public.rooms (
  id uuid primary key,
  establishment_id uuid not null,
  created_at timestamptz not null default now(),
  created_by uuid,
  updated_at text not null,
  updated_by uuid,
  device_id uuid,
  deleted_at timestamptz,
  unit_id uuid not null,
  name text not null,
  prefix text,
  sort_order integer check (sort_order >= 0),
  archived_at timestamptz,
  unique (establishment_id, id)
);

alter table public.rooms enable row level security;

revoke all on public.rooms from public, anon, authenticated;

create policy establishment_guard on public.rooms as restrictive for all to authenticated
using (establishment_id::text = (select auth.jwt()->>'establishment_id'))
with check (establishment_id::text = (select auth.jwt()->>'establishment_id'));

create index on public.rooms (establishment_id, updated_at);

create table public.beds (
  id uuid primary key,
  establishment_id uuid not null,
  created_at timestamptz not null default now(),
  created_by uuid,
  updated_at text not null,
  updated_by uuid,
  device_id uuid,
  deleted_at timestamptz,
  room_id uuid not null,
  label text not null,
  status text,
  sort_order integer check (sort_order >= 0),
  archived_at timestamptz,
  unique (establishment_id, id)
);

alter table public.beds enable row level security;

revoke all on public.beds from public, anon, authenticated;

create policy establishment_guard on public.beds as restrictive for all to authenticated
using (establishment_id::text = (select auth.jwt()->>'establishment_id'))
with check (establishment_id::text = (select auth.jwt()->>'establishment_id'));

create index on public.beds (establishment_id, updated_at);

create table public.accounts (
  id uuid primary key,
  establishment_id uuid not null,
  created_at timestamptz not null default now(),
  created_by uuid,
  updated_at text not null,
  updated_by uuid,
  device_id uuid,
  deleted_at timestamptz,
  username text not null,
  last_name text not null,
  middle_name text,
  first_name text,
  job_title text,
  contact_phone text,
  email text,
  auth_provider_id text,
  is_owner boolean not null,
  password_hash text,
  activation_code_hash text,
  activation_expires_at timestamptz,
  activation_attempts integer check (activation_attempts >= 0),
  status text not null,
  activated_at timestamptz,
  disabled_at timestamptz,
  unique (establishment_id, id)
);

alter table public.accounts enable row level security;

revoke all on public.accounts from public, anon, authenticated;

create policy establishment_guard on public.accounts as restrictive for all to authenticated
using (establishment_id::text = (select auth.jwt()->>'establishment_id'))
with check (establishment_id::text = (select auth.jwt()->>'establishment_id'));

create index on public.accounts (establishment_id, updated_at);

create table public.roles (
  id uuid primary key,
  establishment_id uuid not null,
  created_at timestamptz not null default now(),
  created_by uuid,
  updated_at text not null,
  updated_by uuid,
  device_id uuid,
  deleted_at timestamptz,
  name text not null,
  description text,
  scope text not null,
  is_system boolean,
  sort_order integer check (sort_order >= 0),
  unique (establishment_id, id)
);

alter table public.roles enable row level security;

revoke all on public.roles from public, anon, authenticated;

create policy establishment_guard on public.roles as restrictive for all to authenticated
using (establishment_id::text = (select auth.jwt()->>'establishment_id'))
with check (establishment_id::text = (select auth.jwt()->>'establishment_id'));

create index on public.roles (establishment_id, updated_at);

create table public.role_permissions (
  id uuid primary key,
  establishment_id uuid not null,
  created_at timestamptz not null default now(),
  created_by uuid,
  updated_at text not null,
  updated_by uuid,
  device_id uuid,
  deleted_at timestamptz,
  role_id uuid not null,
  permission_code text not null,
  unique (establishment_id, id)
);

alter table public.role_permissions enable row level security;

revoke all on public.role_permissions from public, anon, authenticated;

create policy establishment_guard on public.role_permissions as restrictive for all to authenticated
using (establishment_id::text = (select auth.jwt()->>'establishment_id'))
with check (establishment_id::text = (select auth.jwt()->>'establishment_id'));

create index on public.role_permissions (establishment_id, updated_at);

create table public.account_roles (
  id uuid primary key,
  establishment_id uuid not null,
  created_at timestamptz not null default now(),
  created_by uuid,
  updated_at text not null,
  updated_by uuid,
  device_id uuid,
  deleted_at timestamptz,
  account_id uuid not null,
  role_id uuid not null,
  unique (establishment_id, id)
);

alter table public.account_roles enable row level security;

revoke all on public.account_roles from public, anon, authenticated;

create policy establishment_guard on public.account_roles as restrictive for all to authenticated
using (establishment_id::text = (select auth.jwt()->>'establishment_id'))
with check (establishment_id::text = (select auth.jwt()->>'establishment_id'));

create index on public.account_roles (establishment_id, updated_at);

create table public.account_units (
  id uuid primary key,
  establishment_id uuid not null,
  created_at timestamptz not null default now(),
  created_by uuid,
  updated_at text not null,
  updated_by uuid,
  device_id uuid,
  deleted_at timestamptz,
  account_id uuid not null,
  unit_id uuid not null,
  unique (establishment_id, id)
);

alter table public.account_units enable row level security;

revoke all on public.account_units from public, anon, authenticated;

create policy establishment_guard on public.account_units as restrictive for all to authenticated
using (establishment_id::text = (select auth.jwt()->>'establishment_id'))
with check (establishment_id::text = (select auth.jwt()->>'establishment_id'));

create index on public.account_units (establishment_id, updated_at);

create table public.devices (
  id uuid primary key,
  establishment_id uuid not null,
  created_at timestamptz not null default now(),
  created_by uuid,
  updated_at text not null,
  updated_by uuid,
  device_id uuid,
  deleted_at timestamptz,
  account_id uuid not null,
  platform text not null,
  label text,
  public_key text not null,
  token_hash text not null,
  enrolled_at timestamptz not null,
  enrolled_by uuid,
  last_sync_at timestamptz,
  revoked_at timestamptz,
  unique (establishment_id, id)
);

alter table public.devices enable row level security;

revoke all on public.devices from public, anon, authenticated;

create policy establishment_guard on public.devices as restrictive for all to authenticated
using (establishment_id::text = (select auth.jwt()->>'establishment_id'))
with check (establishment_id::text = (select auth.jwt()->>'establishment_id'));

create index on public.devices (establishment_id, updated_at);

create table public.priority_levels (
  id uuid primary key,
  establishment_id uuid not null,
  created_at timestamptz not null default now(),
  created_by uuid,
  updated_at text not null,
  updated_by uuid,
  device_id uuid,
  deleted_at timestamptz,
  name text not null,
  tone text,
  sort_order integer check (sort_order >= 0),
  default_unseen_delay_min integer check (default_unseen_delay_min >= 0),
  is_default boolean,
  unique (establishment_id, id)
);

alter table public.priority_levels enable row level security;

revoke all on public.priority_levels from public, anon, authenticated;

create policy establishment_guard on public.priority_levels as restrictive for all to authenticated
using (establishment_id::text = (select auth.jwt()->>'establishment_id'))
with check (establishment_id::text = (select auth.jwt()->>'establishment_id'));

create index on public.priority_levels (establishment_id, updated_at);

create table public.admission_statuses (
  id uuid primary key,
  establishment_id uuid not null,
  created_at timestamptz not null default now(),
  created_by uuid,
  updated_at text not null,
  updated_by uuid,
  device_id uuid,
  deleted_at timestamptz,
  label text not null,
  base_state text not null,
  sort_order integer check (sort_order >= 0),
  unique (establishment_id, id)
);

alter table public.admission_statuses enable row level security;

revoke all on public.admission_statuses from public, anon, authenticated;

create policy establishment_guard on public.admission_statuses as restrictive for all to authenticated
using (establishment_id::text = (select auth.jwt()->>'establishment_id'))
with check (establishment_id::text = (select auth.jwt()->>'establishment_id'));

create index on public.admission_statuses (establishment_id, updated_at);

create table public.visit_types (
  id uuid primary key,
  establishment_id uuid not null,
  created_at timestamptz not null default now(),
  created_by uuid,
  updated_at text not null,
  updated_by uuid,
  device_id uuid,
  deleted_at timestamptz,
  name text not null,
  sort_order integer check (sort_order >= 0),
  unique (establishment_id, id)
);

alter table public.visit_types enable row level security;

revoke all on public.visit_types from public, anon, authenticated;

create policy establishment_guard on public.visit_types as restrictive for all to authenticated
using (establishment_id::text = (select auth.jwt()->>'establishment_id'))
with check (establishment_id::text = (select auth.jwt()->>'establishment_id'));

create index on public.visit_types (establishment_id, updated_at);

create table public.vital_parameters (
  id uuid primary key,
  establishment_id uuid not null,
  created_at timestamptz not null default now(),
  created_by uuid,
  updated_at text not null,
  updated_by uuid,
  device_id uuid,
  deleted_at timestamptz,
  code text not null,
  name text not null,
  short_name text,
  unit text,
  value_type text not null,
  decimals integer check (decimals >= 0),
  show_chart boolean,
  sort_order integer check (sort_order >= 0),
  archived_at timestamptz,
  unique (establishment_id, id)
);

alter table public.vital_parameters enable row level security;

revoke all on public.vital_parameters from public, anon, authenticated;

create policy establishment_guard on public.vital_parameters as restrictive for all to authenticated
using (establishment_id::text = (select auth.jwt()->>'establishment_id'))
with check (establishment_id::text = (select auth.jwt()->>'establishment_id'));

create index on public.vital_parameters (establishment_id, updated_at);

create table public.vital_normal_ranges (
  id uuid primary key,
  establishment_id uuid not null,
  created_at timestamptz not null default now(),
  created_by uuid,
  updated_at text not null,
  updated_by uuid,
  device_id uuid,
  deleted_at timestamptz,
  parameter_id uuid not null,
  sex text,
  age_min_days integer check (age_min_days >= 0),
  age_max_days integer check (age_max_days >= 0),
  normal_low numeric,
  normal_high numeric,
  critical_low numeric,
  critical_high numeric,
  unique (establishment_id, id)
);

alter table public.vital_normal_ranges enable row level security;

revoke all on public.vital_normal_ranges from public, anon, authenticated;

create policy establishment_guard on public.vital_normal_ranges as restrictive for all to authenticated
using (establishment_id::text = (select auth.jwt()->>'establishment_id'))
with check (establishment_id::text = (select auth.jwt()->>'establishment_id'));

create index on public.vital_normal_ranges (establishment_id, updated_at);

create table public.exam_types (
  id uuid primary key,
  establishment_id uuid not null,
  created_at timestamptz not null default now(),
  created_by uuid,
  updated_at text not null,
  updated_by uuid,
  device_id uuid,
  deleted_at timestamptz,
  name text not null,
  code text,
  performing_unit_id uuid,
  result_kind text not null,
  urgent_reminder_min integer check (urgent_reminder_min >= 0),
  sort_order integer check (sort_order >= 0),
  archived_at timestamptz,
  unique (establishment_id, id)
);

alter table public.exam_types enable row level security;

revoke all on public.exam_types from public, anon, authenticated;

create policy establishment_guard on public.exam_types as restrictive for all to authenticated
using (establishment_id::text = (select auth.jwt()->>'establishment_id'))
with check (establishment_id::text = (select auth.jwt()->>'establishment_id'));

create index on public.exam_types (establishment_id, updated_at);

create table public.exam_parameters (
  id uuid primary key,
  establishment_id uuid not null,
  created_at timestamptz not null default now(),
  created_by uuid,
  updated_at text not null,
  updated_by uuid,
  device_id uuid,
  deleted_at timestamptz,
  exam_type_id uuid not null,
  name text not null,
  unit text,
  value_type text not null,
  choices_json jsonb,
  normal_low numeric,
  normal_high numeric,
  vital_parameter_id uuid,
  sort_order integer check (sort_order >= 0),
  unique (establishment_id, id)
);

alter table public.exam_parameters enable row level security;

revoke all on public.exam_parameters from public, anon, authenticated;

create policy establishment_guard on public.exam_parameters as restrictive for all to authenticated
using (establishment_id::text = (select auth.jwt()->>'establishment_id'))
with check (establishment_id::text = (select auth.jwt()->>'establishment_id'));

create index on public.exam_parameters (establishment_id, updated_at);

create table public.alert_rules (
  id uuid primary key,
  establishment_id uuid not null,
  created_at timestamptz not null default now(),
  created_by uuid,
  updated_at text not null,
  updated_by uuid,
  device_id uuid,
  deleted_at timestamptz,
  alert_type text not null,
  enabled boolean,
  delay_min integer check (delay_min >= 0),
  repeat_min integer check (repeat_min >= 0),
  recipient_kind text not null,
  recipient_role_id uuid,
  unique (establishment_id, id)
);

alter table public.alert_rules enable row level security;

revoke all on public.alert_rules from public, anon, authenticated;

create policy establishment_guard on public.alert_rules as restrictive for all to authenticated
using (establishment_id::text = (select auth.jwt()->>'establishment_id'))
with check (establishment_id::text = (select auth.jwt()->>'establishment_id'));

create index on public.alert_rules (establishment_id, updated_at);

create table public.custom_fields (
  id uuid primary key,
  establishment_id uuid not null,
  created_at timestamptz not null default now(),
  created_by uuid,
  updated_at text not null,
  updated_by uuid,
  device_id uuid,
  deleted_at timestamptz,
  unit_id uuid,
  target text not null,
  key text not null,
  label text not null,
  field_type text not null,
  required boolean,
  options_json jsonb,
  sort_order integer check (sort_order >= 0),
  unique (establishment_id, id)
);

alter table public.custom_fields enable row level security;

revoke all on public.custom_fields from public, anon, authenticated;

create policy establishment_guard on public.custom_fields as restrictive for all to authenticated
using (establishment_id::text = (select auth.jwt()->>'establishment_id'))
with check (establishment_id::text = (select auth.jwt()->>'establishment_id'));

create index on public.custom_fields (establishment_id, updated_at);

create table public.patients (
  id uuid primary key,
  establishment_id uuid not null,
  created_at timestamptz not null default now(),
  created_by uuid,
  updated_at text not null,
  updated_by uuid,
  device_id uuid,
  deleted_at timestamptz,
  provisional_number text not null,
  file_number text,
  file_number_assigned_at timestamptz,
  last_name text not null,
  middle_name text,
  first_name text,
  sex text,
  birth_date date,
  birth_date_estimated boolean,
  phone text,
  address text,
  contact_name text,
  contact_phone text,
  contact_relation text,
  blood_group text,
  status text not null,
  deceased_at timestamptz,
  merged_into_id uuid,
  unique (establishment_id, id)
);

alter table public.patients enable row level security;

revoke all on public.patients from public, anon, authenticated;

create policy establishment_guard on public.patients as restrictive for all to authenticated
using (establishment_id::text = (select auth.jwt()->>'establishment_id'))
with check (establishment_id::text = (select auth.jwt()->>'establishment_id'));

create index on public.patients (establishment_id, updated_at);

create table public.visits (
  id uuid primary key,
  establishment_id uuid not null,
  created_at timestamptz not null default now(),
  created_by uuid,
  updated_at text not null,
  updated_by uuid,
  device_id uuid,
  deleted_at timestamptz,
  patient_id uuid not null,
  unit_id uuid not null,
  visit_type_id uuid,
  reason text,
  complaints text,
  examination_notes text,
  seen_by uuid,
  started_at timestamptz not null,
  ended_at timestamptz,
  outcome text,
  admission_id uuid,
  unique (establishment_id, id)
);

alter table public.visits enable row level security;

revoke all on public.visits from public, anon, authenticated;

create policy establishment_guard on public.visits as restrictive for all to authenticated
using (establishment_id::text = (select auth.jwt()->>'establishment_id'))
with check (establishment_id::text = (select auth.jwt()->>'establishment_id'));

create index on public.visits (establishment_id, updated_at);

create table public.admissions (
  id uuid primary key,
  establishment_id uuid not null,
  created_at timestamptz not null default now(),
  created_by uuid,
  updated_at text not null,
  updated_by uuid,
  device_id uuid,
  deleted_at timestamptz,
  patient_id uuid not null,
  unit_id uuid not null,
  visit_id uuid,
  admitted_at timestamptz not null,
  admitted_by uuid,
  responsible_account_id uuid,
  reason text,
  complaints text,
  intervention text,
  priority_level_id uuid,
  unseen_delay_min integer check (unseen_delay_min >= 0),
  planned_discharge_at timestamptz,
  status_id uuid not null,
  discharged_at timestamptz,
  discharged_by uuid,
  discharge_summary text,
  unique (establishment_id, id)
);

alter table public.admissions enable row level security;

revoke all on public.admissions from public, anon, authenticated;

create policy establishment_guard on public.admissions as restrictive for all to authenticated
using (establishment_id::text = (select auth.jwt()->>'establishment_id'))
with check (establishment_id::text = (select auth.jwt()->>'establishment_id'));

create index on public.admissions (establishment_id, updated_at);

create table public.bed_assignments (
  id uuid primary key,
  establishment_id uuid not null,
  created_at timestamptz not null default now(),
  created_by uuid,
  updated_at text not null,
  updated_by uuid,
  device_id uuid,
  deleted_at timestamptz,
  admission_id uuid not null,
  bed_id uuid not null,
  started_at timestamptz not null,
  ended_at timestamptz,
  assigned_by uuid not null,
  unique (establishment_id, id)
);

alter table public.bed_assignments enable row level security;

revoke all on public.bed_assignments from public, anon, authenticated;

create policy establishment_guard on public.bed_assignments as restrictive for all to authenticated
using (establishment_id::text = (select auth.jwt()->>'establishment_id'))
with check (establishment_id::text = (select auth.jwt()->>'establishment_id'));

create index on public.bed_assignments (establishment_id, updated_at);

create table public.diagnoses (
  id uuid primary key,
  establishment_id uuid not null,
  created_at timestamptz not null default now(),
  created_by uuid,
  updated_at text not null,
  updated_by uuid,
  device_id uuid,
  deleted_at timestamptz,
  patient_id uuid not null,
  visit_id uuid,
  admission_id uuid,
  label text not null,
  icd10_code text,
  certainty text,
  is_primary boolean,
  status text,
  diagnosed_at timestamptz,
  diagnosed_by uuid,
  resolved_at timestamptz,
  notes text,
  unique (establishment_id, id)
);

alter table public.diagnoses enable row level security;

revoke all on public.diagnoses from public, anon, authenticated;

create policy establishment_guard on public.diagnoses as restrictive for all to authenticated
using (establishment_id::text = (select auth.jwt()->>'establishment_id'))
with check (establishment_id::text = (select auth.jwt()->>'establishment_id'));

create index on public.diagnoses (establishment_id, updated_at);

create table public.medical_history (
  id uuid primary key,
  establishment_id uuid not null,
  created_at timestamptz not null default now(),
  created_by uuid,
  updated_at text not null,
  updated_by uuid,
  device_id uuid,
  deleted_at timestamptz,
  patient_id uuid not null,
  category text not null,
  label text not null,
  details text,
  since_year integer check (since_year >= 0),
  unique (establishment_id, id)
);

alter table public.medical_history enable row level security;

revoke all on public.medical_history from public, anon, authenticated;

create policy establishment_guard on public.medical_history as restrictive for all to authenticated
using (establishment_id::text = (select auth.jwt()->>'establishment_id'))
with check (establishment_id::text = (select auth.jwt()->>'establishment_id'));

create index on public.medical_history (establishment_id, updated_at);

create table public.allergies (
  id uuid primary key,
  establishment_id uuid not null,
  created_at timestamptz not null default now(),
  created_by uuid,
  updated_at text not null,
  updated_by uuid,
  device_id uuid,
  deleted_at timestamptz,
  patient_id uuid not null,
  substance text not null,
  reaction text,
  severity text,
  unique (establishment_id, id)
);

alter table public.allergies enable row level security;

revoke all on public.allergies from public, anon, authenticated;

create policy establishment_guard on public.allergies as restrictive for all to authenticated
using (establishment_id::text = (select auth.jwt()->>'establishment_id'))
with check (establishment_id::text = (select auth.jwt()->>'establishment_id'));

create index on public.allergies (establishment_id, updated_at);

create table public.vital_readings (
  id uuid primary key,
  establishment_id uuid not null,
  created_at timestamptz not null default now(),
  created_by uuid,
  updated_at text not null,
  updated_by uuid,
  device_id uuid,
  deleted_at timestamptz,
  patient_id uuid not null,
  visit_id uuid,
  admission_id uuid,
  taken_at timestamptz not null,
  taken_by uuid not null,
  note text,
  unique (establishment_id, id)
);

alter table public.vital_readings enable row level security;

revoke all on public.vital_readings from public, anon, authenticated;

create policy establishment_guard on public.vital_readings as restrictive for all to authenticated
using (establishment_id::text = (select auth.jwt()->>'establishment_id'))
with check (establishment_id::text = (select auth.jwt()->>'establishment_id'));

create index on public.vital_readings (establishment_id, updated_at);

create table public.vital_values (
  id uuid primary key,
  establishment_id uuid not null,
  created_at timestamptz not null default now(),
  created_by uuid,
  updated_at text not null,
  updated_by uuid,
  device_id uuid,
  deleted_at timestamptz,
  reading_id uuid not null,
  parameter_id uuid not null,
  value_num numeric,
  value_num2 numeric,
  value_text text,
  flag text,
  unique (establishment_id, id)
);

alter table public.vital_values enable row level security;

revoke all on public.vital_values from public, anon, authenticated;

create policy establishment_guard on public.vital_values as restrictive for all to authenticated
using (establishment_id::text = (select auth.jwt()->>'establishment_id'))
with check (establishment_id::text = (select auth.jwt()->>'establishment_id'));

create index on public.vital_values (establishment_id, updated_at);

create table public.care_plans (
  id uuid primary key,
  establishment_id uuid not null,
  created_at timestamptz not null default now(),
  created_by uuid,
  updated_at text not null,
  updated_by uuid,
  device_id uuid,
  deleted_at timestamptz,
  patient_id uuid not null,
  admission_id uuid,
  visit_id uuid,
  kind text not null,
  content text not null,
  written_at timestamptz not null,
  unique (establishment_id, id)
);

alter table public.care_plans enable row level security;

revoke all on public.care_plans from public, anon, authenticated;

create policy establishment_guard on public.care_plans as restrictive for all to authenticated
using (establishment_id::text = (select auth.jwt()->>'establishment_id'))
with check (establishment_id::text = (select auth.jwt()->>'establishment_id'));

create index on public.care_plans (establishment_id, updated_at);

create table public.clinical_notes (
  id uuid primary key,
  establishment_id uuid not null,
  created_at timestamptz not null default now(),
  created_by uuid,
  updated_at text not null,
  updated_by uuid,
  device_id uuid,
  deleted_at timestamptz,
  patient_id uuid not null,
  admission_id uuid,
  unit_id uuid not null,
  kind text not null,
  content text not null,
  written_at timestamptz not null,
  unique (establishment_id, id)
);

alter table public.clinical_notes enable row level security;

revoke all on public.clinical_notes from public, anon, authenticated;

create policy establishment_guard on public.clinical_notes as restrictive for all to authenticated
using (establishment_id::text = (select auth.jwt()->>'establishment_id'))
with check (establishment_id::text = (select auth.jwt()->>'establishment_id'));

create index on public.clinical_notes (establishment_id, updated_at);

create table public.custom_field_values (
  id uuid primary key,
  establishment_id uuid not null,
  created_at timestamptz not null default now(),
  created_by uuid,
  updated_at text not null,
  updated_by uuid,
  device_id uuid,
  deleted_at timestamptz,
  field_id uuid not null,
  target_id uuid not null,
  value jsonb,
  unique (establishment_id, id)
);

alter table public.custom_field_values enable row level security;

revoke all on public.custom_field_values from public, anon, authenticated;

create policy establishment_guard on public.custom_field_values as restrictive for all to authenticated
using (establishment_id::text = (select auth.jwt()->>'establishment_id'))
with check (establishment_id::text = (select auth.jwt()->>'establishment_id'));

create index on public.custom_field_values (establishment_id, updated_at);

create table public.exam_requests (
  id uuid primary key,
  establishment_id uuid not null,
  created_at timestamptz not null default now(),
  created_by uuid,
  updated_at text not null,
  updated_by uuid,
  device_id uuid,
  deleted_at timestamptz,
  patient_id uuid not null,
  visit_id uuid,
  admission_id uuid,
  exam_type_id uuid not null,
  requesting_unit_id uuid not null,
  performing_unit_id uuid not null,
  requested_by uuid not null,
  requested_at timestamptz not null,
  is_urgent boolean,
  clinical_info text,
  current_status text,
  unique (establishment_id, id)
);

alter table public.exam_requests enable row level security;

revoke all on public.exam_requests from public, anon, authenticated;

create policy establishment_guard on public.exam_requests as restrictive for all to authenticated
using (establishment_id::text = (select auth.jwt()->>'establishment_id'))
with check (establishment_id::text = (select auth.jwt()->>'establishment_id'));

create index on public.exam_requests (establishment_id, updated_at);

create table public.exam_request_events (
  id uuid primary key,
  establishment_id uuid not null,
  created_at timestamptz not null default now(),
  created_by uuid,
  updated_at text not null,
  updated_by uuid,
  device_id uuid,
  deleted_at timestamptz,
  request_id uuid not null,
  event text not null,
  at timestamptz not null,
  by_account_id uuid not null,
  note text,
  unique (establishment_id, id)
);

alter table public.exam_request_events enable row level security;

revoke all on public.exam_request_events from public, anon, authenticated;

create policy establishment_guard on public.exam_request_events as restrictive for all to authenticated
using (establishment_id::text = (select auth.jwt()->>'establishment_id'))
with check (establishment_id::text = (select auth.jwt()->>'establishment_id'));

create index on public.exam_request_events (establishment_id, updated_at);

create table public.exam_results (
  id uuid primary key,
  establishment_id uuid not null,
  created_at timestamptz not null default now(),
  created_by uuid,
  updated_at text not null,
  updated_by uuid,
  device_id uuid,
  deleted_at timestamptz,
  request_id uuid not null,
  patient_id uuid not null,
  entered_by uuid not null,
  entered_at timestamptz not null,
  conclusion text,
  is_abnormal boolean,
  unique (establishment_id, id)
);

alter table public.exam_results enable row level security;

revoke all on public.exam_results from public, anon, authenticated;

create policy establishment_guard on public.exam_results as restrictive for all to authenticated
using (establishment_id::text = (select auth.jwt()->>'establishment_id'))
with check (establishment_id::text = (select auth.jwt()->>'establishment_id'));

create index on public.exam_results (establishment_id, updated_at);

create table public.exam_result_values (
  id uuid primary key,
  establishment_id uuid not null,
  created_at timestamptz not null default now(),
  created_by uuid,
  updated_at text not null,
  updated_by uuid,
  device_id uuid,
  deleted_at timestamptz,
  result_id uuid not null,
  exam_parameter_id uuid not null,
  value_num numeric,
  value_text text,
  flag text,
  unique (establishment_id, id)
);

alter table public.exam_result_values enable row level security;

revoke all on public.exam_result_values from public, anon, authenticated;

create policy establishment_guard on public.exam_result_values as restrictive for all to authenticated
using (establishment_id::text = (select auth.jwt()->>'establishment_id'))
with check (establishment_id::text = (select auth.jwt()->>'establishment_id'));

create index on public.exam_result_values (establishment_id, updated_at);

create table public.reminders (
  id uuid primary key,
  establishment_id uuid not null,
  created_at timestamptz not null default now(),
  created_by uuid,
  updated_at text not null,
  updated_by uuid,
  device_id uuid,
  deleted_at timestamptz,
  patient_id uuid not null,
  admission_id uuid,
  title text not null,
  due_at timestamptz not null,
  repeat_min integer check (repeat_min >= 0),
  recipient_kind text,
  recipient_account_id uuid,
  recipient_role_id uuid,
  done_at timestamptz,
  done_by uuid,
  unique (establishment_id, id)
);

alter table public.reminders enable row level security;

revoke all on public.reminders from public, anon, authenticated;

create policy establishment_guard on public.reminders as restrictive for all to authenticated
using (establishment_id::text = (select auth.jwt()->>'establishment_id'))
with check (establishment_id::text = (select auth.jwt()->>'establishment_id'));

create index on public.reminders (establishment_id, updated_at);

create table public.ops (
  id uuid primary key,
  establishment_id uuid not null,
  hlc text not null,
  device_id uuid not null,
  account_id uuid not null,
  table_name text not null,
  row_id uuid not null,
  action text not null,
  changes_json jsonb not null,
  schema_version integer not null check (schema_version >= 0),
  signature text not null,
  server_received_at timestamptz not null default now(),
  unique (establishment_id, id)
);

alter table public.ops enable row level security;

revoke all on public.ops from public, anon, authenticated;

create policy establishment_guard on public.ops as restrictive for all to authenticated
using (establishment_id::text = (select auth.jwt()->>'establishment_id'))
with check (establishment_id::text = (select auth.jwt()->>'establishment_id'));

create table public.record_access_logs (
  id uuid primary key,
  establishment_id uuid not null,
  created_at timestamptz not null default now(),
  created_by uuid,
  updated_at text not null,
  updated_by uuid,
  device_id uuid,
  deleted_at timestamptz,
  patient_id uuid not null,
  visit_id uuid,
  admission_id uuid,
  account_id uuid not null,
  opened_at timestamptz not null,
  context text not null,
  signature text not null,
  unique (establishment_id, id)
);

alter table public.record_access_logs enable row level security;

revoke all on public.record_access_logs from public, anon, authenticated;

create policy establishment_guard on public.record_access_logs as restrictive for all to authenticated
using (establishment_id::text = (select auth.jwt()->>'establishment_id'))
with check (establishment_id::text = (select auth.jwt()->>'establishment_id'));

create index on public.record_access_logs (establishment_id, updated_at);

alter table public.establishments add foreign key (establishment_id) references public.establishments(id) deferrable initially deferred;

alter table public.establishments add foreign key (establishment_id, owner_account_id) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.establishments (establishment_id, owner_account_id);

alter table public.establishments add foreign key (establishment_id, device_id) references public.devices(establishment_id, id) deferrable initially deferred;

create index on public.establishments (establishment_id, device_id);

alter table public.establishments add foreign key (establishment_id, created_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.establishments (establishment_id, created_by);

alter table public.establishments add foreign key (establishment_id, updated_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.establishments (establishment_id, updated_by);

alter table public.establishment_settings add foreign key (establishment_id) references public.establishments(id) deferrable initially deferred;

alter table public.establishment_settings add foreign key (establishment_id, device_id) references public.devices(establishment_id, id) deferrable initially deferred;

create index on public.establishment_settings (establishment_id, device_id);

alter table public.establishment_settings add foreign key (establishment_id, created_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.establishment_settings (establishment_id, created_by);

alter table public.establishment_settings add foreign key (establishment_id, updated_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.establishment_settings (establishment_id, updated_by);

alter table public.establishment_modules add foreign key (establishment_id) references public.establishments(id) deferrable initially deferred;

alter table public.establishment_modules add foreign key (establishment_id, device_id) references public.devices(establishment_id, id) deferrable initially deferred;

create index on public.establishment_modules (establishment_id, device_id);

alter table public.establishment_modules add foreign key (establishment_id, created_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.establishment_modules (establishment_id, created_by);

alter table public.establishment_modules add foreign key (establishment_id, updated_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.establishment_modules (establishment_id, updated_by);

alter table public.units add foreign key (establishment_id) references public.establishments(id) deferrable initially deferred;

alter table public.units add foreign key (establishment_id, parent_id) references public.units(establishment_id, id) deferrable initially deferred;

create index on public.units (establishment_id, parent_id);

alter table public.units add foreign key (establishment_id, device_id) references public.devices(establishment_id, id) deferrable initially deferred;

create index on public.units (establishment_id, device_id);

alter table public.units add foreign key (establishment_id, created_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.units (establishment_id, created_by);

alter table public.units add foreign key (establishment_id, updated_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.units (establishment_id, updated_by);

alter table public.rooms add foreign key (establishment_id) references public.establishments(id) deferrable initially deferred;

alter table public.rooms add foreign key (establishment_id, unit_id) references public.units(establishment_id, id) deferrable initially deferred;

create index on public.rooms (establishment_id, unit_id);

alter table public.rooms add foreign key (establishment_id, device_id) references public.devices(establishment_id, id) deferrable initially deferred;

create index on public.rooms (establishment_id, device_id);

alter table public.rooms add foreign key (establishment_id, created_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.rooms (establishment_id, created_by);

alter table public.rooms add foreign key (establishment_id, updated_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.rooms (establishment_id, updated_by);

alter table public.beds add foreign key (establishment_id) references public.establishments(id) deferrable initially deferred;

alter table public.beds add foreign key (establishment_id, room_id) references public.rooms(establishment_id, id) deferrable initially deferred;

create index on public.beds (establishment_id, room_id);

alter table public.beds add foreign key (establishment_id, device_id) references public.devices(establishment_id, id) deferrable initially deferred;

create index on public.beds (establishment_id, device_id);

alter table public.beds add foreign key (establishment_id, created_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.beds (establishment_id, created_by);

alter table public.beds add foreign key (establishment_id, updated_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.beds (establishment_id, updated_by);

alter table public.accounts add foreign key (establishment_id) references public.establishments(id) deferrable initially deferred;

alter table public.accounts add foreign key (establishment_id, device_id) references public.devices(establishment_id, id) deferrable initially deferred;

create index on public.accounts (establishment_id, device_id);

alter table public.accounts add foreign key (establishment_id, created_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.accounts (establishment_id, created_by);

alter table public.accounts add foreign key (establishment_id, updated_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.accounts (establishment_id, updated_by);

alter table public.roles add foreign key (establishment_id) references public.establishments(id) deferrable initially deferred;

alter table public.roles add foreign key (establishment_id, device_id) references public.devices(establishment_id, id) deferrable initially deferred;

create index on public.roles (establishment_id, device_id);

alter table public.roles add foreign key (establishment_id, created_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.roles (establishment_id, created_by);

alter table public.roles add foreign key (establishment_id, updated_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.roles (establishment_id, updated_by);

alter table public.role_permissions add foreign key (establishment_id) references public.establishments(id) deferrable initially deferred;

alter table public.role_permissions add foreign key (establishment_id, role_id) references public.roles(establishment_id, id) deferrable initially deferred;

create index on public.role_permissions (establishment_id, role_id);

alter table public.role_permissions add foreign key (establishment_id, device_id) references public.devices(establishment_id, id) deferrable initially deferred;

create index on public.role_permissions (establishment_id, device_id);

alter table public.role_permissions add foreign key (establishment_id, created_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.role_permissions (establishment_id, created_by);

alter table public.role_permissions add foreign key (establishment_id, updated_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.role_permissions (establishment_id, updated_by);

alter table public.account_roles add foreign key (establishment_id) references public.establishments(id) deferrable initially deferred;

alter table public.account_roles add foreign key (establishment_id, role_id) references public.roles(establishment_id, id) deferrable initially deferred;

create index on public.account_roles (establishment_id, role_id);

alter table public.account_roles add foreign key (establishment_id, account_id) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.account_roles (establishment_id, account_id);

alter table public.account_roles add foreign key (establishment_id, device_id) references public.devices(establishment_id, id) deferrable initially deferred;

create index on public.account_roles (establishment_id, device_id);

alter table public.account_roles add foreign key (establishment_id, created_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.account_roles (establishment_id, created_by);

alter table public.account_roles add foreign key (establishment_id, updated_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.account_roles (establishment_id, updated_by);

alter table public.account_units add foreign key (establishment_id) references public.establishments(id) deferrable initially deferred;

alter table public.account_units add foreign key (establishment_id, unit_id) references public.units(establishment_id, id) deferrable initially deferred;

create index on public.account_units (establishment_id, unit_id);

alter table public.account_units add foreign key (establishment_id, account_id) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.account_units (establishment_id, account_id);

alter table public.account_units add foreign key (establishment_id, device_id) references public.devices(establishment_id, id) deferrable initially deferred;

create index on public.account_units (establishment_id, device_id);

alter table public.account_units add foreign key (establishment_id, created_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.account_units (establishment_id, created_by);

alter table public.account_units add foreign key (establishment_id, updated_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.account_units (establishment_id, updated_by);

alter table public.devices add foreign key (establishment_id) references public.establishments(id) deferrable initially deferred;

alter table public.devices add foreign key (establishment_id, account_id) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.devices (establishment_id, account_id);

alter table public.devices add foreign key (establishment_id, device_id) references public.devices(establishment_id, id) deferrable initially deferred;

create index on public.devices (establishment_id, device_id);

alter table public.devices add foreign key (establishment_id, created_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.devices (establishment_id, created_by);

alter table public.devices add foreign key (establishment_id, updated_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.devices (establishment_id, updated_by);

alter table public.devices add foreign key (establishment_id, enrolled_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.devices (establishment_id, enrolled_by);

alter table public.priority_levels add foreign key (establishment_id) references public.establishments(id) deferrable initially deferred;

alter table public.priority_levels add foreign key (establishment_id, device_id) references public.devices(establishment_id, id) deferrable initially deferred;

create index on public.priority_levels (establishment_id, device_id);

alter table public.priority_levels add foreign key (establishment_id, created_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.priority_levels (establishment_id, created_by);

alter table public.priority_levels add foreign key (establishment_id, updated_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.priority_levels (establishment_id, updated_by);

alter table public.admission_statuses add foreign key (establishment_id) references public.establishments(id) deferrable initially deferred;

alter table public.admission_statuses add foreign key (establishment_id, device_id) references public.devices(establishment_id, id) deferrable initially deferred;

create index on public.admission_statuses (establishment_id, device_id);

alter table public.admission_statuses add foreign key (establishment_id, created_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.admission_statuses (establishment_id, created_by);

alter table public.admission_statuses add foreign key (establishment_id, updated_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.admission_statuses (establishment_id, updated_by);

alter table public.visit_types add foreign key (establishment_id) references public.establishments(id) deferrable initially deferred;

alter table public.visit_types add foreign key (establishment_id, device_id) references public.devices(establishment_id, id) deferrable initially deferred;

create index on public.visit_types (establishment_id, device_id);

alter table public.visit_types add foreign key (establishment_id, created_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.visit_types (establishment_id, created_by);

alter table public.visit_types add foreign key (establishment_id, updated_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.visit_types (establishment_id, updated_by);

alter table public.vital_parameters add foreign key (establishment_id) references public.establishments(id) deferrable initially deferred;

alter table public.vital_parameters add foreign key (establishment_id, device_id) references public.devices(establishment_id, id) deferrable initially deferred;

create index on public.vital_parameters (establishment_id, device_id);

alter table public.vital_parameters add foreign key (establishment_id, created_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.vital_parameters (establishment_id, created_by);

alter table public.vital_parameters add foreign key (establishment_id, updated_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.vital_parameters (establishment_id, updated_by);

alter table public.vital_normal_ranges add foreign key (establishment_id) references public.establishments(id) deferrable initially deferred;

alter table public.vital_normal_ranges add foreign key (establishment_id, parameter_id) references public.vital_parameters(establishment_id, id) deferrable initially deferred;

create index on public.vital_normal_ranges (establishment_id, parameter_id);

alter table public.vital_normal_ranges add foreign key (establishment_id, device_id) references public.devices(establishment_id, id) deferrable initially deferred;

create index on public.vital_normal_ranges (establishment_id, device_id);

alter table public.vital_normal_ranges add foreign key (establishment_id, created_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.vital_normal_ranges (establishment_id, created_by);

alter table public.vital_normal_ranges add foreign key (establishment_id, updated_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.vital_normal_ranges (establishment_id, updated_by);

alter table public.exam_types add foreign key (establishment_id) references public.establishments(id) deferrable initially deferred;

alter table public.exam_types add foreign key (establishment_id, performing_unit_id) references public.units(establishment_id, id) deferrable initially deferred;

create index on public.exam_types (establishment_id, performing_unit_id);

alter table public.exam_types add foreign key (establishment_id, device_id) references public.devices(establishment_id, id) deferrable initially deferred;

create index on public.exam_types (establishment_id, device_id);

alter table public.exam_types add foreign key (establishment_id, created_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.exam_types (establishment_id, created_by);

alter table public.exam_types add foreign key (establishment_id, updated_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.exam_types (establishment_id, updated_by);

alter table public.exam_parameters add foreign key (establishment_id) references public.establishments(id) deferrable initially deferred;

alter table public.exam_parameters add foreign key (establishment_id, vital_parameter_id) references public.vital_parameters(establishment_id, id) deferrable initially deferred;

create index on public.exam_parameters (establishment_id, vital_parameter_id);

alter table public.exam_parameters add foreign key (establishment_id, exam_type_id) references public.exam_types(establishment_id, id) deferrable initially deferred;

create index on public.exam_parameters (establishment_id, exam_type_id);

alter table public.exam_parameters add foreign key (establishment_id, device_id) references public.devices(establishment_id, id) deferrable initially deferred;

create index on public.exam_parameters (establishment_id, device_id);

alter table public.exam_parameters add foreign key (establishment_id, created_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.exam_parameters (establishment_id, created_by);

alter table public.exam_parameters add foreign key (establishment_id, updated_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.exam_parameters (establishment_id, updated_by);

alter table public.alert_rules add foreign key (establishment_id) references public.establishments(id) deferrable initially deferred;

alter table public.alert_rules add foreign key (establishment_id, recipient_role_id) references public.roles(establishment_id, id) deferrable initially deferred;

create index on public.alert_rules (establishment_id, recipient_role_id);

alter table public.alert_rules add foreign key (establishment_id, device_id) references public.devices(establishment_id, id) deferrable initially deferred;

create index on public.alert_rules (establishment_id, device_id);

alter table public.alert_rules add foreign key (establishment_id, created_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.alert_rules (establishment_id, created_by);

alter table public.alert_rules add foreign key (establishment_id, updated_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.alert_rules (establishment_id, updated_by);

alter table public.custom_fields add foreign key (establishment_id) references public.establishments(id) deferrable initially deferred;

alter table public.custom_fields add foreign key (establishment_id, unit_id) references public.units(establishment_id, id) deferrable initially deferred;

create index on public.custom_fields (establishment_id, unit_id);

alter table public.custom_fields add foreign key (establishment_id, device_id) references public.devices(establishment_id, id) deferrable initially deferred;

create index on public.custom_fields (establishment_id, device_id);

alter table public.custom_fields add foreign key (establishment_id, created_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.custom_fields (establishment_id, created_by);

alter table public.custom_fields add foreign key (establishment_id, updated_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.custom_fields (establishment_id, updated_by);

alter table public.patients add foreign key (establishment_id) references public.establishments(id) deferrable initially deferred;

alter table public.patients add foreign key (establishment_id, merged_into_id) references public.patients(establishment_id, id) deferrable initially deferred;

create index on public.patients (establishment_id, merged_into_id);

alter table public.patients add foreign key (establishment_id, device_id) references public.devices(establishment_id, id) deferrable initially deferred;

create index on public.patients (establishment_id, device_id);

alter table public.patients add foreign key (establishment_id, created_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.patients (establishment_id, created_by);

alter table public.patients add foreign key (establishment_id, updated_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.patients (establishment_id, updated_by);

alter table public.visits add foreign key (establishment_id) references public.establishments(id) deferrable initially deferred;

alter table public.visits add foreign key (establishment_id, unit_id) references public.units(establishment_id, id) deferrable initially deferred;

create index on public.visits (establishment_id, unit_id);

alter table public.visits add foreign key (establishment_id, patient_id) references public.patients(establishment_id, id) deferrable initially deferred;

create index on public.visits (establishment_id, patient_id);

alter table public.visits add foreign key (establishment_id, admission_id) references public.admissions(establishment_id, id) deferrable initially deferred;

create index on public.visits (establishment_id, admission_id);

alter table public.visits add foreign key (establishment_id, visit_type_id) references public.visit_types(establishment_id, id) deferrable initially deferred;

create index on public.visits (establishment_id, visit_type_id);

alter table public.visits add foreign key (establishment_id, device_id) references public.devices(establishment_id, id) deferrable initially deferred;

create index on public.visits (establishment_id, device_id);

alter table public.visits add foreign key (establishment_id, created_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.visits (establishment_id, created_by);

alter table public.visits add foreign key (establishment_id, updated_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.visits (establishment_id, updated_by);

alter table public.visits add foreign key (establishment_id, seen_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.visits (establishment_id, seen_by);

alter table public.admissions add foreign key (establishment_id) references public.establishments(id) deferrable initially deferred;

alter table public.admissions add foreign key (establishment_id, unit_id) references public.units(establishment_id, id) deferrable initially deferred;

create index on public.admissions (establishment_id, unit_id);

alter table public.admissions add foreign key (establishment_id, patient_id) references public.patients(establishment_id, id) deferrable initially deferred;

create index on public.admissions (establishment_id, patient_id);

alter table public.admissions add foreign key (establishment_id, visit_id) references public.visits(establishment_id, id) deferrable initially deferred;

create index on public.admissions (establishment_id, visit_id);

alter table public.admissions add foreign key (establishment_id, priority_level_id) references public.priority_levels(establishment_id, id) deferrable initially deferred;

create index on public.admissions (establishment_id, priority_level_id);

alter table public.admissions add foreign key (establishment_id, status_id) references public.admission_statuses(establishment_id, id) deferrable initially deferred;

create index on public.admissions (establishment_id, status_id);

alter table public.admissions add foreign key (establishment_id, responsible_account_id) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.admissions (establishment_id, responsible_account_id);

alter table public.admissions add foreign key (establishment_id, device_id) references public.devices(establishment_id, id) deferrable initially deferred;

create index on public.admissions (establishment_id, device_id);

alter table public.admissions add foreign key (establishment_id, created_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.admissions (establishment_id, created_by);

alter table public.admissions add foreign key (establishment_id, updated_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.admissions (establishment_id, updated_by);

alter table public.admissions add foreign key (establishment_id, admitted_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.admissions (establishment_id, admitted_by);

alter table public.admissions add foreign key (establishment_id, discharged_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.admissions (establishment_id, discharged_by);

alter table public.bed_assignments add foreign key (establishment_id) references public.establishments(id) deferrable initially deferred;

alter table public.bed_assignments add foreign key (establishment_id, admission_id) references public.admissions(establishment_id, id) deferrable initially deferred;

create index on public.bed_assignments (establishment_id, admission_id);

alter table public.bed_assignments add foreign key (establishment_id, bed_id) references public.beds(establishment_id, id) deferrable initially deferred;

create index on public.bed_assignments (establishment_id, bed_id);

alter table public.bed_assignments add foreign key (establishment_id, device_id) references public.devices(establishment_id, id) deferrable initially deferred;

create index on public.bed_assignments (establishment_id, device_id);

alter table public.bed_assignments add foreign key (establishment_id, created_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.bed_assignments (establishment_id, created_by);

alter table public.bed_assignments add foreign key (establishment_id, updated_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.bed_assignments (establishment_id, updated_by);

alter table public.bed_assignments add foreign key (establishment_id, assigned_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.bed_assignments (establishment_id, assigned_by);

alter table public.diagnoses add foreign key (establishment_id) references public.establishments(id) deferrable initially deferred;

alter table public.diagnoses add foreign key (establishment_id, patient_id) references public.patients(establishment_id, id) deferrable initially deferred;

create index on public.diagnoses (establishment_id, patient_id);

alter table public.diagnoses add foreign key (establishment_id, visit_id) references public.visits(establishment_id, id) deferrable initially deferred;

create index on public.diagnoses (establishment_id, visit_id);

alter table public.diagnoses add foreign key (establishment_id, admission_id) references public.admissions(establishment_id, id) deferrable initially deferred;

create index on public.diagnoses (establishment_id, admission_id);

alter table public.diagnoses add foreign key (establishment_id, device_id) references public.devices(establishment_id, id) deferrable initially deferred;

create index on public.diagnoses (establishment_id, device_id);

alter table public.diagnoses add foreign key (establishment_id, created_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.diagnoses (establishment_id, created_by);

alter table public.diagnoses add foreign key (establishment_id, updated_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.diagnoses (establishment_id, updated_by);

alter table public.diagnoses add foreign key (establishment_id, diagnosed_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.diagnoses (establishment_id, diagnosed_by);

alter table public.medical_history add foreign key (establishment_id) references public.establishments(id) deferrable initially deferred;

alter table public.medical_history add foreign key (establishment_id, patient_id) references public.patients(establishment_id, id) deferrable initially deferred;

create index on public.medical_history (establishment_id, patient_id);

alter table public.medical_history add foreign key (establishment_id, device_id) references public.devices(establishment_id, id) deferrable initially deferred;

create index on public.medical_history (establishment_id, device_id);

alter table public.medical_history add foreign key (establishment_id, created_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.medical_history (establishment_id, created_by);

alter table public.medical_history add foreign key (establishment_id, updated_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.medical_history (establishment_id, updated_by);

alter table public.allergies add foreign key (establishment_id) references public.establishments(id) deferrable initially deferred;

alter table public.allergies add foreign key (establishment_id, patient_id) references public.patients(establishment_id, id) deferrable initially deferred;

create index on public.allergies (establishment_id, patient_id);

alter table public.allergies add foreign key (establishment_id, device_id) references public.devices(establishment_id, id) deferrable initially deferred;

create index on public.allergies (establishment_id, device_id);

alter table public.allergies add foreign key (establishment_id, created_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.allergies (establishment_id, created_by);

alter table public.allergies add foreign key (establishment_id, updated_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.allergies (establishment_id, updated_by);

alter table public.vital_readings add foreign key (establishment_id) references public.establishments(id) deferrable initially deferred;

alter table public.vital_readings add foreign key (establishment_id, patient_id) references public.patients(establishment_id, id) deferrable initially deferred;

create index on public.vital_readings (establishment_id, patient_id);

alter table public.vital_readings add foreign key (establishment_id, visit_id) references public.visits(establishment_id, id) deferrable initially deferred;

create index on public.vital_readings (establishment_id, visit_id);

alter table public.vital_readings add foreign key (establishment_id, admission_id) references public.admissions(establishment_id, id) deferrable initially deferred;

create index on public.vital_readings (establishment_id, admission_id);

alter table public.vital_readings add foreign key (establishment_id, device_id) references public.devices(establishment_id, id) deferrable initially deferred;

create index on public.vital_readings (establishment_id, device_id);

alter table public.vital_readings add foreign key (establishment_id, created_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.vital_readings (establishment_id, created_by);

alter table public.vital_readings add foreign key (establishment_id, updated_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.vital_readings (establishment_id, updated_by);

alter table public.vital_readings add foreign key (establishment_id, taken_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.vital_readings (establishment_id, taken_by);

alter table public.vital_values add foreign key (establishment_id) references public.establishments(id) deferrable initially deferred;

alter table public.vital_values add foreign key (establishment_id, parameter_id) references public.vital_parameters(establishment_id, id) deferrable initially deferred;

create index on public.vital_values (establishment_id, parameter_id);

alter table public.vital_values add foreign key (establishment_id, reading_id) references public.vital_readings(establishment_id, id) deferrable initially deferred;

create index on public.vital_values (establishment_id, reading_id);

alter table public.vital_values add foreign key (establishment_id, device_id) references public.devices(establishment_id, id) deferrable initially deferred;

create index on public.vital_values (establishment_id, device_id);

alter table public.vital_values add foreign key (establishment_id, created_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.vital_values (establishment_id, created_by);

alter table public.vital_values add foreign key (establishment_id, updated_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.vital_values (establishment_id, updated_by);

alter table public.care_plans add foreign key (establishment_id) references public.establishments(id) deferrable initially deferred;

alter table public.care_plans add foreign key (establishment_id, patient_id) references public.patients(establishment_id, id) deferrable initially deferred;

create index on public.care_plans (establishment_id, patient_id);

alter table public.care_plans add foreign key (establishment_id, visit_id) references public.visits(establishment_id, id) deferrable initially deferred;

create index on public.care_plans (establishment_id, visit_id);

alter table public.care_plans add foreign key (establishment_id, admission_id) references public.admissions(establishment_id, id) deferrable initially deferred;

create index on public.care_plans (establishment_id, admission_id);

alter table public.care_plans add foreign key (establishment_id, device_id) references public.devices(establishment_id, id) deferrable initially deferred;

create index on public.care_plans (establishment_id, device_id);

alter table public.care_plans add foreign key (establishment_id, created_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.care_plans (establishment_id, created_by);

alter table public.care_plans add foreign key (establishment_id, updated_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.care_plans (establishment_id, updated_by);

alter table public.clinical_notes add foreign key (establishment_id) references public.establishments(id) deferrable initially deferred;

alter table public.clinical_notes add foreign key (establishment_id, unit_id) references public.units(establishment_id, id) deferrable initially deferred;

create index on public.clinical_notes (establishment_id, unit_id);

alter table public.clinical_notes add foreign key (establishment_id, patient_id) references public.patients(establishment_id, id) deferrable initially deferred;

create index on public.clinical_notes (establishment_id, patient_id);

alter table public.clinical_notes add foreign key (establishment_id, admission_id) references public.admissions(establishment_id, id) deferrable initially deferred;

create index on public.clinical_notes (establishment_id, admission_id);

alter table public.clinical_notes add foreign key (establishment_id, device_id) references public.devices(establishment_id, id) deferrable initially deferred;

create index on public.clinical_notes (establishment_id, device_id);

alter table public.clinical_notes add foreign key (establishment_id, created_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.clinical_notes (establishment_id, created_by);

alter table public.clinical_notes add foreign key (establishment_id, updated_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.clinical_notes (establishment_id, updated_by);

alter table public.custom_field_values add foreign key (establishment_id) references public.establishments(id) deferrable initially deferred;

alter table public.custom_field_values add foreign key (establishment_id, field_id) references public.custom_fields(establishment_id, id) deferrable initially deferred;

create index on public.custom_field_values (establishment_id, field_id);

alter table public.custom_field_values add foreign key (establishment_id, device_id) references public.devices(establishment_id, id) deferrable initially deferred;

create index on public.custom_field_values (establishment_id, device_id);

alter table public.custom_field_values add foreign key (establishment_id, created_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.custom_field_values (establishment_id, created_by);

alter table public.custom_field_values add foreign key (establishment_id, updated_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.custom_field_values (establishment_id, updated_by);

alter table public.exam_requests add foreign key (establishment_id) references public.establishments(id) deferrable initially deferred;

alter table public.exam_requests add foreign key (establishment_id, patient_id) references public.patients(establishment_id, id) deferrable initially deferred;

create index on public.exam_requests (establishment_id, patient_id);

alter table public.exam_requests add foreign key (establishment_id, visit_id) references public.visits(establishment_id, id) deferrable initially deferred;

create index on public.exam_requests (establishment_id, visit_id);

alter table public.exam_requests add foreign key (establishment_id, admission_id) references public.admissions(establishment_id, id) deferrable initially deferred;

create index on public.exam_requests (establishment_id, admission_id);

alter table public.exam_requests add foreign key (establishment_id, performing_unit_id) references public.units(establishment_id, id) deferrable initially deferred;

create index on public.exam_requests (establishment_id, performing_unit_id);

alter table public.exam_requests add foreign key (establishment_id, requesting_unit_id) references public.units(establishment_id, id) deferrable initially deferred;

create index on public.exam_requests (establishment_id, requesting_unit_id);

alter table public.exam_requests add foreign key (establishment_id, exam_type_id) references public.exam_types(establishment_id, id) deferrable initially deferred;

create index on public.exam_requests (establishment_id, exam_type_id);

alter table public.exam_requests add foreign key (establishment_id, device_id) references public.devices(establishment_id, id) deferrable initially deferred;

create index on public.exam_requests (establishment_id, device_id);

alter table public.exam_requests add foreign key (establishment_id, created_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.exam_requests (establishment_id, created_by);

alter table public.exam_requests add foreign key (establishment_id, updated_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.exam_requests (establishment_id, updated_by);

alter table public.exam_requests add foreign key (establishment_id, requested_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.exam_requests (establishment_id, requested_by);

alter table public.exam_request_events add foreign key (establishment_id) references public.establishments(id) deferrable initially deferred;

alter table public.exam_request_events add foreign key (establishment_id, request_id) references public.exam_requests(establishment_id, id) deferrable initially deferred;

create index on public.exam_request_events (establishment_id, request_id);

alter table public.exam_request_events add foreign key (establishment_id, device_id) references public.devices(establishment_id, id) deferrable initially deferred;

create index on public.exam_request_events (establishment_id, device_id);

alter table public.exam_request_events add foreign key (establishment_id, created_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.exam_request_events (establishment_id, created_by);

alter table public.exam_request_events add foreign key (establishment_id, updated_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.exam_request_events (establishment_id, updated_by);

alter table public.exam_request_events add foreign key (establishment_id, by_account_id) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.exam_request_events (establishment_id, by_account_id);

alter table public.exam_results add foreign key (establishment_id) references public.establishments(id) deferrable initially deferred;

alter table public.exam_results add foreign key (establishment_id, patient_id) references public.patients(establishment_id, id) deferrable initially deferred;

create index on public.exam_results (establishment_id, patient_id);

alter table public.exam_results add foreign key (establishment_id, request_id) references public.exam_requests(establishment_id, id) deferrable initially deferred;

create index on public.exam_results (establishment_id, request_id);

alter table public.exam_results add foreign key (establishment_id, device_id) references public.devices(establishment_id, id) deferrable initially deferred;

create index on public.exam_results (establishment_id, device_id);

alter table public.exam_results add foreign key (establishment_id, created_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.exam_results (establishment_id, created_by);

alter table public.exam_results add foreign key (establishment_id, updated_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.exam_results (establishment_id, updated_by);

alter table public.exam_results add foreign key (establishment_id, entered_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.exam_results (establishment_id, entered_by);

alter table public.exam_result_values add foreign key (establishment_id) references public.establishments(id) deferrable initially deferred;

alter table public.exam_result_values add foreign key (establishment_id, exam_parameter_id) references public.exam_parameters(establishment_id, id) deferrable initially deferred;

create index on public.exam_result_values (establishment_id, exam_parameter_id);

alter table public.exam_result_values add foreign key (establishment_id, result_id) references public.exam_results(establishment_id, id) deferrable initially deferred;

create index on public.exam_result_values (establishment_id, result_id);

alter table public.exam_result_values add foreign key (establishment_id, device_id) references public.devices(establishment_id, id) deferrable initially deferred;

create index on public.exam_result_values (establishment_id, device_id);

alter table public.exam_result_values add foreign key (establishment_id, created_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.exam_result_values (establishment_id, created_by);

alter table public.exam_result_values add foreign key (establishment_id, updated_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.exam_result_values (establishment_id, updated_by);

alter table public.reminders add foreign key (establishment_id) references public.establishments(id) deferrable initially deferred;

alter table public.reminders add foreign key (establishment_id, patient_id) references public.patients(establishment_id, id) deferrable initially deferred;

create index on public.reminders (establishment_id, patient_id);

alter table public.reminders add foreign key (establishment_id, admission_id) references public.admissions(establishment_id, id) deferrable initially deferred;

create index on public.reminders (establishment_id, admission_id);

alter table public.reminders add foreign key (establishment_id, recipient_account_id) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.reminders (establishment_id, recipient_account_id);

alter table public.reminders add foreign key (establishment_id, recipient_role_id) references public.roles(establishment_id, id) deferrable initially deferred;

create index on public.reminders (establishment_id, recipient_role_id);

alter table public.reminders add foreign key (establishment_id, device_id) references public.devices(establishment_id, id) deferrable initially deferred;

create index on public.reminders (establishment_id, device_id);

alter table public.reminders add foreign key (establishment_id, created_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.reminders (establishment_id, created_by);

alter table public.reminders add foreign key (establishment_id, updated_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.reminders (establishment_id, updated_by);

alter table public.reminders add foreign key (establishment_id, done_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.reminders (establishment_id, done_by);

alter table public.ops add foreign key (establishment_id) references public.establishments(id) deferrable initially deferred;

alter table public.ops add foreign key (establishment_id, account_id) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.ops (establishment_id, account_id);

alter table public.ops add foreign key (establishment_id, device_id) references public.devices(establishment_id, id) deferrable initially deferred;

create index on public.ops (establishment_id, device_id);

alter table public.record_access_logs add foreign key (establishment_id) references public.establishments(id) deferrable initially deferred;

alter table public.record_access_logs add foreign key (establishment_id, account_id) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.record_access_logs (establishment_id, account_id);

alter table public.record_access_logs add foreign key (establishment_id, patient_id) references public.patients(establishment_id, id) deferrable initially deferred;

create index on public.record_access_logs (establishment_id, patient_id);

alter table public.record_access_logs add foreign key (establishment_id, visit_id) references public.visits(establishment_id, id) deferrable initially deferred;

create index on public.record_access_logs (establishment_id, visit_id);

alter table public.record_access_logs add foreign key (establishment_id, admission_id) references public.admissions(establishment_id, id) deferrable initially deferred;

create index on public.record_access_logs (establishment_id, admission_id);

alter table public.record_access_logs add foreign key (establishment_id, device_id) references public.devices(establishment_id, id) deferrable initially deferred;

create index on public.record_access_logs (establishment_id, device_id);

alter table public.record_access_logs add foreign key (establishment_id, created_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.record_access_logs (establishment_id, created_by);

alter table public.record_access_logs add foreign key (establishment_id, updated_by) references public.accounts(establishment_id, id) deferrable initially deferred;

create index on public.record_access_logs (establishment_id, updated_by);

alter table public.permissions add unique (code);

alter table public.establishment_templates add unique (code, version);

alter table public.establishments add unique (code);

alter table public.accounts add unique (username);

alter table public.accounts add unique (auth_provider_id);

alter table public.establishment_settings add unique (establishment_id, key);

alter table public.establishment_modules add unique (establishment_id, module_code);

alter table public.role_permissions add unique (establishment_id, role_id, permission_code);

alter table public.account_roles add unique (establishment_id, account_id, role_id);

alter table public.account_units add unique (establishment_id, account_id, unit_id);

alter table public.vital_parameters add unique (establishment_id, code);

alter table public.patients add unique (establishment_id, provisional_number);

alter table public.patients add unique (establishment_id, file_number);

alter table public.vital_values add unique (establishment_id, reading_id, parameter_id);

alter table public.exam_result_values add unique (establishment_id, result_id, exam_parameter_id);

alter table public.custom_field_values add unique (establishment_id, field_id, target_id);

alter table public.establishments add check (id = establishment_id);

alter table public.establishments add foreign key (template_id) references public.establishment_templates(id);

create index on public.establishments (template_id);

alter table public.role_permissions add foreign key (permission_code) references public.permissions(code);

create index on public.role_permissions (permission_code);

alter table public.units add check (kind in ('pole', 'care', 'technical', 'admin'));

alter table public.accounts add check (status in ('pending', 'active', 'disabled'));

alter table public.roles add check (scope in ('own_units', 'selected_units', 'establishment'));

alter table public.devices add check (platform in ('android', 'ios', 'web'));

alter table public.admission_statuses add check (base_state in ('active', 'ended'));

alter table public.vital_parameters add check (value_type in ('number', 'pair', 'scale', 'text'));

alter table public.exam_types add check (result_kind in ('text', 'numeric', 'choice', 'panel'));

alter table public.alert_rules add check (recipient_kind in ('responsible', 'unit_team', 'role'));

alter table public.custom_fields add check (target in ('patient', 'visit', 'admission'));

alter table public.patients add check (status in ('active', 'deceased', 'archived'));

alter table public.diagnoses add check (certainty in ('suspected', 'confirmed'));

alter table public.diagnoses add check (status in ('active', 'resolved', 'chronic'));

alter table public.vital_values add check (flag in ('normal', 'low', 'high', 'critical'));

alter table public.exam_result_values add check (flag in ('normal', 'low', 'high', 'critical'));

alter table public.care_plans add check (kind in ('care_plan', 'monitoring'));

alter table public.ops add check (action in ('insert', 'update', 'delete'));

alter table public.record_access_logs add check (context in ('file', 'vitals', 'lab_results', 'notes', 'history', 'export', 'print'));

alter table public.accounts add check (is_owner or (email is null and auth_provider_id is null));

create unique index accounts_username_casefold on public.accounts (lower(username));

create unique index establishments_code_casefold on public.establishments (lower(code));

create index on public.ops (establishment_id, server_received_at, id);

create index on public.ops (establishment_id, device_id, hlc);

create index on public.record_access_logs (establishment_id, patient_id, opened_at);

create function private.reject_mutation() returns trigger language plpgsql security invoker set search_path = '' as $$
begin
  raise exception 'Table % : opération % interdite (historique conservé)', TG_TABLE_NAME, TG_OP using errcode = '23514';
end;
$$;
revoke all on function private.reject_mutation() from public, anon, authenticated;

create trigger preserve_history before delete or truncate on public.permissions for each statement execute function private.reject_mutation();

create trigger preserve_history before delete or truncate on public.establishment_templates for each statement execute function private.reject_mutation();

create trigger preserve_history before delete or truncate on public.establishments for each statement execute function private.reject_mutation();

create trigger preserve_history before delete or truncate on public.establishment_settings for each statement execute function private.reject_mutation();

create trigger preserve_history before delete or truncate on public.establishment_modules for each statement execute function private.reject_mutation();

create trigger preserve_history before delete or truncate on public.units for each statement execute function private.reject_mutation();

create trigger preserve_history before delete or truncate on public.rooms for each statement execute function private.reject_mutation();

create trigger preserve_history before delete or truncate on public.beds for each statement execute function private.reject_mutation();

create trigger preserve_history before delete or truncate on public.accounts for each statement execute function private.reject_mutation();

create trigger preserve_history before delete or truncate on public.roles for each statement execute function private.reject_mutation();

create trigger preserve_history before delete or truncate on public.role_permissions for each statement execute function private.reject_mutation();

create trigger preserve_history before delete or truncate on public.account_roles for each statement execute function private.reject_mutation();

create trigger preserve_history before delete or truncate on public.account_units for each statement execute function private.reject_mutation();

create trigger preserve_history before delete or truncate on public.devices for each statement execute function private.reject_mutation();

create trigger preserve_history before delete or truncate on public.priority_levels for each statement execute function private.reject_mutation();

create trigger preserve_history before delete or truncate on public.admission_statuses for each statement execute function private.reject_mutation();

create trigger preserve_history before delete or truncate on public.visit_types for each statement execute function private.reject_mutation();

create trigger preserve_history before delete or truncate on public.vital_parameters for each statement execute function private.reject_mutation();

create trigger preserve_history before delete or truncate on public.vital_normal_ranges for each statement execute function private.reject_mutation();

create trigger preserve_history before delete or truncate on public.exam_types for each statement execute function private.reject_mutation();

create trigger preserve_history before delete or truncate on public.exam_parameters for each statement execute function private.reject_mutation();

create trigger preserve_history before delete or truncate on public.alert_rules for each statement execute function private.reject_mutation();

create trigger preserve_history before delete or truncate on public.custom_fields for each statement execute function private.reject_mutation();

create trigger preserve_history before delete or truncate on public.patients for each statement execute function private.reject_mutation();

create trigger preserve_history before delete or truncate on public.visits for each statement execute function private.reject_mutation();

create trigger preserve_history before delete or truncate on public.admissions for each statement execute function private.reject_mutation();

create trigger preserve_history before update or delete or truncate on public.bed_assignments for each statement execute function private.reject_mutation();

create trigger preserve_history before delete or truncate on public.diagnoses for each statement execute function private.reject_mutation();

create trigger preserve_history before delete or truncate on public.medical_history for each statement execute function private.reject_mutation();

create trigger preserve_history before delete or truncate on public.allergies for each statement execute function private.reject_mutation();

create trigger preserve_history before update or delete or truncate on public.vital_readings for each statement execute function private.reject_mutation();

create trigger preserve_history before update or delete or truncate on public.vital_values for each statement execute function private.reject_mutation();

create trigger preserve_history before update or delete or truncate on public.care_plans for each statement execute function private.reject_mutation();

create trigger preserve_history before update or delete or truncate on public.clinical_notes for each statement execute function private.reject_mutation();

create trigger preserve_history before delete or truncate on public.custom_field_values for each statement execute function private.reject_mutation();

create trigger preserve_history before delete or truncate on public.exam_requests for each statement execute function private.reject_mutation();

create trigger preserve_history before update or delete or truncate on public.exam_request_events for each statement execute function private.reject_mutation();

create trigger preserve_history before delete or truncate on public.exam_results for each statement execute function private.reject_mutation();

create trigger preserve_history before update or delete or truncate on public.exam_result_values for each statement execute function private.reject_mutation();

create trigger preserve_history before delete or truncate on public.reminders for each statement execute function private.reject_mutation();

create trigger preserve_history before update or delete or truncate on public.ops for each statement execute function private.reject_mutation();

create trigger preserve_history before update or delete or truncate on public.record_access_logs for each statement execute function private.reject_mutation();
