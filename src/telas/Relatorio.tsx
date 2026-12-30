import { useState } from 'react'
import { supabase } from '../supabase'
import { dataBr, hoje, mensagemDeErro, qtd, reais } from '../util'

type Dados = {
  inicio: string
  fim: string
  vendas: number
  total: number
  lucro: number
  sem_custo: boolean
  produtos: { produto_id: number; nome: string; unidade: string; quantidade: number; total: number; lucro: number | null; sem_custo: boolean }[]
}

export function Relatorio() {
  const [inicio, setInicio] = useState(() => `${hoje().slice(0, 8)}01`)
  const [fim, setFim] = useState(hoje)
  const [r, setR] = useState<Dados>()
  const [erro, setErro] = useState('')
  const [carregando, setCarregando] = useState(false)

  async function gerar() {
    setCarregando(true)
    const { data, error } = await supabase.rpc('relatorio_vendas', { p_inicio: inicio, p_fim: fim })
    setCarregando(false)
    setErro(error ? mensagemDeErro(error) : '')
    setR(error ? undefined : { ...data, inicio, fim })
  }

  return (
    <>
      <form onSubmit={(e) => { e.preventDefault(); void gerar() }}>
        <label>Data inicial<input type="date" required value={inicio} onChange={(e) => setInicio(e.target.value)} /></label>
        <label>Data final<input type="date" required min={inicio} value={fim} onChange={(e) => setFim(e.target.value)} /></label>
        <div className="acoes"><button className="principal" disabled={carregando}>Gerar relatório</button></div>
      </form>
      {erro && <p role="alert" className="aviso erro">{erro}</p>}
      {r && (
        <section>
          <h2>{dataBr(r.inicio)} a {dataBr(r.fim)}</h2>
          <dl>
            <div><dt>Total vendido</dt><dd>{reais(r.total)}</dd></div>
            <div><dt>Lucro estimado</dt><dd>{reais(r.lucro)}{r.sem_custo && ' *'}</dd></div>
            <div><dt>Vendas</dt><dd>{r.vendas}</dd></div>
          </dl>
          {r.sem_custo && (
            <p className="aviso atencao">* Lucro incompleto: há vendas de produtos sem nenhuma entrada com custo. Elas contam no total, mas ficaram fora do lucro.</p>
          )}
          {r.produtos.length === 0 ? <p>Nenhuma venda neste período.</p> : (
            <div className="tabela">
              <table>
                <thead><tr><th>Produto</th><th className="num">Quantidade</th><th className="num">Total</th><th className="num">Lucro estimado</th></tr></thead>
                <tbody>
                  {r.produtos.map((p) => (
                    <tr key={p.produto_id}>
                      <td>{p.nome}</td><td className="num">{qtd(p.quantidade)} {p.unidade}</td><td className="num">{reais(p.total)}</td>
                      <td className="num">{p.lucro === null ? 'Sem custo' : reais(p.lucro)}{p.sem_custo && ' *'}</td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          )}
        </section>
      )}
    </>
  )
}
