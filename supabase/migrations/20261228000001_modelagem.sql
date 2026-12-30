-- Etapa 1: tabelas, constraints, saldo e RLS.

create table public.produtos (
  id             bigint generated always as identity primary key,
  nome           text not null check (trim(nome) <> ''),
  codigo_barras  text unique check (codigo_barras <> '' and codigo_barras = trim(codigo_barras)),
  unidade        text not null check (unidade in ('un', 'kg', 'g', 'l', 'ml', 'm')),
  -- No Postgres, NaN é maior que qualquer número e passaria em ">= 0".
  preco_venda    numeric(12,2) not null check (preco_venda >= 0 and preco_venda <> 'NaN'),
  estoque_minimo numeric(12,3) not null default 0 check (estoque_minimo >= 0 and estoque_minimo <> 'NaN'),
  ativo          boolean not null default true,
  constraint produtos_minimo_inteiro_em_un check (unidade <> 'un' or estoque_minimo = trunc(estoque_minimo))
);

create table public.vendas (
  id          bigint generated always as identity primary key,
  total       numeric(14,2) not null check (total >= 0 and total <> 'NaN'),
  criado_em   timestamptz not null default now(),
  operador_id uuid not null references auth.users (id)
);

create table public.venda_itens (
  id             bigint generated always as identity primary key,
  venda_id       bigint not null references public.vendas (id),
  produto_id     bigint not null references public.produtos (id),
  quantidade     numeric(12,3) not null check (quantidade > 0 and quantidade <> 'NaN'),
  preco_unitario numeric(12,2) not null check (preco_unitario >= 0 and preco_unitario <> 'NaN'),
  unique (venda_id, produto_id)
);

create table public.movimentacoes (
  id             bigint generated always as identity primary key,
  produto_id     bigint not null references public.produtos (id),
  tipo           text not null check (tipo in ('entrada', 'venda', 'ajuste')),
  quantidade     numeric(12,3) not null check (quantidade <> 0 and quantidade <> 'NaN'),
  -- Entrada: custo pago. Venda: custo médio no momento (nulo se nunca houve entrada).
  custo_unitario numeric(12,4) check (custo_unitario >= 0 and custo_unitario <> 'NaN'),
  venda_id       bigint,
  motivo         text,
  data_movimento date not null default (now() at time zone 'America/Manaus')::date,
  criado_em      timestamptz not null default now(),

  -- Baixa de venda só existe para um item que está na venda.
  foreign key (venda_id, produto_id) references public.venda_itens (venda_id, produto_id),

  constraint movimentacoes_entrada check (
    tipo <> 'entrada' or (quantidade > 0 and custo_unitario is not null and venda_id is null)),
  constraint movimentacoes_venda check (
    tipo <> 'venda' or (quantidade < 0 and venda_id is not null)),
  constraint movimentacoes_ajuste check (
    tipo <> 'ajuste' or (coalesce(trim(motivo), '') <> '' and custo_unitario is null and venda_id is null))
);

-- Cada item de venda dá baixa uma única vez.
create unique index movimentacoes_baixa_unica on public.movimentacoes (venda_id, produto_id) where tipo = 'venda';
create index movimentacoes_produto on public.movimentacoes (produto_id, criado_em);
create index vendas_criado_em on public.vendas (criado_em);

-- Regras que dependem de duas tabelas, por isso triggers.
create function public.movimentacao_valida_unidade() returns trigger
language plpgsql set search_path = '' as $$
declare
  v_unidade text;
begin
  -- "for share" impede que a unidade mude enquanto a movimentação é gravada.
  select unidade into v_unidade from public.produtos where id = new.produto_id for share;
  if v_unidade = 'un' and new.quantidade <> trunc(new.quantidade) then
    raise exception 'Produto em "un" só aceita quantidade inteira.' using errcode = 'check_violation';
  end if;
  return new;
end $$;

create trigger movimentacao_valida_unidade before insert on public.movimentacoes
for each row execute function public.movimentacao_valida_unidade();

create function public.produto_trava_unidade() returns trigger
language plpgsql set search_path = '' as $$
begin
  if exists (select 1 from public.movimentacoes where produto_id = new.id) then
    raise exception 'A unidade não pode mudar depois que o produto tem movimentações.' using errcode = 'check_violation';
  end if;
  return new;
end $$;

create trigger produto_trava_unidade before update on public.produtos
for each row when (old.unidade is distinct from new.unidade)
execute function public.produto_trava_unidade();

-- Saldo: sempre a soma das movimentações. security_invoker faz a view respeitar a RLS.
create view public.saldos with (security_invoker = true) as
select p.id as produto_id, coalesce(sum(m.quantidade), 0) as saldo
from public.produtos p
left join public.movimentacoes m on m.produto_id = p.id
group by p.id;

-- Permissões. O Supabase pode conceder tudo por padrão, então zera antes de conceder.
revoke all on public.produtos, public.vendas, public.venda_itens, public.movimentacoes, public.saldos
  from anon, authenticated;
grant select on public.produtos, public.vendas, public.venda_itens, public.movimentacoes, public.saldos
  to authenticated;
grant insert (nome, codigo_barras, unidade, preco_venda, estoque_minimo, ativo),
      update (nome, codigo_barras, unidade, preco_venda, estoque_minimo, ativo)
  on public.produtos to authenticated;

alter table public.produtos      enable row level security;
alter table public.vendas        enable row level security;
alter table public.venda_itens   enable row level security;
alter table public.movimentacoes enable row level security;

create policy produtos_ler       on public.produtos      for select to authenticated using (true);
create policy produtos_criar     on public.produtos      for insert to authenticated with check (true);
create policy produtos_editar    on public.produtos      for update to authenticated using (true) with check (true);
create policy vendas_ler         on public.vendas        for select to authenticated using (true);
create policy venda_itens_ler    on public.venda_itens   for select to authenticated using (true);
create policy movimentacoes_ler  on public.movimentacoes for select to authenticated using (true);
-- Sem política de escrita em vendas, venda_itens e movimentacoes: só as funções do banco gravam.
