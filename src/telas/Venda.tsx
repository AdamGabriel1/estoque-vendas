import { useState } from 'react'
import type { PropsTela } from '../App'
import { EscolheProduto, Mensagem } from '../componentes'
import { supabase } from '../supabase'
import { reais, useEnvio } from '../util'

type Linha = { chave: number; produto: string; quantidade: string }
let proxima = 0
const linhaVazia = (): Linha => ({ chave: proxima++, produto: '', quantidade: '' })

// Conta em inteiros (milésimos x centavos) para arredondar igual ao banco.
const subtotal = (quantidade: number, preco: number) =>
  Math.round((Math.round(quantidade * 1000) * Math.round(preco * 100)) / 1000) / 100

export function Venda({ produtos, recarregar }: PropsTela) {
  const [linhas, setLinhas] = useState<Linha[]>(() => [linhaVazia()])
  const { enviando, aviso, enviar } = useEnvio()
  const mudar = (chave: number, m: Partial<Linha>) =>
    setLinhas(linhas.map((l) => (l.chave === chave ? { ...l, ...m } : l)))

  const valor = (l: Linha) =>
    subtotal(Number(l.quantidade), produtos.find((p) => p.id === Number(l.produto))?.preco_venda ?? 0)
  const total = linhas.reduce((s, l) => s + valor(l), 0)

  const vender = () => enviar(async () => {
    const { data, error } = await supabase.rpc('registrar_venda', {
      p_itens: linhas.map((l) => ({ produto_id: Number(l.produto), quantidade: Number(l.quantidade) })),
    })
    await recarregar() // também na recusa: o saldo mostrado pode ter mudado
    if (error) throw error
    setLinhas([linhaVazia()])
    return `Venda nº ${data.id} registrada: ${reais(data.total)}.`
  })

  return (
    <>
      <form className="venda" onSubmit={(e) => { e.preventDefault(); void vender() }}>
        {linhas.map((l) => (
          <div className="linha" key={l.chave}>
            <EscolheProduto produtos={produtos.filter((p) => p.ativo)} valor={l.produto} aoMudar={(produto) => mudar(l.chave, { produto })} />
            <label>Quantidade<input type="number" min="0.001" step="0.001" required value={l.quantidade} onChange={(e) => mudar(l.chave, { quantidade: e.target.value })} /></label>
            <span className="valor">{reais(valor(l))}</span>
            <button type="button" disabled={linhas.length === 1} onClick={() => setLinhas(linhas.filter((x) => x !== l))}>Remover</button>
          </div>
        ))}
        <button type="button" onClick={() => setLinhas([...linhas, linhaVazia()])}>Adicionar produto</button>
        <div className="fechamento">
          <p>Total <strong>{reais(total)}</strong></p>
          <button className="principal" disabled={enviando}>Concluir venda</button>
        </div>
      </form>
      <Mensagem aviso={aviso} />
    </>
  )
}
