\i testes/ajudantes.sql
begin;
select pg_temp.entrar();
insert into produtos (nome, unidade, preco_venda) values ('Arroz', 'un', 9), ('Queijo', 'kg', 45.90), ('Brinde', 'un', 2);
select registrar_entrada(pg_temp.produto('Arroz'), 10, 5);
select registrar_entrada(pg_temp.produto('Queijo'), 2, 30);
select registrar_ajuste(pg_temp.produto('Brinde'), 10, 'contagem');

-- V1 e V2 dentro de março; V3 um segundo depois do fim, no horário de Manaus (UTC-4).
create temp table v (n int, id bigint) on commit drop;
insert into v select 1, (registrar_venda(pg_temp.itens('Arroz', '3', 'Queijo', '0.355')) ->> 'id')::bigint;
update produtos set preco_venda = 10 where nome = 'Arroz';
select registrar_entrada(pg_temp.produto('Arroz'), 3, 9);
insert into v select 2, (registrar_venda(pg_temp.itens('Arroz', '2')) ->> 'id')::bigint;
insert into v select 3, (registrar_venda(pg_temp.itens('Arroz', '1', 'Brinde', '4')) ->> 'id')::bigint;
reset role;
update vendas set criado_em = case (select n from v where v.id = vendas.id)
  when 1 then '2026-03-01 00:00:00-04'::timestamptz when 2 then '2026-03-31 23:59:59-04' else '2026-04-01 00:00:00-04' end;
select pg_temp.entrar();

create temp table r on commit drop as select relatorio_vendas('2026-03-01', '2026-03-31') as j;
-- Arroz: 3x9 + 2x10 = 47,00. Queijo: 0,355x45,90 = 16,29.
select pg_temp.confere('total de março = 63,29 em 2 vendas', (select (j ->> 'total')::numeric = 63.29 and (j ->> 'vendas')::int = 2 from r));
select pg_temp.confere('total confere com as vendas gravadas', (select (j ->> 'total')::numeric = (select sum(total) from vendas where id in (select id from v where n < 3)) from r));
select pg_temp.confere('total confere com a soma por produto', (select (j ->> 'total')::numeric = (select sum((x ->> 'total')::numeric) from jsonb_array_elements(j -> 'produtos') x) from r));
select pg_temp.confere('quantidade por produto', (select jsonb_path_query_first(j, '$.produtos[*] ? (@.nome == "Arroz").quantidade')::numeric = 5 and jsonb_path_query_first(j, '$.produtos[*] ? (@.nome == "Queijo").quantidade')::numeric = 0.355 from r));
-- Custo do arroz: V1 a 5,00; V2 à média (10x5 + 3x9)/13 = 5,9231. Lucro: 12,00 + 8,15 + (16,29 - 10,65).
select pg_temp.confere('lucro = 25,79, com o custo médio de cada venda', (select (j ->> 'lucro')::numeric = 25.79 and not (j ->> 'sem_custo')::boolean from r));

select pg_temp.confere('dia 1º de abril: só a terceira venda', (select (j ->> 'vendas')::int = 1 and (j ->> 'total')::numeric = 18 from (select relatorio_vendas('2026-04-01', '2026-04-01') j) t));
select pg_temp.confere('venda sem custo fica fora do lucro e é sinalizada', (select (j ->> 'sem_custo')::boolean and (j ->> 'lucro')::numeric = 4.08 from (select relatorio_vendas('2026-04-01', '2026-04-01') j) t));
select pg_temp.confere('período vazio dá zero', (select (j ->> 'total')::numeric = 0 and j -> 'produtos' = '[]' from (select relatorio_vendas('2020-01-01', '2020-01-02') j) t));
select pg_temp.espera_erro('período invertido', $$select relatorio_vendas('2026-03-31', '2026-03-01')$$, 'P0001');
set local role anon;
select pg_temp.espera_erro('sem login não vê o relatório', $$select relatorio_vendas('2026-03-01', '2026-03-31')$$, '42501');
rollback;
