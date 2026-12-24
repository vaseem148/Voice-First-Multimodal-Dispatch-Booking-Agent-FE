// Uses the app like people do, in a real Chrome against the real server, and fails when something is not as it should be, also when the console of the
// browser says a single word.
//
//   the server on port 4019 with its demo company, the built app on port 3019 (README, "Quick start")
//   pnpm drive [part of a name]          PICTURES=folder keeps a picture of every page of a check that has failed
import assert from 'node:assert/strict'
import { mkdtempSync, writeFileSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { join } from 'node:path'
import { elements, find, go, gone, launch, PHONE, press, type, visit, wait, WIDE } from './browser.mjs'
import { inArabic, pagesOf, SIZES } from './pages.mjs'
import { agree, AR, EN, enter, nameOf, reaches, say } from './people.mjs'
import { wall } from './photo.mjs'
import { hear, isSpeaking, said, withEars } from './voice.mjs'

const only = (process.argv[2] ?? '').toLowerCase()
const browser = await launch()
const problems = []
const results = { ok: 0, failed: 0 }

async function check(name, work) {
  if (!name.toLowerCase().includes(only)) return
  const from = Date.now()
  const before = problems.length
  const pages = []
  /** Somebody of the demo company at a device of their own. */
  const person = async (role, options = {}) => {
    const page = await visit(browser, { problems, ...options })
    pages.push(page)
    if (role) await enter(page, role, options.address === '/ar' ? AR : EN)
    return page
  }
  try {
    await work(person)
    assert.deepEqual(problems.slice(before), [], 'the console of the browser')
    results.ok++
    console.log(`ok    ${name} (${((Date.now() - from) / 1000).toFixed(1)} s)`)
  } catch (e) {
    results.failed++
    console.log(`FAIL  ${name}\n      ${String(e.stack ?? e).split('\n').slice(0, 8).join('\n      ')}`)
    if (process.env.PICTURES) {
      for (const [i, page] of pages.entries()) {
        await page.screenshot({ path: join(process.env.PICTURES, `failed-${results.failed}-${i + 1}.png`) }).catch(() => {})
      }
    }
  }
  for (const page of pages) await page.browserContext().close().catch(() => {})
}

// -------------------------------------------------------------------------------------------------------------------------------------------------

await check('a guest says one sentence, says yes, follows the van and cancels', async (person) => {
  const guest = await person('customer', { size: PHONE })
  await reaches(guest, '/talk')
  await say(guest, 'My AC is not cooling, please come as soon as you can to Marina Gate 2, flat 1804')
  await agree(guest)
  await find(guest, /^Booked\nND-\d{6}/)
  await press(guest, /^(Follow|See the booking)$/, { last: true })
  await reaches(guest, (path) => path.startsWith('/bookings/'))
  // Somebody accepts, gets into the van and drives off: that takes a moment, as in life.
  await find(guest, / is on the way/, { timeout: 180_000 })
  await press(guest, 'Cancel')
  await find(guest, /has already left\. Cancelling costs AED/)
  await press(guest, 'Cancel the visit', { last: true })
  await find(guest, /The visit is cancelled|This visit is cancelled/)
})

await check('a visit is booked for a day and moved in the same conversation', async (person) => {
  const guest = await person('customer')
  await say(guest, 'My washing machine drain is blocked in JVC, any time in three days is fine')
  await agree(guest)
  await find(guest, /^Booked\nND-\d{6}/)
  await press(guest, 'See the booking')
  await press(guest, 'Change the time')
  await reaches(guest, '/talk')
  await agree(guest)
  await find(guest, /^Moved|^Booked\nND-\d{6}/, { last: true })
})

await check('somebody speaks: the words appear, the answer is read aloud, a tap makes it quiet and listens again', async (person) => {
  const guest = await person('customer', { size: PHONE, before: withEars('open') })
  await press(guest, /^Tap and speak/)
  await find(guest, /^Listening\. Tap to send/)
  await hear(guest, 'my AC is not cooling')
  await find(guest, /my AC is not cooling/i)
  await hear(guest, 'my AC is not cooling can someone come tomorrow after six I am in JVC')
  // A pause is enough, nobody has to press anything.
  await find(guest, /^Tap to interrupt/)
  await wait(700)
  assert.notEqual((await said(guest)).length, 0, 'nothing was read aloud')
  await press(guest, /^Tap to interrupt/)
  await find(guest, /^Listening\. Tap to send/)
  assert.equal(await isSpeaking(guest), false, 'still talking')
  await hear(guest, 'yes please')
  await press(guest, /^Listening\. Tap to send/)
  await find(guest, /^Booked\nND-\d{6}/)
})

await check('a browser that cannot listen, or may not: the page says why, and one writes', async (person) => {
  const deaf = await person('customer', { size: PHONE, before: withEars('none') })
  await find(deaf, /^This browser cannot listen/)
  await say(deaf, 'My AC is not cooling')
  await find(deaf, /The community is enough/)
  const refused = await person('customer', { size: PHONE, before: withEars('refused') })
  await press(refused, /^Tap and speak/)
  await find(refused, /^Nida may not use the microphone/)
  await say(refused, 'My AC is not cooling')
  await find(refused, /The community is enough/)
})

await check('a dispatcher takes over, writes as a person and hands back with a note', async (person) => {
  const guest = await person('customer', { size: PHONE })
  const desk = await person('dispatcher')
  const name = await nameOf(guest)
  await say(guest, 'My sink is leaking')
  await say(guest, 'I want to talk to a person')
  await press(desk, new RegExp(`^${name}, Wants to talk to a person`))
  await find(desk, 'My sink is leaking')
  await press(desk, 'Take over')
  await find(guest, /is answering now/)
  await type(desk, /^Your message/, 'Good afternoon, this is Mariam. Which building is it?')
  await desk.keyboard.press('Enter')
  await find(guest, 'Good afternoon, this is Mariam. Which building is it?')
  await say(guest, 'Marina Gate 2, the kitchen on the 18th floor')
  await find(desk, 'Marina Gate 2, the kitchen on the 18th floor')
  await press(desk, 'Hand back to Nida')
  await type(desk, /^Note for Nida/, 'The sink in Marina Gate 2 leaks. Offer the next free visit.')
  await press(desk, 'Hand back to Nida', { last: true })
  await find(guest, 'Nida is answering again')
  await find(desk, 'Take over')
})

await check('somebody in danger: numbers at once, the desk hears of it, nobody sells anything', async (person) => {
  const desk = await person('dispatcher')
  const guest = await person('customer', { size: PHONE })
  await say(guest, 'I smell gas in the kitchen')
  await find(guest, /Civil Defence/)
  await find(desk, /Smell of gas/)
  await press(desk, 'Take over')
  await find(guest, /is answering now/)
  await press(desk, 'Everyone is safe')
  await press(desk, 'Everyone is safe', { last: true })
  await gone(desk, /Smell of gas/)
})

await check('a technician takes a job, works through it and finishes with a photo', async (person) => {
  const file = join(mkdtempSync(join(tmpdir(), 'nida-')), 'proof.png')
  writeFileSync(file, wall())
  const technician = await person('technician', { size: PHONE })
  await reaches(technician, '/jobs')
  await find(technician, /^(Accept|I am leaving|I am here|Start working|Finish)$/)
  // An offer waits here, unless Rashid's day is full after many runs of this script.
  if ((await elements(technician)).some((e) => e.text === 'Accept')) {
    await press(technician, 'Accept')
    await wait(1000)
  }
  // His day has begun already: whichever step comes next is taken, up to the last one.
  for (let step = ''; step !== 'Finish'; ) {
    step = (await find(technician, /^(I am leaving|I am here|Start working|Finish)$/)).text
    // The button of the next step stands where the last one was, and a second tap right after the first is not meant for it.
    await wait(1000)
    await press(technician, step)
    if (step === 'Finish') break
    await gone(technician, step)
    if (step === 'I am leaving' && (await elements(technician)).some((e) => e.text === 'Not now')) await press(technician, 'Not now')
  }
  await find(technician, 'What did you do?')
  const [chooser] = await Promise.all([technician.waitForFileChooser(), press(technician, /^Choose a photo$|or choose them$/)])
  await chooser.accept([file])
  await find(technician, 'Remove photo 1')
  await press(technician, 'Done')
  await gone(technician, 'What did you do?')
})

await check('in Arabic: a guest books, everything is mirrored, the desk reads both languages', async (person) => {
  const guest = await person('customer', { size: PHONE, address: '/ar' })
  assert.deepEqual(await guest.evaluate(() => [document.documentElement.lang, document.documentElement.dir]), ['ar', 'rtl'])
  await say(guest, 'المكيف ما يبرد، أبي أحد يجي باچر الصبح في مرسى دبي', AR)
  await agree(guest, AR)
  await find(guest, /^تم الحجز\n/)
  const desk = await person('dispatcher', { address: '/ar' })
  const board = await find(desk, 'اللوحة')
  assert.ok(board.x > WIDE.width / 2, 'the navigation stands on the right')
  await find(desk, 'محادثات الآن')
})

await check('the simulator of the WhatsApp-style channel: words, buttons, what goes over the wire, another customer', async (person) => {
  const desk = await person('dispatcher')
  await go(desk, '/desk/simulator')
  await find(desk, 'A simulator. Nida is not connected to Meta or WhatsApp.')
  await type(desk, EN.field, 'My AC is not cooling')
  await desk.keyboard.press('Enter')
  await find(desk, /The community is enough/)
  await find(desk, 'Comes in')
  await find(desk, /"whatsapp_business_account"/)
  await press(desk, 'Dubai Marina')
  await find(desk, /Which day and time/)
  await press(desk, 'Tomorrow after six')
  await press(desk, EN.yes)
  await find(desk, /ND-\d{6}/)
  await press(desk, 'Another customer')
  await find(desk, 'Write to Nida as a customer would')
})

for (const role of ['nobody', 'customer', 'technician', 'administrator']) {
  await check(`every page for ${role} in four sizes, both looks and both languages`, async (person) => {
    const page = await person(role === 'nobody' ? null : role)
    for (const { address: english } of await pagesOf(role, page)) {
      for (const [address, arabic] of [[english, false], [inArabic(english), true]]) {
        await go(page, address)
        // The window changes its size and the evening comes while the page is open.
        for (const [i, size] of Object.values(SIZES).entries()) {
          const dark = (i % 2 === 0) !== arabic
          await page.setViewport({ ...size, deviceScaleFactor: 1 })
          await page.emulateMediaFeatures([{ name: 'prefers-color-scheme', value: dark ? 'dark' : 'light' }])
          await wait(700)
          const { outside, nameless, headings } = await layout(page)
          assert.deepEqual(outside, [], `sticks out of ${address} at ${size.width}`)
          assert.deepEqual(nameless, [], `without a name on ${address} at ${size.width}`)
          assert.ok(headings > 0, `no heading on ${address} at ${size.width}`)
        }
      }
    }
  })
}

/** What sticks out of the screen, except in something that can be scrolled sideways; what can be pressed and has no name; how many headings there are. */
function layout(page) {
  return page.evaluate(() => {
    const scrolls = (e) => {
      for (let p = e.parentElement; p; p = p.parentElement) if (/scroll|auto|hidden/.test(p.style?.overflowX ?? '')) return true
      return false
    }
    const all = (what) => [...document.querySelectorAll(what.split(',').map((one) => `flt-semantics-host ${one}`).join())]
    const name = (e) => (e.getAttribute('aria-label') ?? (e.textContent || e.placeholder) ?? '').trim()
    return {
      outside: all('flt-semantics,a,input')
        .filter((e) => {
          const box = e.getBoundingClientRect()
          return e.textContent && box.width > 1 && (box.left < -1 || box.right > innerWidth + 1) && !scrolls(e)
        })
        .map((e) => name(e).slice(0, 80)),
      nameless: all('[role=button],[role=link],[role=tab],[role=switch],[role=checkbox],a,input,textarea')
        .filter((e) => !name(e) && e.getBoundingClientRect().width > 1)
        .map((e) => e.outerHTML.slice(0, 160)),
      headings: all('h1,h2,h3,[role=heading]').length,
    }
  })
}

await check('the network goes away while somebody writes, and nothing is lost or sent twice', async (person) => {
  const guest = await person('customer', { size: PHONE })
  await say(guest, 'I have a flat tyre')
  guest.expects = /ERR_INTERNET_DISCONNECTED|ERR_NETWORK_CHANGED|WebSocket/
  await guest.setOfflineMode(true)
  await say(guest, 'I am in Business Bay')
  await wait(2500)
  await guest.setOfflineMode(false)
  await find(guest, /Business Bay/)
  await find(guest, EN.yes, { timeout: 40_000 })
  const said = (await elements(guest)).filter((e) => e.text === 'I am in Business Bay' && e.role !== 'span')
  assert.equal(said.length, 1)
})

await check('with the keyboard alone a dispatcher opens a job and comes back', async (person) => {
  const desk = await person('dispatcher')
  await find(desk, /in hand|late/)
  const focused = () => desk.evaluate(() => document.activeElement?.getAttribute('aria-label') ?? document.activeElement?.textContent ?? '')
  let tabs = 0
  while (!/^(On time|At risk|Late),/.test(await focused())) {
    assert.ok(++tabs < 60, `no job after 60 steps, at: ${await focused()}`)
    await desk.keyboard.press('Tab')
    await wait(40)
  }
  await desk.keyboard.press('Enter')
  await find(desk, /^ND-\d{6}/)
  assert.match(new URL(desk.url()).search, /^\?job=/)
  await desk.keyboard.press('Escape')
  await find(desk, 'Talking now')
})

console.log(`\n${results.ok} passed, ${results.failed} failed`)
await browser.close()
process.exit(results.failed ? 1 : 0)
