# Live demos

A live demo shows a real screen of the app on a public page, with sample records. A pointer does a task on it while a caption per step explains it. A visitor who touches the screen, or presses Try it, stops the demo and uses the screen; Start again restarts it. It takes the place of a screenshot on a landing page, which goes stale with the first change to its screen.

## When to add one

Add a demo for the screen that sells the app best, usually for the home page, or for a flow people ask about or do not find. A change to a screen that has a demo updates the demo in the same change: its records, its steps and its prepared results.

## How to add one

A demo is one class in `app/models/live_demo/`, named after its file, with its texts under `live_demos.<name>` in both locale files: a `description` and one key per step under `steps`. `LiveDemo.all` (`app/models/live_demo.rb`) loads that directory on its own, so the new file is the whole registration. `app/models/live_demo/sessions.rb` is the example: it signs out a lost phone.

A demo declares:

- `template`, the view it renders whole, and `route`, the path helper of that screen;
- `assigns`, the view's instance variables, as unsaved records with negative ids;
- `current`, the `Current` attributes the view reads, such as the sample session that shows the "this device" badge;
- `steps`, in order, each with a CSS `target` inside the screen, an `action` (`point`, `click`, or `type` with a `value`) and a `caption` key;
- `results(assigns)`, optional: given the assigns of one screen, the assigns of the screen that follows each path its forms and links go to. The helper follows these results from the first screen on, so the buttons of a result work too.

A page shows a demo with `live_demo "sessions"` (`app/helpers/live_demos_helper.rb`). In development and test, `/live_demos/<name>` shows one demo alone, to write it and to test it.

## The render

The screen is the whole view, rendered by the helper through `ApplicationController.render`, apart from the request. The model holds only the demo's data, because the architecture rules keep controllers out of models. Every `Current` attribute is nil during the render, except those the demo's `current` gives, so the screen never shows the person who opens the page. A view that reads only its assigns reads no database, and `test/helpers/live_demos_helper_test.rb` asserts it for the example.

A demo whose template or route is missing is not available, and `live_demo` renders nothing, so a page that includes it still renders. A view that changed and no longer renders with the demo's assigns goes to `Rails.error.unexpected`: it raises in development, and elsewhere `live_demo` reports the error and renders nothing, so the page still renders. The development page renders the demo without that rescue, so the system test fails on it.

Prepared results are other renders of the same view, each distinct screen once, with a map of which path leads from each screen to which. They travel in `<template>` elements of the same HTML, with a copy of `app/views/shared/_confirm_dialog.html.erb`, so no step calls the server.

## The player

`app/javascript/live_demo.js` is one Stimulus controller for every demo. `config/importmap.rb` pins it with `preload: false`, and `app/javascript/load_live_demo.js` imports it when a demo enters the viewport, so a page with no demo, or with one below the fold, downloads nothing more. It plays only while the demo is in the viewport and the tab shows. At the end of the steps it waits four seconds and starts again.

The demo's HTML is in the page from the first byte. Without JavaScript, or with reduced motion, the first state of the screen stays still; with reduced motion Try it still works.

The screen is `inert`, with `data-nosnippet`: a screen reader and a search engine read the figure's description and its captions, not the screen's buttons. Try it removes `inert` and moves the focus into the screen.

The player blocks every submit and every link click inside the screen in the capture phase, before Turbo sees them, and shows the prepared result of that path. A form or a link with no prepared result does nothing and asks no confirm. If the JavaScript fails after Try it, a request to a negative id ends in a 404 and touches no real record.

A confirm inside the screen opens the demo's copy of the dialog inside the screen's box, with `show()`: the app's own dialog opens with `showModal()`, which would block the whole page while the demo plays. DaisyUI locks the page's scroll whenever any `.modal[open]` exists, so `app/assets/tailwind/application.css` lifts that lock for a dialog inside a demo, in the utilities layer where DaisyUI's rule lives.

The screen keeps its height when a result replaces it, so nothing under the demo moves. A result taller than the first state scrolls inside the box.

The screen takes the width of its column, with no scaling, so on a phone it shows the view's phone layout. The view's breakpoints follow the window, not the column: on a computer, a column narrower than the page shows the computer layout in less room.

## Tests

`test/system/live_demos_test.rb` plays every available demo, also those a child app adds, and fails with the demo and the step whose target is missing. A screen that changed under its demo fails there until the demo follows it. An app that rewrote the Sessions screen updates the example or deletes it with its texts.
