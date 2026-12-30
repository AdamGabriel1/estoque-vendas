\i testes/ajudantes.sql
begin;
select pg_temp.entrar();
insert into produtos (nome, unidade, preco_venda) values ('Arroz', 'un', 9);
select registrar_entrada(pg_temp.produto('Arroz'), 10, 5);
select registrar_ajuste(pg_temp.produto('Arroz'), -3, 'quebra');
select registrar_ajuste(pg_temp.produto('Arroz'), 2, ' contagem ');
select pg_temp.confere('saldo = 10 - 3 + 2', pg_temp.saldo('Arroz') = 9);
select pg_temp.confere('ajuste fica no histórico com motivo', (select array_agg(motivo order by id) = array['quebra', 'contagem'] from movimentacoes where tipo = 'ajuste'));

create temp table antes on commit drop as select pg_temp.retrato() as t;
select pg_temp.espera_erro('ajuste sem motivo', $$select registrar_ajuste(pg_temp.produto('Arroz'), -1, null)$$, 'P0001');
select pg_temp.espera_erro('ajuste com motivo em branco', $$select registrar_ajuste(pg_temp.produto('Arroz'), -1, '  ')$$, 'P0001');
select pg_temp.espera_erro('ajuste zero', $$select registrar_ajuste(pg_temp.produto('Arroz'), 0, 'x')$$, 'P0001');
select pg_temp.espera_erro('ajuste que deixaria negativo', $$select registrar_ajuste(pg_temp.produto('Arroz'), -10, 'perda')$$, 'P0001');
select pg_temp.espera_erro('ajuste fracionado em un', $$select registrar_ajuste(pg_temp.produto('Arroz'), -0.5, 'perda')$$, '23514');
select pg_temp.espera_erro('ajuste em produto inexistente', $$select registrar_ajuste(-1, 1, 'x')$$, 'P0001');
select pg_temp.confere('nenhuma recusa alterou o banco', (select t = pg_temp.retrato() from antes));

update produtos set ativo = false where nome = 'Arroz';
select registrar_ajuste(pg_temp.produto('Arroz'), -9, 'perda');
select pg_temp.confere('ajuste zera produto inativo', pg_temp.saldo('Arroz') = 0);
set local role anon;
select pg_temp.espera_erro('sem login não ajusta', $$select registrar_ajuste(1, 1, 'x')$$, '42501');
rollback;
