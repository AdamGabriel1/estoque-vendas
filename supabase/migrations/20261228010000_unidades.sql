-- Etapa 1 (revisão): a lista de unidades vira tabela.
-- Para incluir outra: insert into public.unidades values ('cx', true);
create table public.unidades (
  sigla   text primary key check (trim(sigla) <> ''),
  inteira boolean not null -- true: só aceita quantidade inteira
);
insert into public.unidades values
  ('un', true), ('kg', false), ('g', false), ('l', false), ('ml', false), ('m', false);

revoke all on public.unidades from anon, authenticated;
grant select on public.unidades to authenticated;
alter table public.unidades enable row level security;
create policy unidades_ler on public.unidades for select to authenticated using (true);

alter table public.produtos
  drop constraint produtos_unidade_check,
  drop constraint produtos_minimo_inteiro_em_un,
  add constraint produtos_unidade_fk foreign key (unidade) references public.unidades (sigla);

create or replace function public.movimentacao_valida_unidade() returns trigger
language plpgsql set search_path = '' as $$
declare
  v_unidade text;
begin
  -- "for share" impede que a unidade mude enquanto a movimentação é gravada.
  select unidade into v_unidade from public.produtos where id = new.produto_id for share;
  if new.quantidade <> trunc(new.quantidade)
     and (select inteira from public.unidades where sigla = v_unidade) then
    raise exception 'Produto em "%" só aceita quantidade inteira.', v_unidade using errcode = 'check_violation';
  end if;
  return new;
end $$;

create function public.produto_valida_minimo() returns trigger
language plpgsql set search_path = '' as $$
begin
  if new.estoque_minimo <> trunc(new.estoque_minimo)
     and (select inteira from public.unidades where sigla = new.unidade) then
    raise exception 'O estoque mínimo em "%" precisa ser inteiro.', new.unidade using errcode = 'check_violation';
  end if;
  return new;
end $$;

create trigger produto_valida_minimo before insert or update on public.produtos
for each row execute function public.produto_valida_minimo();
