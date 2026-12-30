import { useState } from 'react'
import type { PropsTela } from '../App'
import { EscolheProduto, Mensagem } from '../componentes'
import { supabase } from '../supabase'
import { qtd, useEnvio } from '../util'

const vazio = { produto: '', diferenca: '', motivo: '' }

export function Ajuste({ produtos, recarregar }: PropsTela) {
  const [f, setF] = useState(vazio)
  const { enviando, aviso, enviar } = useEnvio()
  const p = produtos.find((x) => x.id === Number(f.produto))

  const salvar = () => enviar(async () => {
    const { error } = await supabase.rpc('registrar_ajuste', {
      p_produto_id: p!.id, p_quantidade: Number(f.diferenca), p_motivo: f.motivo,
    })
    await recarregar()
    if (error) throw error
    setF(vazio)
    return `Ajuste de ${qtd(Number(f.diferenca))} ${p!.unidade} em "${p!.nome}" registrado.`
  })

  return (
    <>
      <form onSubmit={(e) => { e.preventDefault(); void salvar() }}>
        <EscolheProduto produtos={produtos} valor={f.produto} aoMudar={(produto) => setF({ ...f, produto })} />
        <label>Diferença (ex.: -3 ou 2)<input type="number" step="0.001" required value={f.diferenca} onChange={(e) => setF({ ...f, diferenca: e.target.value })} /></label>
        <label className="largo">
          Motivo
          <input required pattern=".*\S.*" list="motivos" value={f.motivo} onChange={(e) => setF({ ...f, motivo: e.target.value })} />
          <datalist id="motivos"><option>Contagem</option><option>Perda</option><option>Quebra</option></datalist>
        </label>
        {p && f.diferenca && (
          <p className="largo">Saldo: {qtd(p.saldo)} → <strong>{qtd(p.saldo + Number(f.diferenca))} {p.unidade}</strong></p>
        )}
        <div className="acoes"><button className="principal" disabled={enviando}>Registrar ajuste</button></div>
      </form>
      <Mensagem aviso={aviso} />
    </>
  )
}
