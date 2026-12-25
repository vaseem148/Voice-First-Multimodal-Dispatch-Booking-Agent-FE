// Takes the pictures of the README from the running app, or one of every page for looking at them:
//   pnpm pictures [name]              docs/pictures/*.webp
//   pnpm pictures all <folder>        every page of every role in four sizes, light and evening, English and Arabic
import { mkdir, writeFile } from 'node:fs/promises'
import { join } from 'node:path'
import sharp from 'sharp'
import { find, go, launch, PHONE, press, type, visit, wait, WIDE } from './browser.mjs'
import { inArabic, pagesOf, SIZES } from './pages.mjs'
import { agree, AR, EN, enter, nameOf, reaches, say } from './people.mjs'

const PLACE = join(import.meta.dirname, '../docs/pictures')
const [what, folder = 'pictures'] = process.argv.slice(2)
const browser = await launch()

/** What is on the screen, without a pointer above anything and with every movement at its end. */
async function picture(page, pause = 1500) {
  if (!page.viewport().hasTouch) await page.mouse.move(page.viewport().width / 2, 2)
  await wait(pause)
  return page.screenshot()
}

/** As good as it can be without making this page heavy. */
async function save(name, image) {
  let picture
  for (let quality = 90; quality >= 50; quality -= 5) {
    picture = await sharp(image).webp({ quality }).toBuffer({ resolveWithObject: true })
    if (picture.info.size < 280_000) break
  }
  await writeFile(join(PLACE, `${name}.webp`), picture.data)
  console.log(`${name}: ${picture.info.width} x ${picture.info.height}, ${Math.round(picture.info.size / 1000)} kB`)
}

/** Phones next to each other on the ground of the app. */
async function phones(pictures, ground) {
  const [width, height, gap, edge] = [PHONE.width * 2, PHONE.height * 2, 56, 72]
  const corners = Buffer.from(`<svg width="${width}" height="${height}"><rect width="${width}" height="${height}" rx="72"/></svg>`)
  const line = Buffer.from(
    `<svg width="${width}" height="${height}"><rect x="2" y="2" width="${width - 4}" height="${height - 4}" rx="70" fill="none" stroke="#171C4A" stroke-opacity=".18" stroke-width="4"/></svg>`,
  )
  const layers = await Promise.all(
    pictures.map(async (image, i) => ({
      input: await sharp(image)
        .resize(width, height)
        .composite([{ input: corners, blend: 'dest-in' }, { input: line }])
        .png()
        .toBuffer(),
      left: edge + i * (width + gap),
      top: edge,
    })),
  )
  const sheet = sharp({
    create: { width: 2 * edge + pictures.length * width + (pictures.length - 1) * gap, height: height + 2 * edge, channels: 3, background: ground },
  })
  const whole = await sheet.composite(layers).png().toBuffer()
  return sharp(whole).resize({ width: 1600 }).png().toBuffer()
}

