\i testes/ajudantes.sql
begin;
select pg_temp.entrar();
insert into produtos (nome, unidade, preco_venda, ativo) values ('Arroz', 'un', 9, true), ('Queijo', 'kg', 45, true), ('Velho', 'un', 1, false);

select registrar_entrada(pg_temp.produto('Arroz'), 10, 5, '2026-01-15', ' nota 123 ');
select registrar_entrada(pg_temp.produto('Arroz'), 5, 6.5);
select registrar_entrada(pg_temp.produto('Queijo'), 2.345, 30);
select pg_temp.confere('entradas somam no saldo', pg_temp.saldo('Arroz') = 15);
select pg_temp.confere('entrada fracionada em kg', pg_temp.saldo('Queijo') = 2.345);
select pg_temp.confere('guarda data, custo e observação', (select count(*) = 1 from movimentacoes where data_movimento = '2026-01-15' and custo_unitario = 5 and motivo = 'nota 123' and tipo = 'entrada'));
select pg_temp.confere('sem data, usa o dia de hoje em Manaus', (select data_movimento = (now() at time zone 'America/Manaus')::date from movimentacoes where custo_unitario = 6.5));

select pg_temp.espera_erro('entrada zero', $$select registrar_entrada(pg_temp.produto('Arroz'), 0, 5)$$, 'P0001');
select pg_temp.espera_erro('entrada negativa', $$select registrar_entrada(pg_temp.produto('Arroz'), -1, 5)$$, 'P0001');
select pg_temp.espera_erro('entrada com 4 casas decimais', $$select registrar_entrada(pg_temp.produto('Queijo'), 1.0004, 5)$$, 'P0001');
select pg_temp.espera_erro('entrada fracionada em un', $$select registrar_entrada(pg_temp.produto('Arroz'), 1.5, 5)$$, '23514');
select pg_temp.espera_erro('entrada sem custo', $$select registrar_entrada(pg_temp.produto('Arroz'), 1, null)$$, 'P0001');
select pg_temp.espera_erro('custo negativo', $$select registrar_entrada(pg_temp.produto('Arroz'), 1, -1)$$, 'P0001');
select pg_temp.espera_erro('data futura', $$select registrar_entrada(pg_temp.produto('Arroz'), 1, 5, current_date + 2)$$, 'P0001');
select pg_temp.espera_erro('entrada em produto inativo', $$select registrar_entrada(pg_temp.produto('Velho'), 1, 5)$$, 'P0001');
select pg_temp.espera_erro('entrada em produto inexistente', 'select registrar_entrada(-1, 1, 5)', 'P0001');
select pg_temp.confere('recusas não mudaram o saldo', pg_temp.saldo('Arroz') = 15 and pg_temp.saldo('Queijo') = 2.345);

set local role anon;
select pg_temp.espera_erro('sem login não registra entrada', 'select registrar_entrada(1, 1, 5)', '42501');
rollback;
