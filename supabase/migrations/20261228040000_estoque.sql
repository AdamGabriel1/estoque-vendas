-- Etapa 4: estoque atual com alerta de mínimo.
create view public.estoque with (security_invoker = true) as
select p.*, s.saldo, s.saldo < p.estoque_minimo as abaixo_do_minimo
from public.produtos p
join public.saldos s on s.produto_id = p.id;

revoke all on public.estoque from anon, authenticated;
grant select on public.estoque to authenticated;
