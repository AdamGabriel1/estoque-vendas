-- Etapa 2: registro de entrada.
create function public.registrar_entrada(
  p_produto_id bigint, p_quantidade numeric, p_custo_unitario numeric,
  p_data date default null, p_observacao text default null
) returns bigint
language plpgsql security definer set search_path = '' as $$
declare
  v_hoje date := (now() at time zone 'America/Manaus')::date;
  v_ativo boolean;
  v_id bigint;
begin
  if p_quantidade is null or p_quantidade = 'NaN' or p_quantidade <= 0 or p_quantidade <> round(p_quantidade, 3) then
    raise exception 'A quantidade deve ser maior que zero e ter no máximo 3 casas decimais.';
  end if;
  if p_custo_unitario is null or p_custo_unitario = 'NaN' or p_custo_unitario < 0 then
    raise exception 'Informe um custo unitário igual ou maior que zero.';
  end if;
  if p_data > v_hoje then
    raise exception 'A data da entrada não pode ser futura.';
  end if;

  select ativo into v_ativo from public.produtos where id = p_produto_id for update;
  if not found then raise exception 'Produto não encontrado.'; end if;
  if not v_ativo then raise exception 'Produto inativo não recebe entrada.'; end if;

  insert into public.movimentacoes (produto_id, tipo, quantidade, custo_unitario, motivo, data_movimento)
  values (p_produto_id, 'entrada', p_quantidade, p_custo_unitario, nullif(trim(p_observacao), ''), coalesce(p_data, v_hoje))
  returning id into v_id;
  return v_id;
end $$;

revoke execute on function public.registrar_entrada from public, anon;
grant execute on function public.registrar_entrada to authenticated;
