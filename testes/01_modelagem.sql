\i testes/ajudantes.sql
begin;

-- Cadastro, como operador logado
set local role authenticated;
insert into produtos (nome, codigo_barras, unidade, preco_venda, estoque_minimo) values
  ('Arroz 1kg', '789001', 'un', 8.50, 5),
  ('Queijo', null, 'kg', 45, 1.5),
  ('Farinha', null, 'kg', 12, 0);
select pg_temp.confere('operador cadastra; vários produtos sem código', (select count(*) = 3 from produtos));
update produtos set preco_venda = 9 where nome = 'Arroz 1kg';
select pg_temp.confere('operador altera o preço', (select preco_venda = 9 from produtos where nome = 'Arroz 1kg'));

select pg_temp.espera_erro('código de barras repetido', $$insert into produtos (nome, codigo_barras, unidade, preco_venda) values ('X', '789001', 'un', 1)$$, '23505');
select pg_temp.espera_erro('código de barras vazio', $$insert into produtos (nome, codigo_barras, unidade, preco_venda) values ('X', '', 'un', 1)$$, '23514');
select pg_temp.espera_erro('nome em branco', $$insert into produtos (nome, unidade, preco_venda) values ('  ', 'un', 1)$$, '23514');
select pg_temp.espera_erro('unidade desconhecida', $$insert into produtos (nome, unidade, preco_venda) values ('X', 'xyz', 1)$$, '23503');
select pg_temp.espera_erro('preço negativo', $$insert into produtos (nome, unidade, preco_venda) values ('X', 'un', -1)$$, '23514');
select pg_temp.espera_erro('preço NaN', $$insert into produtos (nome, unidade, preco_venda) values ('X', 'un', 'NaN')$$, '23514');
select pg_temp.espera_erro('mínimo fracionado em un', $$insert into produtos (nome, unidade, preco_venda, estoque_minimo) values ('X', 'un', 1, 1.5)$$, '23514');

-- O operador não grava direto nas tabelas protegidas
select pg_temp.espera_erro('operador não apaga produto', 'delete from produtos', '42501');
select pg_temp.espera_erro('operador não grava movimentação', $$insert into movimentacoes (produto_id, tipo, quantidade, custo_unitario) values (1, 'entrada', 1, 1)$$, '42501');
select pg_temp.espera_erro('operador não altera movimentação', 'update movimentacoes set quantidade = 1', '42501');
select pg_temp.espera_erro('operador não apaga movimentação', 'delete from movimentacoes', '42501');
select pg_temp.espera_erro('operador não esvazia movimentações', 'truncate movimentacoes', '42501');
select pg_temp.espera_erro('operador não grava venda', $$insert into vendas (total, operador_id) values (1, '00000000-0000-0000-0000-000000000001')$$, '42501');
select pg_temp.espera_erro('operador não grava item', $$insert into venda_itens (venda_id, produto_id, quantidade, preco_unitario) values (1, 1, 1, 1)$$, '42501');

-- Sem login não há acesso
set local role anon;
select pg_temp.espera_erro('sem login não lê produtos', 'select * from produtos', '42501');
select pg_temp.espera_erro('sem login não lê vendas', 'select * from vendas', '42501');
select pg_temp.espera_erro('sem login não lê itens', 'select * from venda_itens', '42501');
select pg_temp.espera_erro('sem login não lê movimentações', 'select * from movimentacoes', '42501');
select pg_temp.espera_erro('sem login não lê saldos', 'select * from saldos', '42501');
select pg_temp.espera_erro('sem login não cadastra', $$insert into produtos (nome, unidade, preco_venda) values ('X', 'un', 1)$$, '42501');

