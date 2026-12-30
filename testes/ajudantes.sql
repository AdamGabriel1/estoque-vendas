-- Falha o comando se ele NÃO der exatamente o erro esperado.
create function pg_temp.espera_erro(descricao text, comando text, codigo text) returns void
language plpgsql as $$
begin
  begin
    execute comando;
  exception when others then
    if sqlstate = codigo then raise notice 'ok: %', descricao; return; end if;
    raise exception 'FALHOU: % (esperado %, veio % %)', descricao, codigo, sqlstate, sqlerrm;
  end;
  raise exception 'FALHOU: % (o comando foi aceito)', descricao;
end $$;

create function pg_temp.confere(descricao text, condicao boolean) returns void
language plpgsql as $$
begin
  if condicao is not true then raise exception 'FALHOU: %', descricao; end if;
  raise notice 'ok: %', descricao;
end $$;

-- Entra como operador logado até o fim da transação.
create function pg_temp.entrar() returns void language sql as $$
  select set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-000000000001', true), set_config('role', 'authenticated', true);
$$;

create function pg_temp.produto(p text) returns bigint language sql as $$ select id from public.produtos where nome = p $$;
create function pg_temp.saldo(p text) returns numeric language sql as $$ select saldo from public.saldos where produto_id = pg_temp.produto(p) $$;
-- Monta os itens da venda: itens('Arroz', 2, 'Queijo', 0.5)
create function pg_temp.itens(variadic a text[]) returns jsonb language sql as $$
  select jsonb_agg(jsonb_build_object('produto_id', pg_temp.produto(a[i]), 'quantidade', a[i + 1]::numeric))
  from generate_series(1, array_length(a, 1), 2) i;
$$;
-- Impressão digital de tudo o que uma venda ou ajuste grava.
create function pg_temp.retrato() returns text language sql as $$
  select md5(concat(
    (select json_agg(v order by id) from public.vendas v),
    (select json_agg(i order by id) from public.venda_itens i),
    (select json_agg(m order by id) from public.movimentacoes m)));
$$;
