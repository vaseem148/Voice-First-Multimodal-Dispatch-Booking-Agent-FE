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
  // For a moment there is neither of them: when the first sentence turns the greeting into a conversation.
  const { text: way } = await find(page, new RegExp(`${words.field.source}|^${words.instead}$`))
  if (way === words.instead) await press(page, words.instead)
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

const STEPS = ['I am leaving', 'I am here', 'Start working', 'Finish']

/** One step of the job after the other, from whichever comes next up to this one. */
export async function work(page, last) {
  for (;;) {
    const { text: step } = await find(page, new RegExp(`^(${STEPS.join('|')})$`))
    if (STEPS.indexOf(step) > STEPS.indexOf(last)) return
    // The button of the next step stands where the last one was, and a second tap right after the first is not meant for it.
    await wait(1000)
    await press(page, step)
    if (step === 'Finish') return
    await gone(page, step)
    // The app offers to open the navigation.
    if (step === 'I am leaving') {
      await press(page, 'Not now')
      await gone(page, 'Not now')
    }
  }
}

/** Says yes to every job of this page that waits for an answer. */
async function accept(page) {
  for (;;) {
    const { length: waiting } = (await elements(page)).filter((e) => e.text === 'Accept')
    if (waiting === 0) return
    await press(page, 'Accept', { first: true })
    // It goes to its place in the day.
    await wait(1000)
  }
}

/**
 * Brings the day of a technician to a job that can begin, and says whether there is one. If not, it helps to sign in again: whoever does that is given a new
 * job, but not before the last one is finished and every offer is answered, also one for tomorrow.
 */
export async function canBegin(page, photo) {
  await find(page, /\n\d\d:\d\d$/, { first: true })
  if ((await elements(page)).some((e) => STEPS.indexOf(e.text) > 0)) {
    await work(page, 'Finish')
    await finish(page, photo)
    return false
  }
  await accept(page)
  if ((await elements(page)).some((e) => e.text === 'I am leaving')) return true
  await press(page, 'The next day')
  await find(page, 'Accept', { first: true })
  await accept(page)
  return false
}

/** What was done, with a photo of it. */
export async function finish(page, photo) {
  await find(page, 'What did you do?')
  const [chooser] = await Promise.all([page.waitForFileChooser(), press(page, /^Choose a photo$|or choose them$/)])
  await chooser.accept([photo])
  await find(page, 'Remove photo 1')
  await press(page, 'Done')
  await gone(page, 'What did you do?')
}
