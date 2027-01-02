module LiveDemosHelper
  def live_demo(name)
    demo = LiveDemo.find_available(name, lookup_context)
    render "live_demos/live_demo", demo: demo if demo
  rescue ActionView::Template::Error => error
    Rails.error.unexpected(error)
  end

  def live_demo_screens(demo)
    screens = [ live_demo_screen(demo, demo.assigns) ]
    states = [ demo.assigns ]
    transitions = {}
    states.each_with_index do |assigns, from|
      demo.results(assigns).each do |path, result|
        screen = live_demo_screen(demo, result)
        unless screens.include?(screen)
          screens << screen
          states << result
        end
        (transitions[from] ||= {})[path] = screens.index(screen)
      end
    end
    [ screens, transitions ]
  end

  def live_demo_screen(demo, assigns)
    Current.set(Current.defaults.keys.index_with(nil).merge(demo.current)) do
      ApplicationController.render(template: demo.template, assigns:, layout: false)
    end
  end
end
