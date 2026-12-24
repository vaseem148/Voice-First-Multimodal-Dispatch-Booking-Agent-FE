// What drive.mjs and pictures.mjs share: a Chrome that is already on the computer, and people in it.
//
// Flutter paints the app on a canvas. What a screen reader is told stands next to it as elements with roles and labels, and that is what these
// scripts look for and press: when they find their way, somebody who does not see the page finds it as well.
import { existsSync } from 'node:fs'
import puppeteer from 'puppeteer-core'

export const SITE = process.env.SITE ?? 'http://localhost:3019'

const chrome = [
  process.env.CHROME,
  'C:/Program Files/Google/Chrome/Application/chrome.exe',
  '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',
  '/usr/bin/google-chrome',
  '/usr/bin/chromium',
].find((path) => path && existsSync(path))

/** Opens Chrome when there is something to look at. */
export async function launch() {
  const answer = await fetch(`${SITE}/api/health`).catch(() => null)
  if (!answer?.ok) {
    console.error(`${SITE} ${answer ? 'is there, its server is not' : 'does not answer'}. "Quick start" in the README says how both are started.`)
    process.exit(1)
  }
  return puppeteer.launch({
    executablePath: chrome,
    // The microphone is a beep, nobody is asked for it, and nobody has to listen to the tests.
    args: [
      '--mute-audio',
      '--ignore-gpu-blocklist',
      '--enable-unsafe-swiftshader',
      '--use-fake-device-for-media-stream',
      '--use-fake-ui-for-media-stream',
      '--lang=en-GB',
      ...(process.env.CI ? ['--no-sandbox'] : []),
    ],
  })
}

export const wait = (ms) => new Promise((done) => setTimeout(done, ms))

export const PHONE = { width: 390, height: 844 }
export const WIDE = { width: 1440, height: 900 }

/** A person at a device: a browser profile of their own. `before` can change the browser before the app is there. */
export async function visit(browser, { address = '/', size = WIDE, dark = false, problems, context, ratio = 1, before } = {}) {
  const profile = context ?? (await browser.createBrowserContext())
  const page = await profile.newPage()
  const phone = size.width < 600
  await page.setViewport({ ...size, deviceScaleFactor: ratio, isMobile: phone, hasTouch: phone })
  await page.emulateMediaFeatures([{ name: 'prefers-color-scheme', value: dark ? 'dark' : 'light' }])
  page.on('pageerror', (e) => problems?.push(`${page.url()}: ${e.message}`))
  page.on('console', (m) => {
    if ((m.type() === 'error' || m.type() === 'warn') && !page.expects?.test(m.text())) problems?.push(`${page.url()}: ${m.text()}`)
  })
  page.on('response', (r) => {
    if (r.status() >= 500) problems?.push(`${r.status()} ${r.url()}`)
  })
  await before?.(page)
  await go(page, address)
  return page
}

/** Opens an address and waits until the app has painted and told its elements. */
export async function go(page, address) {
  await page.goto(SITE + address, { waitUntil: 'load' })
  await listen(page)
}

export async function listen(page) {
  await page.waitForSelector('flt-semantics-placeholder, flt-semantics[id]', { timeout: 60_000 })
  // The sign of the start still lies above everything until the first picture is there.
  await page.waitForFunction(() => !document.getElementById('splash'), { timeout: 60_000 })
  // A click exactly into the middle, as screen readers do it.
  await page.evaluate(() => {
    const it = document.querySelector('flt-semantics-placeholder')
    if (!it) return
    const box = it.getBoundingClientRect()
    it.dispatchEvent(
      new MouseEvent('click', { bubbles: true, clientX: box.left + box.width / 2, clientY: box.top + box.height / 2 }),
    )
  })
  await page.waitForSelector('flt-semantics[id]', { timeout: 60_000 })
}

/** Every element that says something: what it says, what it is and where it is. */
export const elements = (page) =>
  page.evaluate(() =>
    [...document.querySelectorAll('flt-semantics-host *')]
      .map((e) => {
        const own = [...e.childNodes].filter((n) => n.nodeType === 3 || n.localName === 'span').map((n) => n.textContent)
        const text = e.getAttribute('aria-label') ?? (e.localName === 'input' || e.localName === 'textarea' ? e.placeholder : own.join(''))
        const box = e.getBoundingClientRect()
        return { text: (text ?? '').trim(), role: e.getAttribute('role') ?? e.localName, x: box.x, y: box.y, width: box.width, height: box.height }
      })
      .filter((e) => e.text && e.width > 0 && e.height > 0),
  )

