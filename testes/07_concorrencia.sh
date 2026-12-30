#!/usr/bin/env bash
# Concorrência com conexões reais e transações confirmadas. Chamado por rodar.sh.
set -euo pipefail
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
dono() { psql -X -qAt -v ON_ERROR_STOP=1 -d "$BANCO" -c "$1"; }
operador() { dono "set role authenticated; set request.jwt.claim.sub = '00000000-0000-0000-0000-000000000001'; $1"; }
ok() { echo "ok: $1"; }
falhou() { echo "FALHOU: $1" >&2; exit 1; }
novo() { # nome, saldo inicial -> id
  local id; id=$(operador "insert into produtos (nome, unidade, preco_venda) values ('$1', 'un', 10) returning id")
  operador "select registrar_entrada($id, $2, 4)" >/dev/null; echo "$id"
}
saldo() { dono "select saldo::int from saldos where produto_id = $1"; }
venda() { echo "select registrar_venda('[{\"produto_id\": $1, \"quantidade\": $2}]')"; }
ajuste() { echo "select registrar_ajuste($1, -$2, 'perda')"; }

# A primeira operação segura a transação aberta por 1 s; a segunda chega no meio.
duelo() { # descrição, produto, 1º comando, 2º comando
  local a=0 b=0
  operador "begin; $3; select pg_sleep(1); commit" >"$tmp/a" 2>&1 & local pid=$!
  sleep 0.4
  operador "$4" >"$tmp/b" 2>&1 || b=$?
  wait $pid || a=$?
  [ $a -eq 0 ] || falhou "$1: a primeira deveria passar: $(cat "$tmp/a")"
  [ $b -ne 0 ] || falhou "$1: as duas foram aceitas, saldo $(saldo "$2")"
  grep -qE 'Estoque insuficiente|estoque negativo' "$tmp/b" || falhou "$1: erro inesperado: $(cat "$tmp/b")"
  [ "$(saldo "$2")" = 0 ] || falhou "$1: saldo $(saldo "$2")"
  ok "$1: uma concluída, uma recusada, saldo 0"
}
p=$(novo 'Último A' 1); duelo 'duas vendas do último item' $p "$(venda $p 1)" "$(venda $p 1)"
[ "$(dono "select count(*) from venda_itens where produto_id = $p")" = 1 ] || falhou 'deveria haver uma única venda'
ok 'ficou gravada uma única venda'
p=$(novo 'Último B' 1); duelo 'dois ajustes do último item' $p "$(ajuste $p 1)" "$(ajuste $p 1)"
p=$(novo 'Último C' 1); duelo 'venda e depois ajuste do último item' $p "$(venda $p 1)" "$(ajuste $p 1)"
p=$(novo 'Último D' 1); duelo 'ajuste e depois venda do último item' $p "$(ajuste $p 1)" "$(venda $p 1)"

# 20 conexões ao mesmo tempo para 5 itens.
p=$(novo 'Disputado' 5)
for i in $(seq 20); do
  if ((i % 2)); then c=$(venda $p 1); else c=$(ajuste $p 1); fi
  (operador "$c" >"$tmp/d$i" 2>&1 && touch "$tmp/ok$i" || true) &
done; wait
n=$(find "$tmp" -name 'ok*' | wc -l)
[ "$n" = 5 ] && [ "$(saldo $p)" = 0 ] || falhou "20 disputando 5: $n concluídas, saldo $(saldo $p)"
[ "$(cat "$tmp"/d* | grep -cE 'Estoque insuficiente|estoque negativo')" = 15 ] || falhou "erro inesperado: $(cat "$tmp"/d*)"
ok '20 vendas e ajustes disputando 5 itens: 5 concluídos, 15 recusados, saldo 0'

# Mesmos produtos em ordem inversa: não pode haver deadlock.
a=$(novo 'Par A' 40); b=$(novo 'Par B' 40)
for i in $(seq 20); do
  if ((i % 2)); then x=$a y=$b; else x=$b y=$a; fi
  operador "select registrar_venda('[{\"produto_id\": $x, \"quantidade\": 1}, {\"produto_id\": $y, \"quantidade\": 1}]')" >"$tmp/p$i" 2>&1 &
done; wait
[ "$(saldo $a) $(saldo $b)" = '20 20' ] || falhou "ordem inversa: $(cat "$tmp"/p* | grep -i erro)"
ok '20 vendas com produtos em ordem inversa: todas concluídas, sem deadlock'

# Recusa em transação real: o segundo item não tem saldo, o primeiro tem.
retrato="select md5(concat((select json_agg(v order by id) from vendas v), (select json_agg(i order by id) from venda_itens i), (select json_agg(m order by id) from movimentacoes m)))"
c=$(novo 'Sem saldo' 1); antes=$(dono "$retrato")
operador "select registrar_venda('[{\"produto_id\": $a, \"quantidade\": 1}, {\"produto_id\": $c, \"quantidade\": 2}]')" >"$tmp/r" 2>&1 && falhou 'venda sem saldo foi aceita'
[ "$antes" = "$(dono "$retrato")" ] || falhou 'a venda recusada alterou o banco'
ok 'venda recusada não alterou vendas, itens nem movimentações'

[ "$(dono "select count(*) from saldos where saldo < 0")" = 0 ] || falhou 'há saldo negativo'
[ "$(dono "select count(*) from venda_itens i left join movimentacoes m on m.venda_id = i.venda_id and m.produto_id = i.produto_id and m.quantidade = -i.quantidade where m.id is null")" = 0 ] || falhou 'há item vendido sem baixa igual'
[ "$(dono "select count(*) from vendas v where total <> (select sum(round(quantidade * preco_unitario, 2)) from venda_itens where venda_id = v.id)")" = 0 ] || falhou 'há venda com total errado'
ok 'no fim: nenhum saldo negativo, toda venda com baixa igual e total correto'
