const DEMO = "[data-controller~='live-demo']"

export default function loadLiveDemoOnSight() {
  document.addEventListener("turbo:load", function observeDemos() {
    const demos = document.querySelectorAll(DEMO)
    if (demos.length === 0) return

    const observer = new IntersectionObserver((entries) => {
      if (!entries.some(entry => entry.isIntersecting)) return
      observer.disconnect()
      document.removeEventListener("turbo:load", observeDemos)
      import("live_demo")
    })
    demos.forEach(demo => observer.observe(demo))
  })
}
