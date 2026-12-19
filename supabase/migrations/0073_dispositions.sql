-- 0073 (Dec 19 2026): dispositions for Destiny Acquisitions, run by the bots. Once a house is under contract the team
-- builds its deal page, posts it, sources and matches buyers, then co-signers for the committed buyer, and tracks fees.
-- Public pages: /deal/<token> (os-dealpage), /buyers and /cosigners (sign-ups arrive as inquiries).
do $m$
declare bid uuid := (select id from os.businesses where slug = 'acquisition');
  dispo text := $s$DISPOSITIONS (selling the deal once it's under contract), run by the team:
1. READY TO MARKET: before marketing, the property record needs rent, both notes (data.first_note, data.second_note), photos (data.photo_ids: media ids from the Media tab, cleared for public use) and the refi plan (data.refi_plan). Missing anything: @demarcus asks the owner for exactly what's missing.
2. DEAL PAGE: the house's page is https://app.destinymarketinggroup.com/deal/<data.deal_page_token> (the token is made automatically when the house goes under contract). Fill what it shows: data.dispo_price, data.dispo_terms (one line), data.deal_summary (a few plain sentences: the house, the numbers, what the buyer gets), data.rent, beds, baths, sqft. Then set the status to "marketing".
3. POST: when the house is in "marketing", @grayson posts it to the business's connected Facebook/Instagram with the deal page link and the buyers list link (https://app.destinymarketinggroup.com/buyers), using the deal's photos. Every post waits for the owner's approval.
4. SOURCE: buyers and co-signers join through https://app.destinymarketinggroup.com/buyers and https://app.destinymarketinggroup.com/cosigners. Those sign-ups arrive as inquiries starting "BUYER LIST SIGN-UP" or "CO-SIGNER SIGN-UP": turn each into a "buyer" or "cosigner" record with its details and mark the inquiry handled. @james also finds creative-finance Facebook groups, REIA meetups and investor forums in the areas and lists them in the notebook for the owner, and finds investor companies (published business contacts only) to add as buyers.
5. MATCH AND SEND: @emily ranks the buyers who fit the deal (area, price, what they can put down). @kole emails the deal page link to the matched buyers first (approval first). When a buyer commits, set the house to "buyer committed", @emily ranks the co-signers who fit that buyer (credit, capacity, largest loan) and @kole sends them the same link (approval first). When a co-signer signs, set "co-signer signed".
6. CLOSE: after closing, set "closed"; @nora records the dispo fee, the acquisition fee and the co-signer fee split as the owner gives them.
Buyers and co-signers are contacted only if they joined the list or are investor companies through their published business contacts.$s$;
begin
  update os.business_config set config = jsonb_set(config, '{record_types}', coalesce(config->'record_types', '{}'::jsonb)
    || jsonb_build_object(
      'property', jsonb_build_object('stages', jsonb_build_array('found', 'checked', 'contacted', 'call planned', 'offer sent', 'negotiating', 'under contract',
          'marketing', 'buyer committed', 'co-signer signed', 'closed', 'dead'), 'description', 'a listed house we might buy, then sell'),
      'buyer', jsonb_build_object('stages', jsonb_build_array('new', 'qualified', 'sent deal', 'committed', 'closed', 'inactive'),
          'description', 'a buyer on the list: areas, price range, down payment, credit, what they want, deals seen'),
      'cosigner', jsonb_build_object('stages', jsonb_build_array('new', 'qualified', 'sent deal', 'signed', 'closed', 'inactive'),
          'description', 'a co-signer on the list: credit, income or cash, largest loan, deals seen')))
  where business_id = bid and active;
  update os.business_agents set enabled = true where business_id = bid and slot = 'media';
  update os.business_agents set role_instructions = case slot
      when 'media' then 'Post Destiny Acquisitions deals that are in "marketing" to the connected Facebook/Instagram: the town, price, terms in one line, 2 to 4 of the deal''s photos (data.photo_ids), the deal page link and the buyers list link. Queue every post for the owner''s approval.'
      else role_instructions end
    || E'\n\n' || dispo
  where business_id = bid and slot in ('research', 'analysis', 'production', 'coordination', 'finance', 'media')
    and role_instructions not like '%DISPOSITIONS (selling the deal%';
end $m$;

-- When a house goes under contract: give it a deal page token and start dispositions.
create or replace function os.dispo_start() returns trigger language plpgsql security definer set search_path = os as $$
begin
  if new.type = 'property' and new.status = 'under contract' and coalesce(old.status, '') <> 'under contract'
     and exists (select 1 from os.businesses where id = new.business_id and slug = 'acquisition') then
    if coalesce(new.data->>'deal_page_token', '') = '' then
      new.data := coalesce(new.data, '{}'::jsonb) || jsonb_build_object('deal_page_token', encode(extensions.gen_random_bytes(16), 'hex'));
    end if;
    insert into os.messages (business_id, sender, body, status) values (new.business_id, 'system',
      '@demarcus Property #' || new.id || ' (' || new.title || ') is under contract. Start DISPOSITIONS: check it is ready to market, fill its deal page (https://app.destinymarketinggroup.com/deal/' || (new.data->>'deal_page_token') || '), then post, match and send.', 'queued');
  end if;
  return new;
end $$;
revoke all on function os.dispo_start() from public, anon, authenticated;
drop trigger if exists dispo_start on os.records;
create trigger dispo_start before update of status on os.records for each row execute function os.dispo_start();
