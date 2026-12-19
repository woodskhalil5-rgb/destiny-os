-- 0072 (Dec 18 2026): Destiny Acquisitions: every email waits for Khalil. No bot approvals (agent_can_approve_after
-- removed) and no automatic routine sends (auto_send.routine off). The old 10-a-day limit only capped bot approvals,
-- so it goes too.
update os.business_config set config = config
  || jsonb_build_object('approvals', jsonb_build_object('email', '{}'::jsonb, 'offer', '{}'::jsonb))
  || jsonb_build_object('auto_send', jsonb_build_object('routine', 'off'))
where business_id = (select id from os.businesses where slug = 'acquisition') and active;
