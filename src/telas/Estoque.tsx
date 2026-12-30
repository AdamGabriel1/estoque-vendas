import { useEffect, useState } from 'react'
import type { PropsTela } from '../App'
import { type Movimentacao, type Produto, supabase } from '../supabase'
import { dataBr, mensagemDeErro, qtd, reais } from '../util'

export function Estoque({ produtos }: PropsTela) {
  const [aberto, setAberto] = useState<number>()
  const produto = produtos.find((p) => p.id === aberto)
  if (produto) return <Historico key={produto.id} produto={produto} voltar={() => setAberto(undefined)} />

  // Inativo só aparece enquanto ainda tem saldo.
  const visiveis = produtos.filter((p) => p.ativo || p.saldo > 0)
  return (
    <>
      <div className="tabela">
        <table>
          <thead><tr><th>Produto</th><th className="num">Saldo</th><th className="num">Mínimo</th><th>Situação</th><th /></tr></thead>
          <tbody>
            {visiveis.map((p) => {
              const alerta = p.ativo && p.abaixo_do_minimo
              return (
                <tr key={p.id} className={alerta ? 'alerta' : undefined}>
                  <td>{p.nome}</td><td className="num">{qtd(p.saldo)} {p.unidade}</td><td className="num">{qtd(p.estoque_minimo)} {p.unidade}</td>
                  <td>{alerta ? <strong className="etiqueta">Abaixo do mínimo</strong> : p.ativo ? 'Normal' : 'Inativo'}</td>
                  <td><button onClick={() => setAberto(p.id)} aria-label={`Histórico de ${p.nome}`}>Histórico</button></td>
                </tr>
              )
            })}
          </tbody>
        </table>
      </div>
      {visiveis.length === 0 && <p>Nenhum produto cadastrado ainda.</p>}
    </>
  )
}

const PAGINA = 50
const nomeTipo = { entrada: 'Entrada', venda: 'Venda', ajuste: 'Ajuste' }

function Historico({ produto, voltar }: { produto: Produto; voltar: () => void }) {
  const [movs, setMovs] = useState<Movimentacao[]>([])
  const [antesDe, setAntesDe] = useState<number>()
  const [temMais, setTemMais] = useState(false)
  const [erro, setErro] = useState('')

  useEffect(() => {
    let valido = true
    let consulta = supabase.from('movimentacoes').select('*').eq('produto_id', produto.id)
    if (antesDe) consulta = consulta.lt('id', antesDe)
    void consulta.order('id', { ascending: false }).limit(PAGINA).then(({ data, error }) => {
      if (!valido) return
      if (error) return setErro(mensagemDeErro(error))
      setMovs((m) => (antesDe ? [...m, ...data] : data))
      setTemMais(data.length === PAGINA)
    })
    return () => { valido = false }
  }, [produto.id, antesDe])

  return (
    <>
      <button onClick={voltar}>← Voltar ao estoque</button>
      <h2>{produto.nome}: {qtd(produto.saldo)} {produto.unidade}</h2>
      {erro && <p role="alert" className="aviso erro">{erro}</p>}
      <div className="tabela">
        <table>
          <thead><tr><th>Data</th><th>Tipo</th><th className="num">Quantidade</th><th className="num">Custo unitário</th><th>Detalhe</th></tr></thead>
          <tbody>
            {movs.map((m) => (
              <tr key={m.id}>
                <td>{dataBr(m.data_movimento)}</td><td>{nomeTipo[m.tipo]}</td>
                <td className="num">{m.quantidade > 0 ? '+' : ''}{qtd(m.quantidade)}</td>
                <td className="num">{m.custo_unitario === null ? '-' : reais(m.custo_unitario)}</td>
                <td>{m.venda_id ? `Venda nº ${m.venda_id}` : m.motivo ?? ''}</td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
      {temMais && <button onClick={() => setAntesDe(movs.at(-1)!.id)}>Carregar mais</button>}
    </>
  )
}
