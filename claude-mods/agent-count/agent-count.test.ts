import { expect, mock, test } from 'claude-code/testing'

test('the status counts only active agents, and clears at zero', async ($, on) => {
  const clock = mock.clock(on)
  const seen: (string | undefined)[] = []
  let statuses = ['running', 'waiting', 'idle', 'completed']

  on('session.start', (_, e) => ({ cwd: e.cwd }))
  on('agent.list', () => ({ value: statuses.map(status => ({ status }) as never) }))
  on('ui.status', (_, e) => {
    seen.push(e.text)
    return { value: undefined }
  })

  await $.session.start({ cwd: '/', surface: 'terminal', isInteractive: true })
  await clock.advance(2000)
  expect(seen.at(-1)).toBe('⚙ 2')

  statuses = ['completed']
  await clock.advance(2000)
  expect(seen.at(-1)).toBe(undefined)
})
