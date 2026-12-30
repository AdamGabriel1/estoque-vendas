-- Etapa 6: vendas por período, com os dias no fuso de Manaus e as duas datas incluídas.
-- Venda sem custo conhecido fica fora do lucro e é sinalizada em "sem_custo".
create function public.relatorio_vendas(p_inicio date, p_fim date) returns jsonb
language plpgsql stable set search_path = '' as $$
declare
  v_de timestamptz := p_inicio::timestamp at time zone 'America/Manaus';
  v_ate timestamptz := (p_fim + 1)::timestamp at time zone 'America/Manaus';
  v_produtos jsonb;
begin
  if p_inicio is null or p_fim is null or p_inicio > p_fim then
    raise exception 'Informe um período válido: a data inicial não pode ser depois da final.';
  end if;

  select coalesce(jsonb_agg(to_jsonb(t) order by t.total desc, t.nome), '[]') into v_produtos
  from (
    select p.id as produto_id, p.nome, p.unidade,
           sum(i.quantidade) as quantidade,
           sum(round(i.quantidade * i.preco_unitario, 2)) as total,
           sum(round(i.quantidade * i.preco_unitario, 2) - round(i.quantidade * m.custo_unitario, 2)) as lucro,
           bool_or(m.custo_unitario is null) as sem_custo
    from public.vendas v
    join public.venda_itens i on i.venda_id = v.id
    join public.produtos p on p.id = i.produto_id
    join public.movimentacoes m on m.venda_id = i.venda_id and m.produto_id = i.produto_id and m.tipo = 'venda'
    where v.criado_em >= v_de and v.criado_em < v_ate
    group by p.id
  ) t;

  return (
    select jsonb_build_object(
      'vendas', count(*),
      'total', coalesce(sum(v.total), 0),
      'lucro', (select coalesce(sum((x ->> 'lucro')::numeric), 0) from jsonb_array_elements(v_produtos) x),
      'sem_custo', (select coalesce(bool_or((x ->> 'sem_custo')::boolean), false) from jsonb_array_elements(v_produtos) x),
      'produtos', v_produtos)
    from public.vendas v
    where v.criado_em >= v_de and v.criado_em < v_ate
  );
end $$;

revoke execute on function public.relatorio_vendas from public, anon;
grant execute on function public.relatorio_vendas to authenticated;
