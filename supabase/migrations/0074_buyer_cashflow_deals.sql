-- 0074 (Dec 19 2026): Destiny Acquisitions finds each closed buyer a positive cash-flow seller-financed rental to cover the
-- gap on their first house (CASH-FLOW DEALS FOR OUR BUYERS in the research, analysis, production and coordination
-- instructions), started by a trigger when a buyer record becomes "closed". Applied by hand in the session.
create or replace function os.buyer_closed() returns trigger language plpgsql security definer set search_path = os as $$
begin
  if new.type = 'buyer' and new.status = 'closed' and coalesce(old.status, '') <> 'closed'
     and exists (select 1 from os.businesses where id = new.business_id and slug = 'acquisition') then
    new.data := coalesce(new.data, '{}'::jsonb) || jsonb_build_object('needs_cashflow_deal', true);
    insert into os.messages (business_id, sender, body, status) values (new.business_id, 'system',
      '@demarcus Buyer #' || new.id || ' (' || new.title || ') closed. Start CASH-FLOW DEALS FOR OUR BUYERS for them: save data.first_house_gap, then @james looks for positive cash-flow seller-financed rentals in their areas.', 'queued');
  end if;
  return new;
end $$;
revoke all on function os.buyer_closed() from public, anon, authenticated;
drop trigger if exists buyer_closed on os.records;
create trigger buyer_closed before update of status on os.records for each row execute function os.buyer_closed();
