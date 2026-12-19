-- 0070 (Dec 18 2026): Destiny Acquisitions back on (Khalil's own buying business) with his strategy, written in exactly.
do $m$
declare bid uuid := (select id from os.businesses where slug = 'acquisition');
  strat text := $s$BUYING STRATEGY (from the owner; follow it exactly; never change, question or add to it):
- Target: listed houses where the seller has at least 65% equity and has owned the house at least 2 years.
- Offer: the asking price plus $100,000.
- Down payment: 25% of the offer price.
- The rest is seller financing with interest-only monthly payments at an amount agreed with the seller.
- How the deal is funded stays internal: never mention lenders, loans, DSCR, transactional funding or where the down payment comes from in any email, call plan or post.

SCREEN FIRST, BEFORE ANY OUTREACH: a house must pass both checks.
1. Ownership 2+ years: the last sale (deed) date from public county records or the NJ property tax record. Save data.owned_since.
2. Equity 65%+: equity_pct = (list price - what the seller still owes) / list price. Use open mortgages recorded with the county as the estimate of what is owed (data.est_payoff); mark it estimated. If records are unclear, the call plan asks the listing agent "Does the seller have a mortgage, and roughly what is owed?"
A house that fails either check is "dead" (say which check in data.dead_reason). A house that can't be checked yet is "checked" with data.screen = "confirm with agent".

OFFER NUMBERS on every passing house: data.offer_price = list_price + 100000; data.down_payment = 25% of offer_price; data.payment_type = "interest-only"; data.monthly_payment = the agreed amount (blank until agreed with the seller).

WHO WE CONTACT: listing agents only, through their published business email and phone, about their own listings. Never homeowners, never bought or scraped lists, no texts.$s$;
begin
  update os.businesses set status = 'live', monthly_budget_usd = 100 where id = bid;
  update os.business_config set config = config
    || jsonb_build_object(
      'kind', 'acquisitions', 'call_sheet', 'own_phone', 'call_sheet_country', '1',
      'owner', jsonb_build_object('name', 'Khalil Woods', 'email', 'admin@destinymarketinggroup.com'),
      'mission', 'Destiny Acquisitions buys listed houses through their listing agents: houses where the seller has at least 65% equity and has owned at least 2 years, with an offer of the asking price plus $100,000, 25% down and seller financing on interest-only monthly payments.',
      'facts', E'- Buyer: Destiny Acquisitions (Khalil Woods).\n- Areas: New Jersey, Delaware and Pennsylvania.\n- Buys listed single-family and small multi-family houses through the listing agent.\n- Offer: asking price + $100,000; 25% down; seller financing, interest-only monthly payments at an agreed amount.\n- Seller must have 65%+ equity and 2+ years of ownership.',
      'rules', E'- Every email and call plan waits for the owner''s approval.\n- Never invent numbers: mark every figure as sourced or estimated, with its source.\n- Never promise a closing date.\n- Tone: short, direct, professional.\n\n' || strat,
      'record_types', jsonb_build_object(
        'property', jsonb_build_object('stages', jsonb_build_array('found', 'checked', 'contacted', 'call planned', 'offer sent', 'negotiating', 'under contract', 'closed', 'dead'),
          'description', 'a listed house we might buy'),
        'agent_contact', jsonb_build_object('stages', jsonb_build_array('found', 'contacted', 'relationship'), 'description', 'a listing agent worth knowing')))
  where business_id = bid and active;

  update os.business_agents set enabled = (slot in ('research', 'analysis', 'production', 'coordination', 'finance')),
    role_instructions = case slot
      when 'research' then 'Each run, find 6 to 8 active listings (single-family and small multi-family) in New Jersey, Delaware and Pennsylvania and save each as a property record (title = street address, town) with list_price, beds, baths, days_on_market, link, agent_name, agent_phone, agent_email (published business contacts only) and source. For each, pull the last sale date and any open recorded mortgages from public county records or the property tax record, saved as owned_since and est_payoff with the source. Hand the batch to @emily.'
      when 'analysis' then 'Screen every new property before anything else: ownership 2+ years and equity 65%+ (see BUYING STRATEGY). Save owned_since, est_payoff and equity_pct, each marked sourced or estimated. Fails = "dead" with dead_reason. Passes = "checked" with offer_price, down_payment and payment_type filled in, then hand to @kole. Unclear = "checked" with screen "confirm with agent" and hand to @kole for a call plan.'
      when 'production' then 'For each checked property, write a short email to the listing agent: we would like to offer [offer_price] (their asking price plus $100,000), with 25% down ([down_payment]) at closing and the balance seller-financed with interest-only monthly payments at an amount we agree with the seller; ask whether the seller is open to it and the best time to talk. Nothing else about how we buy. Queue it with request_approval and set "contacted" once approved. When a call is the next step (or the screen says confirm with agent), write a call plan in data.call_plan and set "call planned".'
      when 'coordination' then 'Run the pipeline: @james keeps it full, @emily screens, @kole writes. Follow up agent emails after 2 and 5 days (approval first). Tell the owner the moment an agent says the seller is open to terms. Daily report: found / passed the screen / emailed / replies / negotiating / under contract.'
      when 'finance' then 'Track each deal the owner reports: offer price, down payment, agreed monthly payment, closing date and the escrow instructions notes the owner gives. Record what the owner reports at closing. Never estimate or comment on deal economics.'
      else role_instructions
    end || case when slot in ('research', 'analysis', 'production', 'coordination', 'finance') then E'\n\n' || strat else '' end
  where business_id = bid and slot <> 'executive';
end $m$;
