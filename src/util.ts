import { useState } from 'react'

const moeda = new Intl.NumberFormat('pt-BR', { style: 'currency', currency: 'BRL' })
const numero = new Intl.NumberFormat('pt-BR', { maximumFractionDigits: 3 })
export const reais = (v: number) => moeda.format(v)
export const qtd = (v: number) => numero.format(v)
export const dataBr = (iso: string) => iso.split('-').reverse().join('/')
// en-CA formata como AAAA-MM-DD, o formato do <input type="date">.
export const hoje = () => new Intl.DateTimeFormat('en-CA', { timeZone: 'America/Manaus' }).format()

export function mensagemDeErro(e: unknown): string {
  const { code = '', message = '' } = (e ?? {}) as { code?: string; message?: string }
  if (code === '23505') return 'Já existe um produto com esse código de barras.'
  if (code === 'P0001') return message
  // Regras das triggers já vêm em português; as de constraint vêm em inglês.
  if (code === '23514' && !message.startsWith('new row')) return message
  if (/fetch|network/i.test(message))
    return 'Sem conexão com o servidor. Confira o histórico do produto antes de tentar de novo, para não lançar em dobro.'
  return `Não foi possível concluir. Confira os dados e tente de novo. (${code || message})`
}

export type Aviso = { erro: boolean; texto: string } | null

/** Executa uma gravação, bloqueia envio duplo e guarda a mensagem de sucesso ou erro. */
export function useEnvio() {
  const [enviando, setEnviando] = useState(false)
  const [aviso, setAviso] = useState<Aviso>(null)
  async function enviar(acao: () => Promise<string>) {
    if (enviando) return
    setEnviando(true)
    setAviso(null)
    try {
      setAviso({ erro: false, texto: await acao() })
    } catch (e) {
      setAviso({ erro: true, texto: mensagemDeErro(e) })
    } finally {
      setEnviando(false)
    }
  }
  return { enviando, aviso, enviar }
}
