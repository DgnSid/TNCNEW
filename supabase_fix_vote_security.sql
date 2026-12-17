-- Correctif de sécurité du vote payant — à exécuter UNE fois dans l'éditeur SQL Supabase.
--
-- Problème : confirm_vote_transaction était exécutable par "anon". N'importe quel visiteur
-- pouvait créer une transaction "pending" puis la confirmer lui-même, sans payer.
-- Correctif : seul le webhook serveur (service_role), qui vérifie le paiement auprès de
-- KKiaPay, peut confirmer un vote. Le navigateur peut seulement lire le statut.

revoke execute on function public.confirm_vote_transaction(text) from public, anon, authenticated;
grant execute on function public.confirm_vote_transaction(text) to service_role;

-- Lecture du statut d'une transaction (pending / success / failed) pour le navigateur.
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