-- Constraints das movimentações, como dono (papel que as funções do banco vão usar)
reset role;
insert into movimentacoes (produto_id, tipo, quantidade, custo_unitario) values (1, 'entrada', 10, 5), (2, 'entrada', 2.5, 30);
insert into movimentacoes (produto_id, tipo, quantidade, motivo) values (1, 'ajuste', -2, 'quebra');
insert into vendas (total, operador_id) values (27, '00000000-0000-0000-0000-000000000001');
insert into venda_itens (venda_id, produto_id, quantidade, preco_unitario) values (1, 1, 3, 9);
insert into movimentacoes (produto_id, tipo, quantidade, custo_unitario, venda_id) values (1, 'venda', -3, 5, 1);

select pg_temp.espera_erro('quantidade zero', $$insert into movimentacoes (produto_id, tipo, quantidade, motivo) values (1, 'ajuste', 0, 'contagem')$$, '23514');
select pg_temp.espera_erro('entrada negativa', $$insert into movimentacoes (produto_id, tipo, quantidade, custo_unitario) values (1, 'entrada', -1, 5)$$, '23514');
select pg_temp.espera_erro('entrada sem custo', $$insert into movimentacoes (produto_id, tipo, quantidade) values (1, 'entrada', 1)$$, '23514');
select pg_temp.espera_erro('ajuste sem motivo', $$insert into movimentacoes (produto_id, tipo, quantidade) values (1, 'ajuste', 1)$$, '23514');
select pg_temp.espera_erro('ajuste com motivo em branco', $$insert into movimentacoes (produto_id, tipo, quantidade, motivo) values (1, 'ajuste', 1, '  ')$$, '23514');
select pg_temp.espera_erro('baixa sem venda', $$insert into movimentacoes (produto_id, tipo, quantidade) values (1, 'venda', -1)$$, '23514');
select pg_temp.espera_erro('baixa de produto fora da venda', $$insert into movimentacoes (produto_id, tipo, quantidade, venda_id) values (2, 'venda', -1, 1)$$, '23503');
select pg_temp.espera_erro('baixa repetida do mesmo item', $$insert into movimentacoes (produto_id, tipo, quantidade, venda_id) values (1, 'venda', -3, 1)$$, '23505');
select pg_temp.espera_erro('item de venda com quantidade negativa', $$insert into venda_itens (venda_id, produto_id, quantidade, preco_unitario) values (1, 2, -1, 1)$$, '23514');
select pg_temp.espera_erro('item de venda com quantidade zero', $$insert into venda_itens (venda_id, produto_id, quantidade, preco_unitario) values (1, 2, 0, 1)$$, '23514');
select pg_temp.espera_erro('quantidade fracionada em un', $$insert into movimentacoes (produto_id, tipo, quantidade, custo_unitario) values (1, 'entrada', 1.5, 5)$$, '23514');

-- Saldo, lido pelo operador
set local role authenticated;
select pg_temp.confere('saldo = 10 - 2 - 3', (select saldo = 5 from saldos where produto_id = 1));
select pg_temp.confere('saldo fracionado em kg', (select saldo = 2.5 from saldos where produto_id = 2));
select pg_temp.confere('produto sem movimentação tem saldo zero', (select saldo = 0 from saldos where produto_id = 3));
select pg_temp.espera_erro('operador não troca kg por g em produto com movimentação', $$update produtos set unidade = 'g' where id = 2$$, '23514');
select pg_temp.confere('unidade e saldo seguem iguais após a recusa', (select p.unidade = 'kg' and s.saldo = 2.5 from produtos p join saldos s on s.produto_id = p.id where p.id = 2));
update produtos set unidade = 'g' where id = 3;
select pg_temp.confere('unidade muda enquanto não há histórico', (select unidade = 'g' from produtos where id = 3));

-- Lista de unidades
select pg_temp.espera_erro('operador não altera a lista de unidades', $$insert into unidades values ('cx', true)$$, '42501');
reset role;
insert into unidades values ('cx', true);
set local role authenticated;
insert into produtos (nome, unidade, preco_venda) values ('Leite', 'cx', 60);
select pg_temp.espera_erro('unidade nova já segue a regra de inteiro', $$update produtos set estoque_minimo = 1.5 where nome = 'Leite'$$, '23514');

rollback;
