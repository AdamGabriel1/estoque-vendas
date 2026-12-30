\i testes/ajudantes.sql
begin;
select pg_temp.entrar();
insert into produtos (nome, unidade, preco_venda, estoque_minimo) values ('Abaixo', 'un', 1, 5), ('Igual', 'un', 1, 5), ('Acima', 'un', 1, 5), ('Zerado', 'un', 1, 1), ('SemMinimo', 'un', 1, 0);
select registrar_entrada(pg_temp.produto('Abaixo'), 4, 1);
select registrar_entrada(pg_temp.produto('Igual'), 5, 1);
select registrar_entrada(pg_temp.produto('Acima'), 6, 1);
select pg_temp.confere('alerta só abaixo do mínimo (igual não alerta)', (select array_agg(nome order by nome) = array['Abaixo', 'Zerado'] from estoque where abaixo_do_minimo));
select registrar_venda(pg_temp.itens('Igual', '1'));
select pg_temp.confere('a venda dispara o alerta', (select abaixo_do_minimo and saldo = 4 from estoque where nome = 'Igual'));
select pg_temp.confere('histórico traz entrada e venda, em ordem', (select array_agg(tipo order by id) = array['entrada', 'venda'] from movimentacoes where produto_id = pg_temp.produto('Igual')));
set local role anon;
select pg_temp.espera_erro('sem login não lê o estoque', 'select * from estoque', '42501');
rollback;
