import { Controller } from "@hotwired/stimulus"
import { application } from "controllers/application"

const MOVE = 700
const PRESS = 200
const HOLD = 1600
const KEYSTROKE = 90
const REST = 4000

const sleep = (duration) => new Promise(resolve => setTimeout(resolve, duration))

class LiveDemoController extends Controller {
  static targets = ["frame", "screen", "pointer", "caption", "try", "restart", "result", "dialog"]
  static values = { steps: Array, transitions: Object }

  connect() {
    this.first = this.screenTarget.innerHTML
    this.current = 0
    this.still = matchMedia("(prefers-reduced-motion: reduce)").matches
    this.state = this.still ? "still" : "idle"
    this.tryTarget.classList.remove("invisible")
    this.observer = new IntersectionObserver(([entry]) => {
      this.inView = entry.isIntersecting
      this.update()
    })
    this.observer.observe(this.element)
  }

  disconnect() {
    this.run = null
    this.observer.disconnect()
  }

  get state() {
    return this.element.dataset.liveDemoState
  }

  set state(name) {
    this.element.dataset.liveDemoState = name
  }

  update() {
    if (this.still || this.state === "tried") return

    const paused = !this.inView || document.hidden
    this.state = paused ? "paused" : "playing"
    if (paused) return
    if (this.run) this.resume?.()
    else this.play()
  }

  async play() {
    const run = (this.run = {})
    const playing = () => this.run === run

    while (playing()) {
      this.rewind()
      for (const [index, step] of this.stepsValue.entries()) {
        await this.unpaused()
        if (!playing()) return

        const target = this.screenTarget.querySelector(step.target)
        if (!target) {
          this.run = null
          this.element.dataset.liveDemoMissing = index
          return
        }

        this.mark(index)
        await this.point(target)
        if (!playing()) return
        await this.act(step, target)
        await sleep(HOLD)
      }
      this.element.dataset.liveDemoPlayed = ""
      await sleep(REST)
    }
  }

  unpaused() {
    if (this.state === "paused") return new Promise(resolve => { this.resume = resolve })
  }

  async point(target) {
    const frame = this.frameTarget.getBoundingClientRect()
    const box = target.getBoundingClientRect()
    this.pointerTarget.style.translate = `${box.left - frame.left + box.width / 2}px ${box.top - frame.top + box.height / 2}px`
    await sleep(MOVE)
  }

  async act({ action, value }, target) {
    if (action === "click") {
      this.pointerTarget.dataset.pressed = ""
      await sleep(PRESS)
      delete this.pointerTarget.dataset.pressed
      target.click()
    } else if (action === "type") {
      target.value = ""
      for (const character of value) {
        target.value += character
        target.dispatchEvent(new Event("input", { bubbles: true }))
        await sleep(KEYSTROKE)
      }
    }
  }

  mark(index) {
    this.captionTargets.forEach((caption, position) => {
      caption.classList.toggle("step-primary", position <= index)
      if (position === index) caption.setAttribute("aria-current", "step")
      else caption.removeAttribute("aria-current")
    })
  }

  rewind() {
    this.screenTarget.innerHTML = this.first
    this.current = 0
    this.screenTarget.style.height = ""
    this.screenTarget.inert = true
    this.pointerTarget.style.translate = ""
    this.tryTarget.hidden = false
    this.restartTarget.hidden = true
    this.mark(-1)
    delete this.element.dataset.liveDemoPlayed
    delete this.element.dataset.liveDemoMissing
  }

  take(event) {
    if (event.isTrusted) this.takeOver()
  }

  try() {
    this.takeOver()
    this.screenTarget.focus()
  }

  takeOver() {
    this.run = null
    this.resume?.()
    this.state = "tried"
    this.screenTarget.inert = false
    this.tryTarget.hidden = true
    this.restartTarget.hidden = false
  }

  restart() {
    this.run = null
    this.rewind()
    this.state = this.still ? "still" : "idle"
    this.tryTarget.focus()
    this.update()
  }

  submit(event) {
    const form = event.target
    if (form.method === "dialog") return

    event.preventDefault()
    event.stopImmediatePropagation()
    const next = this.next(form.action)
    if (next === undefined) return

    const message = event.submitter?.dataset.turboConfirm || form.dataset.turboConfirm
    const confirmed = message ? this.confirm(message) : Promise.resolve(true)
    confirmed.then(yes => yes && this.show(next))
  }

  follow(event) {
    const link = event.target.closest("a[href]")
    if (!link) return

    event.preventDefault()
    event.stopImmediatePropagation()
    const next = this.next(link.href)
    if (next !== undefined) this.show(next)
  }

  confirm(message) {
    const dialog = this.dialogTarget.content.firstElementChild.cloneNode(true)
    dialog.removeAttribute("id")
    dialog.querySelector("[data-turbo-confirm-message]").textContent = message
    dialog.addEventListener("click", ({ target }) => {
      if (target.closest("[data-turbo-confirm-confirm]")) dialog.close("confirm")
      if (target.closest("[data-turbo-confirm-cancel]")) dialog.close("cancel")
    })
    this.screenTarget.append(dialog)
    dialog.show()

    return new Promise(resolve => dialog.addEventListener("close", () => {
      dialog.remove()
      resolve(dialog.returnValue === "confirm")
    }))
  }

  next(url) {
    return this.transitionsValue[this.current]?.[new URL(url, location.href).pathname]
  }

  show(state) {
    const result = this.resultTargets.find(template => Number(template.dataset.state) === state)
    this.screenTarget.style.height = `${this.screenTarget.offsetHeight}px`
    this.screenTarget.replaceChildren(result.content.cloneNode(true))
    this.current = state
  }
}

application.register("live-demo", LiveDemoController)
