import { useEffect, useState } from 'react'
import type { PropsTela } from '../App'
import { Mensagem } from '../componentes'
import { type Produto, supabase } from '../supabase'
import { qtd, reais, useEnvio } from '../util'

export function Produtos({ produtos, recarregar }: PropsTela) {
  const [editando, setEditando] = useState<Produto | null>(null)
  const [versao, setVersao] = useState(0) // muda para limpar o formulário
  const [unidades, setUnidades] = useState<string[]>([])
  const { enviando, aviso, enviar } = useEnvio()

  useEffect(() => {
    void supabase.from('unidades').select('sigla').order('sigla')
      .then(({ data }) => setUnidades(data?.map((u) => u.sigla) ?? []))
  }, [])

  function salvar(f: FormData) {
    const dados = {
      nome: String(f.get('nome')).trim(),
      codigo_barras: String(f.get('codigo_barras')).trim() || null,
      unidade: String(f.get('unidade')),
      preco_venda: Number(f.get('preco_venda')),
      estoque_minimo: Number(f.get('estoque_minimo')),
      ativo: f.get('ativo') === 'on',
    }
    void enviar(async () => {
      const { error } = editando
        ? await supabase.from('produtos').update(dados).eq('id', editando.id)
        : await supabase.from('produtos').insert(dados)
      if (error) throw error
      await recarregar()
      setEditando(null)
      setVersao((v) => v + 1)
      return `"${dados.nome}" salvo.`
    })
  }

  return (
    <>
      {unidades.length > 0 && (
        <form key={`${editando?.id}-${versao}`} onSubmit={(e) => { e.preventDefault(); salvar(new FormData(e.currentTarget)) }}>
          <h2>{editando ? `Editar "${editando.nome}"` : 'Novo produto'}</h2>
          <label className="largo">Nome<input name="nome" required pattern=".*\S.*" defaultValue={editando?.nome} /></label>
          <label>Código de barras (opcional)<input name="codigo_barras" defaultValue={editando?.codigo_barras ?? ''} /></label>
          <label>
            Unidade
            <select name="unidade" defaultValue={editando?.unidade ?? 'un'}>
              {unidades.map((u) => <option key={u}>{u}</option>)}
            </select>
          </label>
          <label>Preço de venda (R$)<input name="preco_venda" type="number" min="0" step="0.01" required defaultValue={editando?.preco_venda} /></label>
          <label>Estoque mínimo<input name="estoque_minimo" type="number" min="0" step="0.001" required defaultValue={editando?.estoque_minimo ?? 0} /></label>
          <label className="marcar"><input name="ativo" type="checkbox" defaultChecked={editando?.ativo ?? true} /> Ativo</label>
          <div className="acoes">
            <button className="principal" disabled={enviando}>Salvar</button>
            {editando && <button type="button" onClick={() => setEditando(null)}>Cancelar</button>}
          </div>
        </form>
      )}
      <Mensagem aviso={aviso} />
      <div className="tabela">
        <table>
          <thead><tr><th>Nome</th><th>Código</th><th className="num">Preço</th><th className="num">Mínimo</th><th>Situação</th><th /></tr></thead>
          <tbody>
            {produtos.map((p) => (
              <tr key={p.id}>
                <td>{p.nome}</td><td>{p.codigo_barras ?? '-'}</td><td className="num">{reais(p.preco_venda)}</td>
                <td className="num">{qtd(p.estoque_minimo)} {p.unidade}</td><td>{p.ativo ? 'Ativo' : 'Inativo'}</td>
                <td><button onClick={() => { setEditando(p); scrollTo(0, 0) }} aria-label={`Editar ${p.nome}`}>Editar</button></td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
      {produtos.length === 0 && <p>Nenhum produto cadastrado ainda.</p>}
    </>
  )
}
