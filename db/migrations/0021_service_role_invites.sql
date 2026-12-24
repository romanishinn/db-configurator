-- The create-invite and accept-invite Edge Functions work on tables directly as service_role, and the project
-- gives that role no read or write by default ("permission denied for table invites"). Grant exactly what they use.
grant select, insert, update on public.invites to service_role;
grant select on public.discount_groups to service_role;
grant select, update on public.profiles to service_role;
