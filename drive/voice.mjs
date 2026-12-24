// Ears and a mouth for the checks. A recording that a browser understands every time does not exist, so its recognition is one that the script speaks
// for. The voice is the real one of Chrome; it is muted, and what it says is written down.

/** Before the first page of somebody who speaks. `ears`: 'open', 'refused' (the microphone may not be used) or 'none' (a browser that cannot listen). */
export const withEars = (ears) => (page) =>
  page.evaluateOnNewDocument((ears) => {
    window.said = []
    const speak = SpeechSynthesis.prototype.speak
    SpeechSynthesis.prototype.speak = function (sentence) {
      if (sentence.text.trim()) window.said.push(sentence.text)
      return speak.call(this, sentence)
    }
    delete window.SpeechRecognition
    delete window.webkitSpeechRecognition
    if (ears === 'none') return
    window.webkitSpeechRecognition = class {
      start() {
        window.ear = this
        setTimeout(() => {
          if (ears === 'open') return this.onstart?.({})
          this.onerror?.({ error: 'not-allowed' })
          this.onend?.({})
        }, 30)
      }
      hear(words) {
        const best = { transcript: words, confidence: 1 }
        const one = Object.assign([best], { isFinal: false, item: () => best })
        this.onresult?.({ resultIndex: 0, results: Object.assign([one], { item: () => one }) })
      }
      stop() {
        setTimeout(() => this.onend?.({}), 40)
      }
      abort() {}
    }
  }, ears)

/** Everything that the microphone has understood since it was opened. */
export const hear = (page, words) => page.evaluate((words) => window.ear.hear(words), words)

/** What was said aloud since somebody asked last. */
export const said = (page) => page.evaluate(() => window.said.splice(0))

export const isSpeaking = (page) => page.evaluate(() => speechSynthesis.speaking)
