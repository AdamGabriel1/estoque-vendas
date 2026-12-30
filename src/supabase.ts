import { createClient } from '@supabase/supabase-js'

export const supabase = createClient(import.meta.env.VITE_SUPABASE_URL, import.meta.env.VITE_SUPABASE_KEY)

export type Produto = {
  id: number
  nome: string
  codigo_barras: string | null
  unidade: string
  preco_venda: number
  estoque_minimo: number
  ativo: boolean
  saldo: number
  abaixo_do_minimo: boolean
}

export type Movimentacao = {
  id: number
  tipo: 'entrada' | 'venda' | 'ajuste'
  quantidade: number
  custo_unitario: number | null
  venda_id: number | null
  motivo: string | null
  data_movimento: string
}

// O Supabase devolve no máximo 1000 linhas por consulta, por isso busca em páginas.
export async function buscarProdutos(): Promise<Produto[]> {
  const todos: Produto[] = []
  for (;;) {
    const { data, error } = await supabase
      .from('estoque').select('*').order('nome').order('id').range(todos.length, todos.length + 999)
    if (error) throw error
    todos.push(...data)
    if (data.length < 1000) return todos
  }
}
