-- Aligner les champs cliniques facultatifs avec le schéma SQLite.
-- Les identités, clés étrangères, signatures et contrôles de droits restent imposés.
alter table public.admissions alter column status_id drop not null;
alter table public.bed_assignments alter column assigned_by drop not null;
alter table public.clinical_notes alter column unit_id drop not null;
alter table public.exam_request_events alter column by_account_id drop not null;
alter table public.exam_requests alter column requesting_unit_id drop not null;
alter table public.exam_requests alter column performing_unit_id drop not null;
alter table public.exam_requests alter column requested_by drop not null;
alter table public.exam_result_values alter column exam_parameter_id drop not null;
alter table public.exam_results alter column entered_by drop not null;
alter table public.vital_readings alter column taken_by drop not null;

-- Les enrôlements P2P historiques utilisent « macos », Flutter « macOS ».
alter table public.devices drop constraint devices_platform_check;
alter table public.devices add constraint devices_platform_check
 check(platform in ('android','ios','web','macOS','macos','windows','linux','fuchsia'));
