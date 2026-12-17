-- À exécuter une seule fois dans l'éditeur SQL Supabase (https://app.supabase.com -> ton projet -> SQL Editor)
-- Met en place le système de comptage de votes indépendant du navigateur (webhook Kkiapay).

create table if not exists public.vote_transactions (
  id text primary key,
  team_id uuid not null references public.voting_teams(id),
  vote_count int not null check (vote_count > 0),
  amount int not null,
  kkiapay_transaction_id text,
  status text not null default 'pending' check (status in ('pending', 'success', 'failed')),
  created_at timestamptz not null default now(),
  processed_at timestamptz
);

create index if not exists vote_transactions_kkiapay_transaction_id_idx
  on public.vote_transactions (kkiapay_transaction_id);

create index if not exists vote_transactions_status_created_at_idx
  on public.vote_transactions (status, created_at desc);

alter table public.vote_transactions enable row level security;

drop policy if exists "public insert pending vote transaction" on public.vote_transactions;
create policy "public insert pending vote transaction"
  on public.vote_transactions
  for insert
  to anon
  with check (status = 'pending');

-- RPC appelée uniquement par le webhook serveur, après vérification du paiement auprès de KKiaPay.
-- La transition pending -> success est atomique : seul le premier appelant incrémente réellement,
-- ce qui empêche un double comptage si KKiaPay envoie le webhook plusieurs fois.
create or replace function public.confirm_vote_transaction(p_id text)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
declare
  v_team_id uuid;
  v_vote_count int;
begin
  update vote_transactions
    set status = 'success', processed_at = now()
    where id = p_id and status = 'pending'
    returning team_id, vote_count into v_team_id, v_vote_count;

  if v_team_id is null then
    return false;
  end if;

  update voting_teams set votes = votes + v_vote_count where id = v_team_id;
  return true;
end;
$$;

-- Seul le webhook serveur (service_role) peut confirmer un vote, après vérification du paiement.
revoke execute on function public.confirm_vote_transaction(text) from public, anon, authenticated;
grant execute on function public.confirm_vote_transaction(text) to service_role;

-- Le navigateur peut seulement lire le statut d'une transaction.
create or replace function public.get_vote_transaction_status(p_id text)
returns text
language sql
security definer
set search_path = public
stable
as $$
  select status from vote_transactions where id = p_id;
$$;

revoke execute on function public.get_vote_transaction_status(text) from public;
grant execute on function public.get_vote_transaction_status(text) to anon, authenticated, service_role;
