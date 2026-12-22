-- 0075 (Dec 21 2026): owner-approved optimizations for Destiny Acquisitions: seller yes-rate, buyer demand, refi safety.
do $m$
declare bid uuid := (select id from os.businesses where slug = 'acquisition');
  opt text := $s$OPTIMIZATIONS (from the owner):
SELLERS (more yeses)
- @james: rank listings first that are 60+ days on market, have price cuts, were relisted or expired, are tired-landlord rentals, estates, or out-of-state owners. Save data.motivation with the reason.
- @kole: in agent emails lead with the agent's full commission paid at closing and the price over asking. For the seller, mention the installment-sale tax benefit (capital gains spread over years) and the steady monthly income. If a seller hesitates over the length, offer a 5 to 7 year balloon option. Follow up 3 to 5 times per agent (every follow-up waits for the owner's approval) and stop on a no.
- Never mention lenders, refinancing or DSCR in any outreach.
BUYERS (more demand)
- Grow the buyer list before deals are under contract: @grayson posts buyers-list and co-signers-list sign-up posts (approval first) with https://app.destinymarketinggroup.com/buyers and https://app.destinymarketinggroup.com/cosigners.
- Pitch the bundle: house one plus the cash-flow second deal, showing the combined monthly number. @emily saves data.bundle_monthly (house one gap + second deal cash flow) when a second deal is known.
- Target buyers who don't need day-one cash flow: appreciation and tax write-off buyers, higher earners.
- @emily notes where mid-term rental or rent-by-the-room is legal for the town and what it would do to the monthly gap (data.gap_options).
REFI (make sure it works)
- @emily, before an offer goes out: run comps and save data.arv (after-repair value, marked sourced or estimated). Only pass the house if data.arv supports asking + $100k; otherwise mark it "dead" with dead_reason "value doesn't support price".
- @demarcus, before closing: confirm a refi lender is lined up and save data.refi_lender_rules (seasoning months, appraisal rules). This stays internal.
- Before the refi: list the light rehab and staging that would help the appraisal (data.pre_refi_work) and keep a clean rent history.
- Balloon date (if any) is at least 12 months after data.refi_date.
TRACKING
- @nora tracks for every deal: agents contacted, replies, yeses, days from contract to committed buyer, refi result. Weekly line in the notebook: yes-rate, average days to buyer, refis done vs planned.$s$;
begin
  update os.business_agents set role_instructions = role_instructions || E'\n\n' || opt
  where business_id = bid and slot in ('research', 'analysis', 'production', 'coordination', 'finance', 'media')
    and role_instructions not like '%OPTIMIZATIONS (from the owner)%';
end $m$;
