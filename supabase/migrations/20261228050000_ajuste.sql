-- Etapa 5: ajuste manual pela diferença (+2, -3). Vale também para produto inativo,
-- para permitir zerar o saldo dele.
create function public.registrar_ajuste(p_produto_id bigint, p_quantidade numeric, p_motivo text) returns bigint
language plpgsql security definer set search_path = '' as $$
declare
  v_nome text;
  v_unidade text;
  v_saldo numeric;
  v_id bigint;
begin
  if p_quantidade is null or p_quantidade = 'NaN' or p_quantidade = 0 or p_quantidade <> round(p_quantidade, 3) then
    raise exception 'A diferença deve ser diferente de zero e ter no máximo 3 casas decimais.';
  end if;
  if coalesce(trim(p_motivo), '') = '' then
    raise exception 'Informe o motivo do ajuste.';
  end if;

  -- Mesma trava da venda: ajuste e venda simultâneos não se atropelam.
  select nome, unidade into v_nome, v_unidade from public.produtos where id = p_produto_id for update;
  if not found then raise exception 'Produto não encontrado.'; end if;

  select coalesce(sum(quantidade), 0) into v_saldo from public.movimentacoes where produto_id = p_produto_id;
  if v_saldo + p_quantidade < 0 then
    raise exception 'O ajuste deixaria "%" com estoque negativo: disponível % %.',
      v_nome, replace(trim_scale(v_saldo)::text, '.', ','), v_unidade;
  end if;

  insert into public.movimentacoes (produto_id, tipo, quantidade, motivo)
  values (p_produto_id, 'ajuste', p_quantidade, trim(p_motivo))
  returning id into v_id;
  return v_id;
end $$;

revoke execute on function public.registrar_ajuste from public, anon;
grant execute on function public.registrar_ajuste to authenticated;