const README = {
  /** One sentence, a price, somebody on the way. */
  async 'one-sentence'(save) {
    const guest = await visit(browser, { size: PHONE, ratio: 2 })
    await enter(guest, 'customer')
    await say(guest, 'My AC is not cooling, I am at Marina Gate 2, flat 1804. Can someone come now?')
    await find(guest, EN.yes)
    const offer = await picture(guest)
    await agree(guest)
    await find(guest, /^Booked\nND-\d{6}/)
    const booked = await picture(guest)
    await press(guest, /^(Follow|See the booking)$/, { last: true })
    await reaches(guest, (path) => path.startsWith('/bookings/'))
    await find(guest, / is on the way/, { timeout: 180_000 })
    await wait(20_000)
    await save(await phones([offer, booked, await picture(guest)], '#FFF1E4'))
  },

  /** The board while a handful of customers talk, each as far as it says here, and one promise is getting close. */
  async board(save) {
    for (const [words, ...sentences] of [
      [EN, 'My sink is leaking in Marina Gate 2, can someone come tomorrow after six?', 'Can I talk to a person first?'],
      [EN, 'I need a tow truck in Business Bay'],
      [AR, 'المكيف ما يبرد، أنا في مرسى دبي، أبي أحد يجي باچر الصبح'],
      [EN, 'There is a blocked drain in our kitchen in Al Barsha'],
      [EN, 'My car does not start'],
      [EN, 'My AC is dripping water, I am in Mirdif, please come tomorrow morning'],
    ]) {
      const guest = await visit(browser, { size: PHONE, address: words === AR ? '/ar' : '/' })
      await enter(guest, 'customer', words)
      for (const sentence of sentences) await say(guest, sentence, words)
      await wait(2500)
      await guest.browserContext().close()
    }
    const desk = await visit(browser, { size: WIDE, ratio: 1.5 })
    await enter(desk, 'administrator')
    // In a company that was just built it takes some minutes until a promise is at risk.
    await find(desk, /^At risk, /, { timeout: 20 * 60_000 })
    await wait(5000)
    await save(await picture(desk))
  },

  /** Somebody who wants a person, and a dispatcher who reads what was understood and which tools were called. */
  async takeover(save) {
    const guest = await visit(browser, { size: PHONE })
    await enter(guest, 'customer')
    const name = await nameOf(guest)
    await say(guest, 'My sink is leaking in Marina Gate 2, can someone come tomorrow after six?')
    await find(guest, EN.yes)
    await say(guest, 'Can I talk to a person first?')
    const desk = await visit(browser, { size: WIDE, dark: true, ratio: 1.5 })
    await enter(desk, 'dispatcher')
    await press(desk, new RegExp(`^${name}, Wants to talk to a person`))
    await press(desk, 'Take over')
    await type(desk, /^Your message/, 'Hello, this is Mariam. The price includes the first hour of work and VAT. Shall I hold it for you?')
    await desk.keyboard.press('Enter')
    await find(guest, /Hello, this is Mariam/)
    await say(guest, 'Then yes please, thank you')
    await find(desk, 'Then yes please, thank you')
    await save(await picture(desk))
    await press(desk, 'Hand back to Nida')
    await wait(500)
    await press(desk, 'Hand back to Nida', { last: true })
    await find(guest, 'Nida is answering again')
  },

  /** The same app in Arabic, and the day of a technician. */
  async 'arabic-and-technician'(save) {
    const guest = await visit(browser, { size: PHONE, ratio: 2, address: '/ar' })
    await enter(guest, 'customer', AR)
    await say(guest, 'المكيف ما يبرد، أنا في مرسى دبي، أبي أحد يجي باچر الصبح', AR)
    await find(guest, AR.yes)
    const talk = await picture(guest)
    await go(guest, '/ar/bookings')
    const visits = await picture(guest)
    const technician = await visit(browser, { size: PHONE, ratio: 2 })
    await enter(technician, 'technician')
    await save(await phones([talk, visits, await picture(technician)], '#E2F1FA'))
  },

  async plan(save) {
    const desk = await visit(browser, { size: WIDE, ratio: 1.5 })
    await enter(desk, 'dispatcher')
    await go(desk, '/desk/plan')
    await press(desk, /^Calculate/)
    await find(desk, /^Use this plan/, { timeout: 60_000 })
    await wait(5000)
    await save(await picture(desk))
  },
}

async function forReadme() {
  await mkdir(PLACE, { recursive: true })
  for (const [name, take] of Object.entries(README)) if (!what || what === name) await take((image) => save(name, image))
}

async function everything() {
  await mkdir(folder, { recursive: true })
  for (const role of ['nobody', 'customer', 'technician', 'administrator']) {
    const page = await visit(browser)
    if (role !== 'nobody') await enter(page, role)
    const pages = await pagesOf(role, page)
    for (const [size, port] of Object.entries(SIZES)) {
      await page.setViewport({ ...port, deviceScaleFactor: 1 })
      for (const look of ['light', 'dark']) {
        await page.emulateMediaFeatures([{ name: 'prefers-color-scheme', value: look }])
        for (const language of ['en', 'ar']) {
          for (const { name, address } of pages) {
            await go(page, language === 'ar' ? inArabic(address) : address)
            await wait(2200)
            await page.screenshot({ path: join(folder, `${role}-${name}-${size}-${look}-${language}.png`) })
          }
        }
      }
    }
    await page.browserContext().close()
  }
}

await (what === 'all' ? everything() : forReadme())
await browser.close()
