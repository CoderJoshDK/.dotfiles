import type { PluginAPI } from '@ampcode/plugin'
import { execFileSync } from 'node:child_process'
import { createHash } from 'node:crypto'
import { writeFileSync } from 'node:fs'

export const description = 'Lets Rex resume the current thread with `amp threads continue` after a restart.'

// Reports the active thread to Rex through the program resume protocol (OSC 7577).
// https://www.superlogical.com/rex/docs/build/program-resume
export default function (amp: PluginAPI) {
	const token = process.env.OSC7577_TOKEN
	delete process.env.OSC7577_TOKEN
	if (!token) return

	// The plugin runs under the amp CLI without a terminal, so report for amp on amp's tty.
	const ampPID = process.ppid
	let tty: string
	try {
		tty = execFileSync('ps', ['-o', 'tty=', '-p', String(ampPID)], { encoding: 'utf8' }).trim()
	} catch {
		return
	}
	if (!tty || tty.startsWith('?')) return

	amp.activeThread.subscribe((thread) => {
		if (!thread) return
		const argv = ['amp', 'threads', 'continue', thread.id]
		const body = `pid=${ampPID}:time=${Math.floor(Date.now() / 1000)}:argv=${argv
			.map((a) => Buffer.from(a).toString('base64'))
			.join(',')}`
		const mac = createHash('sha256').update(`${body}:${token}`).digest('hex')
		try {
			writeFileSync(`/dev/${tty}`, `\x1b]7577;${body}:mac=${mac}\x1b\\`)
		} catch (e) {
			amp.logger.log(`rex-resume: cannot write to /dev/${tty}: ${e}`)
		}
	})
}
