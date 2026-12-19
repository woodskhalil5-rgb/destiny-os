-- 0071 (Dec 18 2026): everything but Destiny Acquisitions is paused at Khalil's request: JHP, Bid Desk, DMG Nigeria and
-- HQ set to paused, their morning and weekly emails off, and the bid, HQ scoreboard and JHP sync jobs switched off.
update os.businesses set status = 'paused' where slug in ('jhp', 'bid-desk', 'dmg-nigeria', 'destiny-hq') and status = 'live';
insert into os.growth_settings (business_id, morning_message, weekly_recap)
select id, false, false from os.businesses where slug in ('jhp', 'bid-desk', 'dmg-nigeria', 'destiny-hq')
on conflict (business_id) do update set morning_message = false, weekly_recap = false, updated_at = now();
select cron.alter_job(jobid, active := false) from cron.job
 where jobname in ('os-bids-collect', 'os-bid-digest', 'os-hq-scoreboard', 'jhp-sync-request', 'jhp-sync-import');
