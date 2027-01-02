import "@hotwired/turbo-rails"
import "controllers"

import confirmDialog from "confirm_dialog"
import discardStaleStreamUpdates from "discard_stale_stream_updates"
import reportJavascriptErrors from "error_reporting"
import loadRichTextEditorOnDemand from "load_rich_text_editor"
import loadLiveDemoOnSight from "load_live_demo"

Turbo.config.forms.confirm = confirmDialog
document.addEventListener("turbo:load", () => {
  controllersLoaded().then(() => document.body.setAttribute("data-turbo-ready", ""))
})
discardStaleStreamUpdates()
reportJavascriptErrors()
loadRichTextEditorOnDemand()
loadLiveDemoOnSight()

function controllersLoaded() {
  const importmap = JSON.parse(document.querySelector("script[type=importmap]").text)
  const paths = Object.keys(importmap.imports).filter(path => path.match(/^controllers\/.*_controller$/))
  return Promise.allSettled(paths.map(path => import(path)))
}
