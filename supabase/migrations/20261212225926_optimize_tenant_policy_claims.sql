-- Évaluer le jeton une seule fois par requête, avant extraction du claim.

alter policy establishment_guard on public.establishments using (establishment_id::text = ((select auth.jwt())->>'establishment_id')) with check (establishment_id::text = ((select auth.jwt())->>'establishment_id'));

alter policy establishment_guard on public.establishment_settings using (establishment_id::text = ((select auth.jwt())->>'establishment_id')) with check (establishment_id::text = ((select auth.jwt())->>'establishment_id'));

alter policy establishment_guard on public.establishment_modules using (establishment_id::text = ((select auth.jwt())->>'establishment_id')) with check (establishment_id::text = ((select auth.jwt())->>'establishment_id'));

alter policy establishment_guard on public.units using (establishment_id::text = ((select auth.jwt())->>'establishment_id')) with check (establishment_id::text = ((select auth.jwt())->>'establishment_id'));

alter policy establishment_guard on public.rooms using (establishment_id::text = ((select auth.jwt())->>'establishment_id')) with check (establishment_id::text = ((select auth.jwt())->>'establishment_id'));

alter policy establishment_guard on public.beds using (establishment_id::text = ((select auth.jwt())->>'establishment_id')) with check (establishment_id::text = ((select auth.jwt())->>'establishment_id'));

alter policy establishment_guard on public.accounts using (establishment_id::text = ((select auth.jwt())->>'establishment_id')) with check (establishment_id::text = ((select auth.jwt())->>'establishment_id'));

alter policy establishment_guard on public.roles using (establishment_id::text = ((select auth.jwt())->>'establishment_id')) with check (establishment_id::text = ((select auth.jwt())->>'establishment_id'));

alter policy establishment_guard on public.role_permissions using (establishment_id::text = ((select auth.jwt())->>'establishment_id')) with check (establishment_id::text = ((select auth.jwt())->>'establishment_id'));

alter policy establishment_guard on public.account_roles using (establishment_id::text = ((select auth.jwt())->>'establishment_id')) with check (establishment_id::text = ((select auth.jwt())->>'establishment_id'));

alter policy establishment_guard on public.account_units using (establishment_id::text = ((select auth.jwt())->>'establishment_id')) with check (establishment_id::text = ((select auth.jwt())->>'establishment_id'));

alter policy establishment_guard on public.devices using (establishment_id::text = ((select auth.jwt())->>'establishment_id')) with check (establishment_id::text = ((select auth.jwt())->>'establishment_id'));

alter policy establishment_guard on public.priority_levels using (establishment_id::text = ((select auth.jwt())->>'establishment_id')) with check (establishment_id::text = ((select auth.jwt())->>'establishment_id'));

alter policy establishment_guard on public.admission_statuses using (establishment_id::text = ((select auth.jwt())->>'establishment_id')) with check (establishment_id::text = ((select auth.jwt())->>'establishment_id'));

alter policy establishment_guard on public.visit_types using (establishment_id::text = ((select auth.jwt())->>'establishment_id')) with check (establishment_id::text = ((select auth.jwt())->>'establishment_id'));

alter policy establishment_guard on public.vital_parameters using (establishment_id::text = ((select auth.jwt())->>'establishment_id')) with check (establishment_id::text = ((select auth.jwt())->>'establishment_id'));

alter policy establishment_guard on public.vital_normal_ranges using (establishment_id::text = ((select auth.jwt())->>'establishment_id')) with check (establishment_id::text = ((select auth.jwt())->>'establishment_id'));

alter policy establishment_guard on public.exam_types using (establishment_id::text = ((select auth.jwt())->>'establishment_id')) with check (establishment_id::text = ((select auth.jwt())->>'establishment_id'));

alter policy establishment_guard on public.exam_parameters using (establishment_id::text = ((select auth.jwt())->>'establishment_id')) with check (establishment_id::text = ((select auth.jwt())->>'establishment_id'));

alter policy establishment_guard on public.alert_rules using (establishment_id::text = ((select auth.jwt())->>'establishment_id')) with check (establishment_id::text = ((select auth.jwt())->>'establishment_id'));

