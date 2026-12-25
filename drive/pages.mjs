// Every page of the app, and the sizes in which it is looked at.
import { go, PHONE, press, SITE, WIDE } from './browser.mjs'
import { reaches } from './people.mjs'

export const SIZES = { phone: PHONE, tablet: { width: 820, height: 1180 }, laptop: { width: 1024, height: 768 }, wide: WIDE }

/** A conversation on the board: who it is, what is going on, what was said last. */
const TALK = /^(?!On time|At risk|Late)[\p{L} .'-]+, [\p{L} ]+, ./u

/** The page or panel that opens behind the first thing that says this. */
const behind = (name, where, row) => ({
  name,
  find: async (page) => {
    await go(page, where)
    await press(page, row, { first: true })
    await reaches(page, () => page.url() !== `${SITE}${where}`)
    return page.url().slice(SITE.length)
  },
})

const PAGES = {
  nobody: ['/', '/sign-in', '/register', '/gallery'],
  customer: ['/talk', '/bookings', behind('booking', '/bookings', /\n(Mon|Tue|Wed|Thu|Fri|Sat|Sun) \d/), '/services', '/conversations', '/settings'],
  technician: ['/jobs', behind('job', '/jobs', /\n\d\d:\d\d$/), '/settings'],
  administrator: [
    '/desk',
    behind('desk-job', '/desk', /^(On time|At risk|Late), /),
    behind('desk-talk', '/desk?show=talks', TALK),
    '/desk/plan',
    '/desk/bookings',
    '/desk/conversations',
    '/desk/units',
    '/desk/figures',
    '/desk/simulator',
    '/desk/services',
    '/desk/people',
    '/desk/activity',
    '/settings',
  ],
}

/** The pages of a role as names and addresses. Those of one booking or one job are looked up first. */
export async function pagesOf(role, page) {
  const found = []
  for (const it of PAGES[role]) {
    if (typeof it === 'string') found.push({ name: it.replace(/\W+/g, '-').replace(/^-/, '') || 'first', address: it })
    else found.push({ name: it.name, address: await it.find(page) })
  }
  return found
}

/** The same page in the other language. */
export const inArabic = (address) => `/ar${address}`.replace(/\/$/, '')
