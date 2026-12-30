# Estoque e vendas

React + TypeScript + Vite no front-end e Supabase (Postgres + Auth) no banco. Toda gravação de entrada, venda e ajuste passa por funções do banco.

## Testes do banco

Requer Postgres 15+ local, `psql`, `bash` e um superusuário. Apaga e recria só o banco `estoque_teste`.

    ./testes/rodar.sh      # tudo
    ./testes/rodar.sh 3    # migrations e testes das etapas 1 a 3

`testes/00_supabase_local.sql` imita o login do Supabase. Nunca o aplique em um projeto real.

## Colocar em um projeto Supabase

Faça nesta ordem, antes de cadastrar qualquer dado:

1. No painel, em Authentication, desligue o cadastro de novos usuários e confira que o login anônimo está desligado. Com um dos dois ligado, qualquer pessoa vira "usuário autenticado" e vê tudo.
2. Aplique os arquivos de `supabase/migrations` em ordem (`npx supabase link` e `npx supabase db push`, ou pelo SQL Editor).
3. Crie os operadores em Authentication > Users.
4. Valide a RLS no projeto real: sem login, ler e gravar deve falhar em todas as tabelas; com login, gravar direto em `vendas` e `movimentacoes` deve falhar.

## Rodar

    cp .env.example .env.local   # preencha URL e chave pública
    npm install
    npm run dev

## Incluir uma unidade

Em uma nova migration (o segundo valor diz se só aceita quantidade inteira):

    insert into public.unidades values ('cx', true);
