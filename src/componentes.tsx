import type { Produto } from './supabase'
import { type Aviso, qtd } from './util'

export function Mensagem({ aviso }: { aviso: Aviso }) {
  return (
    <div role={aviso?.erro ? 'alert' : 'status'}>
      {aviso && <p className={aviso.erro ? 'aviso erro' : 'aviso sucesso'}>{aviso.texto}</p>}
    </div>
  )
}

export function EscolheProduto(props: { produtos: Produto[]; valor: string; aoMudar: (id: string) => void }) {
  return (
    <label>
      Produto
      <select required value={props.valor} onChange={(e) => props.aoMudar(e.target.value)}>
        <option value="">Escolha…</option>
        {props.produtos.map((p) => (
          <option key={p.id} value={p.id}>
            {p.nome} ({qtd(p.saldo)} {p.unidade}){p.ativo ? '' : ' - inativo'}
          </option>
        ))}
      </select>
    </label>
  )
}
