import type { Session } from '@supabase/supabase-js'
import { useCallback, useEffect, useState } from 'react'
import { buscarProdutos, type Produto, supabase } from './supabase'
import { Ajuste } from './telas/Ajuste'
import { Entrada } from './telas/Entrada'
import { Estoque } from './telas/Estoque'
import { Login } from './telas/Login'
import { Produtos } from './telas/Produtos'
import { Relatorio } from './telas/Relatorio'
import { Venda } from './telas/Venda'
import { mensagemDeErro } from './util'

export type PropsTela = { produtos: Produto[]; recarregar: () => Promise<void> }

const telas = {
  Venda, Estoque, Entrada, Ajuste, Produtos, Relatório: Relatorio,
} satisfies Record<string, React.ComponentType<PropsTela>>

export function App() {
  const [sessao, setSessao] = useState<Session | null>()
  useEffect(() => {
    const { data } = supabase.auth.onAuthStateChange((_, s) => setSessao(s))
    return () => data.subscription.unsubscribe()
  }, [])
  if (sessao === undefined) return null
  return sessao ? <Painel key={sessao.user.id} email={sessao.user.email} /> : <Login />
}

function Painel({ email }: { email?: string }) {
  const [tela, setTela] = useState<keyof typeof telas>('Venda')
  const [produtos, setProdutos] = useState<Produto[]>()
  const [erro, setErro] = useState('')

  // Não lança erro: uma falha ao atualizar a lista não pode parecer falha da gravação.
  const recarregar = useCallback(async () => {
    try {
      setProdutos(await buscarProdutos())
      setErro('')
    } catch (e) {
      setErro(`Os saldos na tela podem estar desatualizados. ${mensagemDeErro(e)}`)
    }
  }, [])
  useEffect(() => void recarregar(), [recarregar, tela])

  const Tela = telas[tela]
  const alertas = produtos?.filter((p) => p.ativo && p.abaixo_do_minimo).length ?? 0
  return (
    <>
      <header>
        <strong>Estoque e vendas</strong>
        <nav aria-label="Telas">
          {(Object.keys(telas) as (keyof typeof telas)[]).map((t) => (
            <button key={t} aria-current={t === tela ? 'page' : undefined} onClick={() => setTela(t)}>
              {t}
              {t === 'Estoque' && alertas > 0 && (
                <span className="contador" title="Produtos abaixo do mínimo">{alertas}</span>
              )}
            </button>
          ))}
        </nav>
        <button className="sair" title={email} onClick={() => supabase.auth.signOut({ scope: 'local' })}>Sair</button>
      </header>
      <main>
        <h1>{tela}</h1>
        {erro && <p role="alert" className="aviso erro">{erro} <button onClick={recarregar}>Atualizar</button></p>}
        {produtos ? <Tela produtos={produtos} recarregar={recarregar} /> : !erro && <p>Carregando…</p>}
      </main>
    </>
  )
}