const fits = (text, wanted) => (wanted instanceof RegExp ? wanted.test(text) : text === wanted || text.split('\n').includes(wanted))

/** Waits for an element that says this: a text or a pattern. Of several it takes the smallest, or the first or the last in reading order. */
export async function find(page, wanted, { timeout = 20_000, first = false, last = false } = {}) {
  const until = Date.now() + timeout
  for (;;) {
    const all = (await elements(page)).filter((e) => fits(e.text, wanted))
    // The smallest one is the thing itself and not something around it.
    const found = last ? all.at(-1) : first ? all[0] : all.sort((a, b) => a.width * a.height - b.width * b.height)[0]
    if (found) return found
    if (Date.now() > until) {
      const said = (await elements(page)).map((e) => e.text.replaceAll('\n', ' / ')).slice(0, 60)
      throw new Error(`not found: ${wanted}. The page says: ${[...new Set(said)].join(' | ').slice(0, 1500)}`)
    }
    await wait(100)
  }
}

export async function gone(page, wanted, { timeout = 20_000 } = {}) {
  const until = Date.now() + timeout
  while ((await elements(page)).some((e) => fits(e.text, wanted))) {
    if (Date.now() > until) throw new Error(`still there: ${wanted}`)
    await wait(100)
  }
}

/** Scrolls with a finger or the wheel until something lies on the screen. */
async function reveal(page, wanted, options) {
  const { width, height, hasTouch } = page.viewport()
  for (let tries = 0; ; tries++) {
    const at = await find(page, wanted, options)
    const middle = at.y + at.height / 2
    if ((middle > 8 && middle < height - 8) || tries === 12) return at
    const way = Math.max(-300, Math.min(300, middle - height / 2))
    if (hasTouch) {
      // Below the head of a page, where most pages scroll.
      const from = way > 0 ? height - 60 : height * 0.6
      await page.touchscreen.touchStart(width / 2, from)
      for (let i = 1; i <= 10; i++) {
        await page.touchscreen.touchMove(width / 2, from - (way * i) / 10)
        await wait(16)
      }
      await page.touchscreen.touchEnd()
    } else {
      await page.mouse.move(Math.max(8, Math.min(width - 8, at.x + at.width / 2)), height / 2)
      await page.mouse.wheel({ deltaY: way })
    }
    await wait(500)
  }
}

/** Presses something with the mouse or a finger, in its middle. */
export async function press(page, wanted, options) {
  let at = await reveal(page, wanted, options)
  // Panels slide in and answers push things aside: it is pressed once it has kept its place for a moment.
  for (let i = 0, still = 0; i < 40 && still < 3; i++) {
    await wait(80)
    const now = await find(page, wanted, options)
    still = Math.abs(now.x - at.x) < 1 && Math.abs(now.y - at.y) < 1 ? still + 1 : 0
    at = now
  }
  const [x, y] = [at.x + at.width / 2, at.y + at.height / 2]
  if (page.viewport().hasTouch) await page.touchscreen.tap(x, y)
  else {
    // As a hand does it: there first, then down, then up.
    await page.mouse.move(x, y)
    await wait(80)
    await page.mouse.down()
    await wait(60)
    await page.mouse.up()
  }
  return at
}

/** Writes into a field that has this label, and looks whether everything has arrived there. */
export async function type(page, label, text) {
  const writing = () => ['INPUT', 'TEXTAREA'].includes(document.activeElement?.tagName)
  for (let tries = 0; ; tries++) {
    await press(page, label)
    const focused = await page.waitForFunction(writing, { timeout: 3_000 }).then(() => true, () => false)
    if (focused) {
      await wait(200)
      await page.keyboard.type(text, { delay: 8 })
      const there = await page
        .waitForFunction((text) => document.activeElement?.value?.includes(text), { timeout: 3_000 }, text)
        .then(() => true, () => false)
      if (there) return
    }
    if (tries === 2) throw new Error(`nothing can be written into: ${label}`)
  }
}
