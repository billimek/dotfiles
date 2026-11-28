import type { AgentStatus, Register } from 'claude-code'

const ACTIVE: readonly AgentStatus[] = ['pending', 'running', 'waiting']

export const register: Register = on => {
  on('session.start', ($, e, next) => {
    $.clock.every(2000, async () => {
      const agents = await $.agent.list()
      const count = agents.filter(a => ACTIVE.includes(a.status)).length
      $.ui.status(count > 0 ? `⚙ ${count}` : undefined)
    })

    return next(e)
  })
}
