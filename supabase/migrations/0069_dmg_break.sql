-- 0069 (Nov 17 2026): DMG is on a break. Its morning message and weekly recap are off (Customers screen toggles), and
-- CEO check-ins skip paused businesses. Turn back on: set morning_message/weekly_recap true for destiny-os.
insert into os.growth_settings (business_id, morning_message, weekly_recap)
select id, false, false from os.businesses where slug = 'destiny-os'
on conflict (business_id) do update set morning_message = false, weekly_recap = false, updated_at = now();
do $d$ declare f text := pg_get_functiondef('os.ceo_cycle(text)'::regprocedure);
begin
  if f not like '%b.status not in (''archived'', ''paused'')%' then
    execute replace(f, $r$where b.status <> 'archived' loop$r$, $r$where b.status not in ('archived', 'paused') loop$r$);
  end if;
end $d$;
