import { expect, test } from 'claude-code/testing'

import { afterLook, updateRepo } from '../hooks/upkeep'

test('a look that reads no version keeps the one read last', async () => {
  expect(afterLook({ at: 1, latest: '0.41.0', notified: '0.41.0' }, undefined, 9)).toEqual({ at: 9, latest: '0.41.0', notified: '0.41.0' })
  expect(afterLook({ at: 1, latest: '0.41.0' }, '0.41.1', 9)).toEqual({ at: 9, latest: '0.41.1' })
  expect(afterLook({ at: 0 }, undefined, 9)).toEqual({ at: 9, latest: undefined })
})

test('updates are looked for on the repository update.repo names, else on cockpit\'s own', async () => {
  expect(updateRepo({ update: { repo: 'acme/cockpit' } })).toBe('acme/cockpit')
  expect(updateRepo({ update: { repo: ' acme/cockpit ' } })).toBe('acme/cockpit')
  expect(updateRepo({})).toBe('quaresc/cockpit')
  expect(updateRepo({ update: { repo: 'acme' } })).toBe('quaresc/cockpit')
  for (const odd of ['acme//cockpit', 'acme/cockpit/', 'ac me/cockpit', '../cockpit']) expect(updateRepo({ update: { repo: odd } })).toBe('quaresc/cockpit')
})
