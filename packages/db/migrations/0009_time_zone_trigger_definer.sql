-- 0009: fix "permission denied for schema app" when saving settings.
--
-- 0005's trigger function app.enforce_valid_time_zone() ran with the caller's
-- rights. Signed-in users (role `authenticated`) have no USAGE on the private
-- `app` schema, so every insert/update of user_settings.time_zone failed,
-- which broke onboarding ("Plant my tree") and Settings.
--
-- Run it as the owner instead (security definer), with an empty search_path
-- and fully qualified names, like the other app.* functions. It only reads
-- NEW.time_zone, so it grants the caller nothing.
--
-- Idempotent: safe to run more than once.

create or replace function app.enforce_valid_time_zone() returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not app.is_valid_time_zone(new.time_zone) then
    raise exception 'invalid time zone: %', new.time_zone
      using errcode = 'invalid_parameter_value',
            hint = 'Use an IANA name such as Asia/Kathmandu.';
  end if;
  return new;
end $$;
