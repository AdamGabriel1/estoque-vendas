\i testes/ajudantes.sql
begin;
select pg_temp.entrar();
insert into produtos (nome, unidade, preco_venda, ativo) values ('Arroz', 'un', 9, true), ('Queijo', 'kg', 45.90, true), ('Brinde', 'un', 2, true), ('Velho', 'un', 1, false);
select registrar_entrada(pg_temp.produto('Arroz'), 10, 5);
select registrar_entrada(pg_temp.produto('Arroz'), 10, 6);
select registrar_entrada(pg_temp.produto('Queijo'), 2, 30);

create temp table v on commit drop as select registrar_venda(pg_temp.itens('Arroz', '3', 'Queijo', '0.355')) as r;
select pg_temp.confere('saldo cai exatamente o que foi vendido', pg_temp.saldo('Arroz') = 17 and pg_temp.saldo('Queijo') = 1.645);
select pg_temp.confere('total = 27,00 + 16,29 (linha arredondada)', (select (r ->> 'total')::numeric = 43.29 from v));
select pg_temp.confere('total gravado e operador da sessão', (select total = 43.29 and operador_id = auth.uid() from vendas where id = (select (r ->> 'id')::bigint from v)));
select pg_temp.confere('custo médio 5,50 gravado na venda', (select custo_unitario = 5.5 from movimentacoes where tipo = 'venda' and produto_id = pg_temp.produto('Arroz')));

update produtos set preco_venda = 20 where nome = 'Arroz';
select registrar_entrada(pg_temp.produto('Arroz'), 100, 50);
select pg_temp.confere('mudar o preço não muda venda passada', (select preco_unitario = 9 from venda_itens where produto_id = pg_temp.produto('Arroz')) and (select total = 43.29 from vendas where id = (select (r ->> 'id')::bigint from v)));
select pg_temp.confere('entrada nova não muda o custo da venda passada', (select custo_unitario = 5.5 from movimentacoes where tipo = 'venda' and produto_id = pg_temp.produto('Arroz')));

create temp table antes on commit drop as select pg_temp.retrato() as t;
select pg_temp.espera_erro('venda acima do saldo', $$select registrar_venda(pg_temp.itens('Queijo', '1.646'))$$, 'P0001');
do $$ begin
  perform registrar_venda(pg_temp.itens('Queijo', '1.646'));
exception when others then
  perform pg_temp.confere('mensagem diz o produto e o saldo: ' || sqlerrm, sqlerrm like '%"Queijo"%disponível 1,645 kg%');
end $$;
select pg_temp.espera_erro('um item sem saldo recusa a venda inteira', $$select registrar_venda(pg_temp.itens('Arroz', '1', 'Queijo', '99'))$$, 'P0001');
select pg_temp.espera_erro('linhas repetidas são somadas antes de conferir', $$select registrar_venda(pg_temp.itens('Queijo', '1', 'Queijo', '1'))$$, 'P0001');
select pg_temp.espera_erro('linha negativa escondida em outra positiva', $$select registrar_venda(pg_temp.itens('Arroz', '5', 'Arroz', '-4'))$$, 'P0001');
select pg_temp.espera_erro('quantidade zero', $$select registrar_venda(pg_temp.itens('Arroz', '0'))$$, 'P0001');
select pg_temp.espera_erro('quantidade fracionada em un', $$select registrar_venda(pg_temp.itens('Arroz', '1.5'))$$, '23514');
select pg_temp.espera_erro('venda sem itens', $$select registrar_venda('[]')$$, 'P0001');
select pg_temp.espera_erro('venda nula', $$select registrar_venda(null)$$, 'P0001');
select pg_temp.espera_erro('produto inexistente', $$select registrar_venda('[{"produto_id": -1, "quantidade": 1}]')$$, 'P0001');
select pg_temp.espera_erro('produto inativo', $$select registrar_venda(pg_temp.itens('Velho', '1'))$$, 'P0001');
select pg_temp.confere('nenhuma recusa alterou o banco', (select t = pg_temp.retrato() from antes));

select registrar_venda(pg_temp.itens('Queijo', '1', 'Queijo', '0.645'));
select pg_temp.confere('vende até zerar, com linhas repetidas somadas', pg_temp.saldo('Queijo') = 0);

set local role anon;
select pg_temp.espera_erro('sem login não vende', $$select registrar_venda('[{"produto_id": 1, "quantidade": 1}]')$$, '42501');
rollback;
