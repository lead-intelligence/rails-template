require "test_helper"

class DocumentationTest < ActiveSupport::TestCase
  MAX_LINE_LENGTH = 300
  MAP_ENTRY = /→ `([^`]+\.md)`/
  BACKTICKED = /`([^`]+)`/
  CITED_PATH = %r{\A(?:app|config|lib|test|bin|db)/[A-Za-z0-9_.*/-]+\z}
  CROSS_REFERENCE = /\b[a-z][a-z-]*\.md\b/
  CROSS_REFERENCE_WHITELIST = %w[README.md CLAUDE.md].freeze
  MAX_WORDS = 1_000
  OVERSIZED_PAGES_LIST = "test/docs/oversized_pages.yml".freeze
  WORD_LIMIT_ADVICE = "Shorten or split the page as the Documentation section of docs/architecture/conventions.md says. " \
    "Only a child app's own page that was already over the limit when this check arrived goes into #{OVERSIZED_PAGES_LIST}, " \
    "as its path mapped to its word count then, such as docs/architecture/billing.md: 1450 or CLAUDE.md: 1100".freeze
  IMPORT = %r{(?<![\w`])@[\w~./-]+}

  test "every page the subsystem map points at exists, and every page is in the map" do
    assert_empty mapped_pages - architecture_pages,
      "CLAUDE.md's subsystem map points at pages that are missing from docs/architecture/"
    assert_empty architecture_pages - mapped_pages,
      "pages in docs/architecture/ that no line of CLAUDE.md's subsystem map points at"
  end

  test "every cross-reference between architecture pages names a page that exists" do
    offenders = Dir.glob(ARCHITECTURE.join("*.md")).sort.flat_map do |page|
      path = Pathname.new(page)
      cross_referenced_pages(path).reject { |name| architecture_pages.include?(name) }.map do |name|
        "#{path.relative_path_from(Rails.root)} references #{name}"
      end
    end

    assert_empty offenders, "docs/architecture pages reference other pages that do not exist there"
  end

  test "no line of CLAUDE.md is longer than an index entry should be" do
    offenders = []
    fenced = false

    CLAUDE_MD.readlines.each_with_index do |line, index|
      fence = line.strip.start_with?("```")
      fenced = !fenced if fence
      next if fenced || fence

      length = line.chomp.length
      offenders << "CLAUDE.md:#{index + 1} is #{length} characters" if length > MAX_LINE_LENGTH
    end

    assert_empty offenders, "lines over #{MAX_LINE_LENGTH} characters (the detail belongs in docs/architecture/)"
  end

  test "CLAUDE.md and every architecture page stay within MAX_WORDS words" do
    assert_empty word_limit_offenders(word_counts, oversized_pages), WORD_LIMIT_ADVICE
  end

  test "a page an app lists as already oversized may shrink but not grow, and leaves the list once within the limit" do
    counts = { "grew.md" => 1_300, "shrank.md" => 1_200, "fits.md" => 900, "new.md" => 1_001 }
    listed = { "grew.md" => 1_250, "shrank.md" => 1_250, "fits.md" => 1_100, "gone.md" => 1_100 }

    assert_equal [
      "grew.md has 1300 words, over its limit of 1250",
      "new.md has 1001 words, over its limit of #{MAX_WORDS}",
      "fits.md is within #{MAX_WORDS} words: take it off #{OVERSIZED_PAGES_LIST}",
      "gone.md is within #{MAX_WORDS} words: take it off #{OVERSIZED_PAGES_LIST}"
    ], word_limit_offenders(counts, listed)
  end

  test "CLAUDE.md imports no other file" do
    assert_equal [ "@docs/notes.md" ], imports_in("Read @docs/notes.md, not `@docs/code.md` or dev@example.com.\n")
    assert_empty imports_in(CLAUDE_MD.read),
      "an @import loads the whole file into every session: cite the path in backticks and say when to read it"
  end

  test "every file path the documentation cites exists and is tracked" do
    offenders = documented_files.flat_map do |doc|
      cited_paths(doc).reject { |path| exists?(path) }.map do |path|
        "#{doc.relative_path_from(Rails.root)} cites #{path}"
      end
    end

    assert_empty offenders, "documented paths that no longer exist in the tree, or that git does not track (a spawned app is a clone)"
  end

  test "a cited file on disk that git does not track counts as missing, except in an export with no repository" do
    probe = Rails.root.join("db/untracked_documentation_probe.txt")
    probe.write("probe")

    assert_equal !Rails.root.join(".git").exist?, exists?("db/untracked_documentation_probe.txt"),
      "with a repository only tracked files count; a git archive export carries only tracked files, so the disk decides there"
  ensure
    probe&.delete
  end

  private

  CLAUDE_MD = Rails.root.join("CLAUDE.md")
  ARCHITECTURE = Rails.root.join("docs/architecture")

  def word_counts
    documented_files.to_h { |doc| [ doc.relative_path_from(Rails.root).to_s, doc.read.split.size ] }
  end

  def oversized_pages
    list = Rails.root.join(OVERSIZED_PAGES_LIST)
    list.exist? ? YAML.load_file(list) || {} : {}
  end

  def word_limit_offenders(counts, listed)
    over = counts.filter_map do |path, words|
      limit = listed.fetch(path, MAX_WORDS)
      "#{path} has #{words} words, over its limit of #{limit}" if words > limit
    end
    within = listed.keys.filter_map do |path|
      "#{path} is within #{MAX_WORDS} words: take it off #{OVERSIZED_PAGES_LIST}" if counts.fetch(path, 0) <= MAX_WORDS
    end

    over + within
  end

  def imports_in(content)
    unfenced(content).gsub(BACKTICKED, "").scan(IMPORT)
  end

  def mapped_pages
    CLAUDE_MD.read.scan(MAP_ENTRY).flatten.uniq.sort
  end

  def architecture_pages
    Dir.glob(ARCHITECTURE.join("*.md")).map { |page| File.basename(page) }.sort
  end

  def documented_files
    [ CLAUDE_MD ] + Dir.glob(ARCHITECTURE.join("*.md")).sort.map { |page| Pathname.new(page) }
  end

  def cited_paths(doc)
    unfenced(doc.read).scan(BACKTICKED).flatten.flat_map { |span| span.split(/\s+/) }
       .reject { |token| token.include?("<") }
       .select { |token| token.match?(CITED_PATH) }
       .uniq
  end

  def cross_referenced_pages(doc)
    unfenced(doc.read).scan(CROSS_REFERENCE).reject { |name| CROSS_REFERENCE_WHITELIST.include?(name) }.uniq
  end

  def unfenced(content)
    content.gsub(/```.*?```/m, "")
  end

  def exists?(path)
    on_disk?(path) && tracked?(path)
  end

  def on_disk?(path)
    return Dir.glob(Rails.root.join(path)).any? if path.include?("*")

    Rails.root.join(path).exist?
  end

  def tracked?(path)
    return true unless Rails.root.join(".git").exist?

    pattern = path.chomp("/")
    return tracked_paths.include?(pattern) unless pattern.include?("*")

    tracked_paths.any? { |tracked| File.fnmatch?(pattern, tracked, File::FNM_PATHNAME) }
  end

  def tracked_paths
    @tracked_paths ||= IO.popen([ "git", "-C", Rails.root.to_s, "ls-files", "-z" ], &:read)
      .split("\0").flat_map { |file| Pathname.new(file).ascend.map(&:to_s) }.to_set
  end
end
