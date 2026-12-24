// What people do in the app, in words that both scripts use.
import { elements, find, gone, press, type, wait } from './browser.mjs'

export const EN = {
  customer: 'Customer',
  technician: 'Technician',
  dispatcher: 'Dispatcher',
  administrator: 'Administrator',
  // The second name is that of the first sentence in a wide window.
  field: /^(Write here|Write instead of speaking)$/,
  instead: 'Type instead',
  send: 'Send',
  yes: /^Yes, /,
}
export const AR = {
  customer: 'عميل',
  technician: 'فني',
  dispatcher: 'موظف توزيع',
  administrator: 'مدير',
  field: /^(اكتب هنا|اكتب بدلاً من الكلام)$/,
  instead: 'اكتب بدلاً من ذلك',
  send: 'إرسال',
  yes: /^نعم، /,
}

export const pathOf = (page) => new URL(page.url()).pathname

export async function reaches(page, where) {
  const until = Date.now() + 30_000
  while (!(typeof where === 'string' ? pathOf(page) === where : where(pathOf(page)))) {
    if (Date.now() > until) throw new Error(`still at ${pathOf(page)}`)
    await wait(100)
  }
}

/** Through one of the four doors of the first page. */
export async function enter(page, role, words = EN) {
  await press(page, new RegExp(`^${words[role]}`), { timeout: 60_000 })
  await reaches(page, (path) => path !== '/' && path !== '/ar')
  // A mouse that is left lying where a button was points at something else now.
  if (!page.viewport().hasTouch) await page.mouse.move(page.viewport().width / 2, 4)
}

/** Writes something in the conversation: in a wide window the field is always there, on a phone it stands behind a button at first. */
export async function say(page, text, words = EN) {
  if (!(await elements(page)).some((e) => words.field.test(e.text))) await press(page, words.instead)
  await type(page, words.field, text)
  if (page.viewport().hasTouch) await press(page, words.send)
  else await page.keyboard.press('Enter')
  await find(page, text)
}

/** Says yes to the price. When the wished time is full, Nida offers others: then it is the first of them. */
export async function agree(page, words = EN) {
  const until = Date.now() + 20_000
  while (Date.now() < until) {
    const buttons = (await elements(page)).filter((e) => e.role === 'button')
    if (buttons.some((e) => words.yes.test(e.text))) break
    const other = buttons.find((e) => /[\d٠-٩]–[\d٠-٩]/.test(e.text))
    if (other) {
      await press(page, other.text)
      break
    }
    await wait(200)
  }
  await press(page, words.yes)
}

/** The name of a guest, as it stands in their menu: the demo gives everybody another one. */
export async function nameOf(page) {
  await press(page, 'Menu')
  await find(page, 'Sign out')
  const { text } = (await elements(page)).find((e) => e.role === 'h2')
  await press(page, 'Close')
  await gone(page, 'Sign out')
  return text
}
