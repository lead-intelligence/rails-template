# GitHub runs it in three parts at once, each on a machine of its own
# (.github/workflows/ci.yml): CI_PART is "checks", all but the tests in a
# browser, or "browser 1" and "browser 2", half of their files each. Without
# it, as on a laptop, everything runs.
part = ENV.fetch("CI_PART", "all")
browser = "test/system"
if (half = part[/\Abrowser ([12])\z/, 1])
  files = Dir["test/system/**/*_test.rb"].sort_by { |file| [ -File.size(file), file ] }
  browser = "{#{files.each_slice(2).filter_map { |pair| pair[half.to_i - 1] }.join(",")}}"
end

CI.run do
  unless half
    step "Style: Ruby", "bin/rubocop"
    step "Security: Brakeman code analysis", "bin/brakeman --quiet --no-pager --exit-on-warn --exit-on-error"
    step "Security: Gem audit", "bin/bundler-audit"
    step "i18n: Translation health", "bin/i18n-tasks", "health"
    step "Native: Signals in views", "bundle", "exec", "charco_mobile", "check"
    step "Templates: Herb analyze", "bin/herb", "analyze", ".", "--no-timing"
    step "Architecture: ArchSpec", "bundle", "exec", "archspec", "check"
    step "Tests: Rails", "bin/rails db:test:prepare test"
    step "Smoke: renamed app boots and serves", "bin/smoke-rename"
  end

  unless part == "checks"
    step "Tests: System", "env", "SKIP_COVERAGE=1", "TEST=#{browser}", "bin/rails", "db:test:prepare", "test:prepare", "test"
  end
end
