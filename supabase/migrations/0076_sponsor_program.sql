-- 0076 (Dec 22 2026): free in-house sponsor program for Destiny Acquisitions. People with poor credit sign up at /sponsors,
-- get a step-by-step credit-building plan at /credit/<data.credit_token> (served by os-dealpage ?c=), and the team checks in
-- until they reach the owner's credit target. Free education only: they do every step themselves.
do $m$
declare bid uuid := (select id from os.businesses where slug = 'acquisition');
  prog text := $s$SPONSOR PROGRAM (from the owner; free; helps people with poor credit build it so they can become our in-house sponsors):
1. SIGN-UPS: people join at https://app.destinymarketinggroup.com/sponsors. Those arrive as inquiries starting "SPONSOR PROGRAM SIGN-UP". @demarcus turns each into a "sponsor" record (title = their full name; data: email, phone, score_start, issues, income, notes) and marks the inquiry handled. A plan link token (data.credit_token) is made automatically.
2. PLAN: @emily builds the plan from what they told us: data.score_target (the owner's sponsor credit target; if it isn't in the notebook yet, @demarcus asks the owner once and saves it there), data.target_date (a realistic estimate), data.credit_steps (5 to 12 short, plain steps in order, fitted to what's hurting their score), data.next_checkin (about 30 days out), data.credit_updated (today). Then set status "plan sent".
   Steps come only from standard free education: get the free reports at annualcreditreport.com; dispute real errors themselves with the bureaus; pay every bill on time (autopay); get card balances under 30%, then under 10%; don't close old cards; limit new applications; consider a secured card or a credit-builder loan; ask a trusted family member about being added as an authorized user; ask collectors about pay-for-delete or settle in writing; keep 2 to 3 accounts active and paid in full.
3. SEND: @kole emails them their plan link https://app.destinymarketinggroup.com/credit/<data.credit_token> with a short, warm note (approval first). After that, set status "building".
4. CHECK-INS: on data.next_checkin, @kole emails a short check-in asking for their current score and how the steps are going (approval first). When they reply, @emily updates data.score_now, adjusts data.credit_steps, sets the next check-in and data.credit_updated. Stop on a no or if they ask to stop (status "inactive").
5. QUALIFIED: when data.score_now reaches data.score_target, set status "qualified" and @demarcus tells the owner (name, score, contact) so the owner decides next steps.
RULES: the program is free; never charge or ask for payment. Never promise results or a score. Never ask for or accept Social Security numbers, credit reports, account numbers or logins. Never contact the credit bureaus or creditors for them or dispute on their behalf: they do every step themselves. Never recommend paid credit repair companies.$s$;
begin
  update os.business_config set config = jsonb_set(config, '{record_types}', coalesce(config->'record_types', '{}'::jsonb)
    || jsonb_build_object('sponsor', jsonb_build_object('stages', jsonb_build_array('new', 'plan sent', 'building', 'qualified', 'inactive'),
        'description', 'a sponsor-program member building their credit: score now, target, steps, check-ins')))
  where business_id = bid and active;
  update os.business_agents set role_instructions = role_instructions || E'\n\n' || prog
  where business_id = bid and slot in ('analysis', 'production', 'coordination')
    and role_instructions not like '%SPONSOR PROGRAM (from the owner%';
end $m$;

-- Every sponsor record in Destiny Acquisitions gets a private plan-link token.
create or replace function os.sponsor_token() returns trigger language plpgsql security definer set search_path = os as $$
begin
  if new.type = 'sponsor' and coalesce(new.data->>'credit_token', '') = ''
     and exists (select 1 from os.businesses where id = new.business_id and slug = 'acquisition') then
    new.data := coalesce(new.data, '{}'::jsonb) || jsonb_build_object('credit_token', encode(extensions.gen_random_bytes(16), 'hex'));
  end if;
  return new;
end $$;
revoke all on function os.sponsor_token() from public, anon, authenticated;
drop trigger if exists sponsor_token on os.records;
create trigger sponsor_token before insert or update on os.records for each row execute function os.sponsor_token();