alter policy establishment_guard on public.custom_fields using (establishment_id::text = ((select auth.jwt())->>'establishment_id')) with check (establishment_id::text = ((select auth.jwt())->>'establishment_id'));

alter policy establishment_guard on public.patients using (establishment_id::text = ((select auth.jwt())->>'establishment_id')) with check (establishment_id::text = ((select auth.jwt())->>'establishment_id'));

alter policy establishment_guard on public.visits using (establishment_id::text = ((select auth.jwt())->>'establishment_id')) with check (establishment_id::text = ((select auth.jwt())->>'establishment_id'));

alter policy establishment_guard on public.admissions using (establishment_id::text = ((select auth.jwt())->>'establishment_id')) with check (establishment_id::text = ((select auth.jwt())->>'establishment_id'));

alter policy establishment_guard on public.bed_assignments using (establishment_id::text = ((select auth.jwt())->>'establishment_id')) with check (establishment_id::text = ((select auth.jwt())->>'establishment_id'));

alter policy establishment_guard on public.diagnoses using (establishment_id::text = ((select auth.jwt())->>'establishment_id')) with check (establishment_id::text = ((select auth.jwt())->>'establishment_id'));

alter policy establishment_guard on public.medical_history using (establishment_id::text = ((select auth.jwt())->>'establishment_id')) with check (establishment_id::text = ((select auth.jwt())->>'establishment_id'));

alter policy establishment_guard on public.allergies using (establishment_id::text = ((select auth.jwt())->>'establishment_id')) with check (establishment_id::text = ((select auth.jwt())->>'establishment_id'));

alter policy establishment_guard on public.vital_readings using (establishment_id::text = ((select auth.jwt())->>'establishment_id')) with check (establishment_id::text = ((select auth.jwt())->>'establishment_id'));

alter policy establishment_guard on public.vital_values using (establishment_id::text = ((select auth.jwt())->>'establishment_id')) with check (establishment_id::text = ((select auth.jwt())->>'establishment_id'));

alter policy establishment_guard on public.care_plans using (establishment_id::text = ((select auth.jwt())->>'establishment_id')) with check (establishment_id::text = ((select auth.jwt())->>'establishment_id'));

alter policy establishment_guard on public.clinical_notes using (establishment_id::text = ((select auth.jwt())->>'establishment_id')) with check (establishment_id::text = ((select auth.jwt())->>'establishment_id'));

alter policy establishment_guard on public.custom_field_values using (establishment_id::text = ((select auth.jwt())->>'establishment_id')) with check (establishment_id::text = ((select auth.jwt())->>'establishment_id'));

alter policy establishment_guard on public.exam_requests using (establishment_id::text = ((select auth.jwt())->>'establishment_id')) with check (establishment_id::text = ((select auth.jwt())->>'establishment_id'));

alter policy establishment_guard on public.exam_request_events using (establishment_id::text = ((select auth.jwt())->>'establishment_id')) with check (establishment_id::text = ((select auth.jwt())->>'establishment_id'));

alter policy establishment_guard on public.exam_results using (establishment_id::text = ((select auth.jwt())->>'establishment_id')) with check (establishment_id::text = ((select auth.jwt())->>'establishment_id'));

alter policy establishment_guard on public.exam_result_values using (establishment_id::text = ((select auth.jwt())->>'establishment_id')) with check (establishment_id::text = ((select auth.jwt())->>'establishment_id'));

alter policy establishment_guard on public.reminders using (establishment_id::text = ((select auth.jwt())->>'establishment_id')) with check (establishment_id::text = ((select auth.jwt())->>'establishment_id'));

alter policy establishment_guard on public.ops using (establishment_id::text = ((select auth.jwt())->>'establishment_id')) with check (establishment_id::text = ((select auth.jwt())->>'establishment_id'));

alter policy establishment_guard on public.record_access_logs using (establishment_id::text = ((select auth.jwt())->>'establishment_id')) with check (establishment_id::text = ((select auth.jwt())->>'establishment_id'));
