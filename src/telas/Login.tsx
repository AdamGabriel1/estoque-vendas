import { useState } from 'react'
import { Mensagem } from '../componentes'
import { supabase } from '../supabase'
import type { Aviso } from '../util'

export function Login() {
  const [aviso, setAviso] = useState<Aviso>(null)
  const [enviando, setEnviando] = useState(false)

  async function entrar(dados: FormData) {
    setEnviando(true)
    const { error } = await supabase.auth.signInWithPassword({
      email: String(dados.get('email')), password: String(dados.get('senha')),
    })
    setEnviando(false)
    if (error)
      setAviso({ erro: true, texto: error.code === 'invalid_credentials'
        ? 'E-mail ou senha incorretos.' : 'Não foi possível entrar. Tente de novo em instantes.' })
  }

  return (
    <main className="login">
      <h1>Estoque e vendas</h1>
      <form onSubmit={(e) => { e.preventDefault(); void entrar(new FormData(e.currentTarget)) }}>
        <label>E-mail<input name="email" type="email" autoComplete="username" required /></label>
        <label>Senha<input name="senha" type="password" autoComplete="current-password" required /></label>
        <button className="principal" disabled={enviando}>Entrar</button>
      </form>
      <Mensagem aviso={aviso} />
    </main>
  )
}
