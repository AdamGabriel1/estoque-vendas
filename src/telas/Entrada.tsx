import { useState } from 'react'
import type { PropsTela } from '../App'
import { EscolheProduto, Mensagem } from '../componentes'
import { supabase } from '../supabase'
import { hoje, qtd, useEnvio } from '../util'

const vazio = () => ({ produto: '', quantidade: '', custo: '', data: hoje(), observacao: '' })

export function Entrada({ produtos, recarregar }: PropsTela) {
  const [f, setF] = useState(vazio)
  const { enviando, aviso, enviar } = useEnvio()

  const salvar = () => enviar(async () => {
    const p = produtos.find((x) => x.id === Number(f.produto))!
    const { error } = await supabase.rpc('registrar_entrada', {
      p_produto_id: p.id, p_quantidade: Number(f.quantidade), p_custo_unitario: Number(f.custo),
      p_data: f.data, p_observacao: f.observacao,
    })
    if (error) throw error
    await recarregar()
    setF(vazio())
    return `Entrada de ${qtd(Number(f.quantidade))} ${p.unidade} de "${p.nome}" registrada.`
  })

  return (
    <>
      <form onSubmit={(e) => { e.preventDefault(); void salvar() }}>
        <EscolheProduto produtos={produtos.filter((p) => p.ativo)} valor={f.produto} aoMudar={(produto) => setF({ ...f, produto })} />
        <label>Quantidade<input type="number" min="0.001" step="0.001" required value={f.quantidade} onChange={(e) => setF({ ...f, quantidade: e.target.value })} /></label>
        <label>Custo unitário (R$)<input type="number" min="0" step="0.0001" required value={f.custo} onChange={(e) => setF({ ...f, custo: e.target.value })} /></label>
        <label>Data<input type="date" max={hoje()} required value={f.data} onChange={(e) => setF({ ...f, data: e.target.value })} /></label>
        <label className="largo">Observação (opcional)<input value={f.observacao} onChange={(e) => setF({ ...f, observacao: e.target.value })} /></label>
        <div className="acoes"><button className="principal" disabled={enviando}>Registrar entrada</button></div>
      </form>
      <Mensagem aviso={aviso} />
    </>
  )
}
