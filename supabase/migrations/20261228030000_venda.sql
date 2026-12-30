-- Etapa 3: venda, itens e baixa em uma única transação.
-- p_itens: [{"produto_id": 1, "quantidade": 2}, ...]. O preço vem sempre do cadastro.
create function public.registrar_venda(p_itens jsonb) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare
  v_venda_id bigint;
  v_total numeric := 0;
  v_saldo numeric;
  v_custo numeric;
  v_ids bigint[];
  r record;
begin
  if p_itens is null or jsonb_typeof(p_itens) <> 'array' or jsonb_array_length(p_itens) = 0 then
    raise exception 'A venda precisa de pelo menos um produto.';
  end if;
  if exists (
    select 1 from jsonb_to_recordset(p_itens) as i(produto_id bigint, quantidade numeric)
    where i.produto_id is null or i.quantidade is null or i.quantidade = 'NaN'
       or i.quantidade <= 0 or i.quantidade <> round(i.quantidade, 3)
  ) then
    raise exception 'Cada linha precisa de um produto e de uma quantidade maior que zero, com no máximo 3 casas decimais.';
  end if;

  -- Trava os produtos antes de ler o saldo: a segunda venda espera a primeira terminar.
  -- A ordem fixa por id evita deadlock entre vendas com os mesmos produtos.
  select array_agg(distinct i.produto_id) into v_ids
  from jsonb_to_recordset(p_itens) as i(produto_id bigint);
  perform 1 from public.produtos where id = any (v_ids) order by id for update;

  insert into public.vendas (total, operador_id) values (0, auth.uid()) returning id into v_venda_id;

  for r in
    select i.produto_id, i.quantidade, p.id, p.nome, p.unidade, p.preco_venda, p.ativo
    from (
      select x.produto_id, sum(x.quantidade) as quantidade
      from jsonb_to_recordset(p_itens) as x(produto_id bigint, quantidade numeric)
      group by x.produto_id
    ) i
    left join public.produtos p on p.id = i.produto_id
    order by i.produto_id
  loop
    if r.id is null then raise exception 'Produto não encontrado.'; end if;
    if not r.ativo then raise exception 'O produto "%" está inativo e não pode ser vendido.', r.nome; end if;

    select coalesce(sum(quantidade), 0),
           sum(quantidade * custo_unitario) filter (where tipo = 'entrada')
             / sum(quantidade) filter (where tipo = 'entrada')
      into v_saldo, v_custo
      from public.movimentacoes where produto_id = r.produto_id;

    if r.quantidade > v_saldo then
      raise exception 'Estoque insuficiente de "%": disponível % %, pedido % %.',
        r.nome, replace(trim_scale(v_saldo)::text, '.', ','), r.unidade,
        replace(trim_scale(r.quantidade)::text, '.', ','), r.unidade;
    end if;

    insert into public.venda_itens (venda_id, produto_id, quantidade, preco_unitario)
    values (v_venda_id, r.produto_id, r.quantidade, r.preco_venda);
    insert into public.movimentacoes (produto_id, tipo, quantidade, custo_unitario, venda_id)
    values (r.produto_id, 'venda', -r.quantidade, v_custo, v_venda_id);
    v_total := v_total + round(r.quantidade * r.preco_venda, 2);
  end loop;

  update public.vendas set total = v_total where id = v_venda_id;
  return jsonb_build_object('id', v_venda_id, 'total', v_total);
end $$;

revoke execute on function public.registrar_venda from public, anon;
grant execute on function public.registrar_venda to authenticated;
